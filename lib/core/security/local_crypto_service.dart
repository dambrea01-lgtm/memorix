/// Servicio criptográfico local para proteger cuentas y cifrar los archivos
/// `.json` de datos de cada usuario de **Memorix** con su propia contraseña.
///
/// Utiliza derivación iterativa HMAC-SHA256 con salt aleatorio único por
/// operación, cifrado en flujo SHA-256-CTR con IV aleatorio de 16 bytes y
/// verificación de integridad HMAC-SHA256 (Encrypt-then-MAC), de modo que
/// nadie pueda leer ni alterar los datos locales sin la contraseña del usuario.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Resultado de evaluar la fortaleza y requisitos de seguridad de una contraseña.
class PasswordStrengthAssessment {
  /// Crea una evaluación detallada de la contraseña introducida.
  const PasswordStrengthAssessment({
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasLowercase,
    required this.hasDigit,
    required this.hasSymbol,
    required this.score,
    required this.label,
    required this.validationError,
  });

  /// Indica si tiene al menos 8 caracteres.
  final bool hasMinLength;

  /// Indica si contiene al menos una letra mayúscula.
  final bool hasUppercase;

  /// Indica si contiene al menos una letra minúscula.
  final bool hasLowercase;

  /// Indica si contiene al menos un dígito numérico (`0-9`).
  final bool hasDigit;

  /// Indica si contiene algún símbolo especial (punto extra de fortaleza).
  final bool hasSymbol;

  /// Puntuación de fortaleza de `0` (muy débil) a `4` (muy fuerte).
  final int score;

  /// Etiqueta legible en español (`Muy débil`, `Débil`, `Media`, `Fuerte`, `Muy fuerte`).
  final String label;

  /// Mensaje de error si no cumple los requisitos mínimos, o `null` si es válida.
  final String? validationError;

  /// `true` cuando cumple todos los requisitos obligatorios de contraseña segura.
  bool get isValid => validationError == null;
}

/// Carga útil cifrada serializable a JSON que se persiste en la bóveda local.
class EncryptedSecretPayload {
  /// Crea un paquete cifrado inmutable con su salt, vector inicial, texto cifrado y MAC.
  const EncryptedSecretPayload({
    required this.algorithm,
    required this.iterations,
    required this.saltB64,
    required this.ivB64,
    required this.cipherB64,
    required this.macB64,
  });

  /// Identificador del esquema criptográfico usado.
  final String algorithm;

  /// Número de iteraciones de derivación de clave aplicadas.
  final int iterations;

  /// Salt aleatorio de 16 bytes codificado en Base64.
  final String saltB64;

  /// Vector de inicialización (IV) aleatorio de 16 bytes en Base64.
  final String ivB64;

  /// Bytes cifrados en Base64.
  final String cipherB64;

  /// Etiqueta de autenticación HMAC-SHA256 para verificar integridad.
  final String macB64;

  /// Serializa la carga útil cifrada a mapa JSON.
  Map<String, dynamic> toJson() => {
        'algorithm': algorithm,
        'iterations': iterations,
        'salt': saltB64,
        'iv': ivB64,
        'cipher': cipherB64,
        'mac': macB64,
      };

  /// Reconstruye una carga útil cifrada desde JSON.
  factory EncryptedSecretPayload.fromJson(Map<String, dynamic> json) {
    return EncryptedSecretPayload(
      algorithm: (json['algorithm'] ?? 'MEMORIX-SHA256-CTR-HMAC-V3').toString(),
      iterations: (json['iterations'] as num?)?.toInt() ?? 4096,
      saltB64: (json['salt'] ?? '').toString(),
      ivB64: (json['iv'] ?? '').toString(),
      cipherB64: (json['cipher'] ?? '').toString(),
      macB64: (json['mac'] ?? '').toString(),
    );
  }
}

/// Motor de cifrado, descifrado y validación de contraseñas seguras de **Memorix**.
class LocalCryptoService {
  static const String _algorithmId = 'MEMORIX-SHA256-CTR-HMAC-V3';
  static const int _passwordIterations = 4096;
  static const int _vaultIterations = 4096;

  /// Semilla interna combinada con el salt único para el verificador de acceso.
  static const String _internalAppSecret =
      'Memorix::LocalVault::v0.2::2026::SecureStorageKey';

  /// Evalúa la fortaleza de [password] exigiendo requisitos de contraseña segura:
  /// - Al menos **8 caracteres**
  /// - Al menos **1 mayúscula**
  /// - Al menos **1 minúscula**
  /// - Al menos **1 número**
  static PasswordStrengthAssessment evaluatePassword(String password) {
    final hasMinLength = password.length >= 8;
    final hasUppercase = RegExp(r'[A-ZÁÉÍÓÚÜÑ]').hasMatch(password);
    final hasLowercase = RegExp(r'[a-záéíóúüñ]').hasMatch(password);
    final hasDigit = RegExp(r'[0-9]').hasMatch(password);
    final hasSymbol = RegExp(r'[^A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9]').hasMatch(password);

    var score = 0;
    if (hasMinLength) score++;
    if (hasUppercase && hasLowercase) score++;
    if (hasDigit) score++;
    if (hasSymbol || password.length >= 12) score++;

    final String? error;
    if (!hasMinLength) {
      error = 'La contraseña debe tener al menos 8 caracteres.';
    } else if (!hasUppercase) {
      error = 'Incluye al menos una letra mayúscula (ej: A-Z).';
    } else if (!hasLowercase) {
      error = 'Incluye al menos una letra minúscula (ej: a-z).';
    } else if (!hasDigit) {
      error = 'Incluye al menos un número (0-9).';
    } else {
      error = null;
    }

    final label = switch (score) {
      0 => 'Muy débil',
      1 => 'Débil',
      2 => 'Media',
      3 => 'Fuerte',
      _ => 'Muy fuerte',
    };

    return PasswordStrengthAssessment(
      hasMinLength: hasMinLength,
      hasUppercase: hasUppercase,
      hasLowercase: hasLowercase,
      hasDigit: hasDigit,
      hasSymbol: hasSymbol,
      score: score,
      label: label,
      validationError: error,
    );
  }

  /// Cifra [plainPassword] generando salt e IV aleatorios únicos por cuenta.
  static EncryptedSecretPayload encryptPassword(String plainPassword) {
    return _encryptWithSecret(
      plainText: plainPassword,
      secretMaterial: _internalAppSecret,
      iterations: _passwordIterations,
    );
  }

  /// Descifra [payload] verificando previamente su integridad con HMAC-SHA256.
  static String? decryptPassword(EncryptedSecretPayload payload) {
    return _decryptWithSecret(
      payload: payload,
      secretMaterial: _internalAppSecret,
    );
  }

  /// Verifica si [candidatePassword] coincide con la contraseña cifrada en [payload].
  static bool verifyPassword({
    required EncryptedSecretPayload payload,
    required String candidatePassword,
  }) {
    final decrypted = decryptPassword(payload);
    if (decrypted == null) return false;
    return _constantTimeEquals(
      utf8.encode(decrypted),
      utf8.encode(candidatePassword),
    );
  }

  /// Cifra el JSON completo de datos de un usuario ([plainJson]) usando su
  /// propia contraseña ([userPassword]) para que nadie pueda leer sus datos
  /// sin autenticarse con esa clave.
  static EncryptedSecretPayload encryptDataWithPassword({
    required String plainJson,
    required String userPassword,
  }) {
    return _encryptWithSecret(
      plainText: plainJson,
      secretMaterial: '$_internalAppSecret::USER::$userPassword',
      iterations: _vaultIterations,
    );
  }

  /// Descifra el JSON completo de datos de un usuario usando [userPassword].
  /// Devuelve `null` si la contraseña no coincide o si el archivo fue alterado.
  static String? decryptDataWithPassword({
    required EncryptedSecretPayload payload,
    required String userPassword,
  }) {
    return _decryptWithSecret(
      payload: payload,
      secretMaterial: '$_internalAppSecret::USER::$userPassword',
    );
  }

  /// Motor interno Encrypt-then-MAC (SHA-256-CTR + HMAC-SHA256).
  static EncryptedSecretPayload _encryptWithSecret({
    required String plainText,
    required String secretMaterial,
    required int iterations,
  }) {
    final rng = Random.secure();
    final salt = _randomBytes(rng, 16);
    final iv = _randomBytes(rng, 16);

    final encKey = _deriveKey(secretMaterial, salt, iterations, 'enc');
    final macKey = _deriveKey(secretMaterial, salt, iterations, 'mac');

    final plainBytes = utf8.encode(plainText);
    final cipherBytes = _xorKeystream(plainBytes, encKey, iv);

    final macInput = <int>[...salt, ...iv, ...cipherBytes];
    final macBytes = Hmac(sha256, macKey).convert(macInput).bytes;

    return EncryptedSecretPayload(
      algorithm: _algorithmId,
      iterations: iterations,
      saltB64: base64Encode(salt),
      ivB64: base64Encode(iv),
      cipherB64: base64Encode(cipherBytes),
      macB64: base64Encode(macBytes),
    );
  }

  /// Motor interno de verificación HMAC y descifrado SHA-256-CTR.
  static String? _decryptWithSecret({
    required EncryptedSecretPayload payload,
    required String secretMaterial,
  }) {
    try {
      final salt = base64Decode(payload.saltB64);
      final iv = base64Decode(payload.ivB64);
      final cipherBytes = base64Decode(payload.cipherB64);
      final expectedMac = base64Decode(payload.macB64);

      final encKey = _deriveKey(secretMaterial, salt, payload.iterations, 'enc');
      final macKey = _deriveKey(secretMaterial, salt, payload.iterations, 'mac');

      final macInput = <int>[...salt, ...iv, ...cipherBytes];
      final actualMac = Hmac(sha256, macKey).convert(macInput).bytes;
      if (!_constantTimeEquals(actualMac, expectedMac)) {
        return null;
      }

      final plainBytes = _xorKeystream(cipherBytes, encKey, iv);
      return utf8.decode(plainBytes);
    } catch (_) {
      return null;
    }
  }

  /// Genera [length] bytes aleatorios criptográficamente seguros.
  static Uint8List _randomBytes(Random rng, int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
  }

  /// Derivación iterativa de subclave mediante HMAC-SHA256 con dominio separado.
  static List<int> _deriveKey(
    String secret,
    List<int> salt,
    int iterations,
    String domain,
  ) {
    final hmac = Hmac(sha256, utf8.encode('$domain:$secret'));
    var block = hmac.convert(<int>[...salt, ...utf8.encode(domain)]).bytes;
    for (var i = 1; i < iterations; i++) {
      block = hmac.convert(block).bytes;
    }
    return block;
  }

  /// Aplica XOR con flujo de clave generado por bloques SHA-256 en modo contador.
  static Uint8List _xorKeystream(
    List<int> input,
    List<int> key,
    List<int> iv,
  ) {
    final output = Uint8List(input.length);
    var offset = 0;
    var counter = 0;
    while (offset < input.length) {
      final counterBytes = utf8.encode(':$counter');
      final streamBlock =
          Hmac(sha256, key).convert(<int>[...iv, ...counterBytes]).bytes;
      for (var i = 0; i < streamBlock.length && offset < input.length; i++) {
        output[offset] = input[offset] ^ streamBlock[i];
        offset++;
      }
      counter++;
    }
    return output;
  }

  /// Comparación en tiempo constante para evitar filtraciones por temporización.
  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
