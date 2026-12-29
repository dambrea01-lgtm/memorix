/// Servicio criptográfico local para proteger las contraseñas de **Memorix**.
///
/// Cifra automáticamente cada contraseña antes de escribirla en el JSON local
/// usando una clave interna de cifrado + salt aleatorio por cuenta + IV aleatorio
/// + cifrado en flujo SHA-256-CTR + verificación de integridad HMAC-SHA256,
/// de forma que ninguna contraseña se guarda en texto plano.
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';

/// Carga útil cifrada serializable a JSON que se persiste en el almacén local.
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

  /// Bytes de la contraseña cifrada en Base64.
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
      algorithm: (json['algorithm'] ?? 'MEMORIX-SHA256-CTR-HMAC-V2').toString(),
      iterations: (json['iterations'] as num?)?.toInt() ?? 4096,
      saltB64: (json['salt'] ?? '').toString(),
      ivB64: (json['iv'] ?? '').toString(),
      cipherB64: (json['cipher'] ?? '').toString(),
      macB64: (json['mac'] ?? '').toString(),
    );
  }
}

/// Motor de cifrado y descifrado local para el archivo JSON de usuarios.
class LocalCryptoService {
  static const String _algorithmId = 'MEMORIX-SHA256-CTR-HMAC-V2';
  static const int _defaultIterations = 4096;

  /// Semilla interna de cifrado local combinada con el salt único de cada cuenta.
  static const String _internalAppSecret =
      'Memorix::LocalVault::v0.2::2026::SecureStorageKey';

  /// Cifra [plainPassword] generando salt e IV aleatorios únicos por usuario.
  static EncryptedSecretPayload encryptPassword(String plainPassword) {
    final rng = Random.secure();
    final salt = _randomBytes(rng, 16);
    final iv = _randomBytes(rng, 16);

    final encKey = _deriveKey(_internalAppSecret, salt, _defaultIterations, 'enc');
    final macKey = _deriveKey(_internalAppSecret, salt, _defaultIterations, 'mac');

    final plainBytes = utf8.encode(plainPassword);
    final cipherBytes = _xorKeystream(plainBytes, encKey, iv);

    final macInput = <int>[...salt, ...iv, ...cipherBytes];
    final macBytes = Hmac(sha256, macKey).convert(macInput).bytes;

    return EncryptedSecretPayload(
      algorithm: _algorithmId,
      iterations: _defaultIterations,
      saltB64: base64Encode(salt),
      ivB64: base64Encode(iv),
      cipherB64: base64Encode(cipherBytes),
      macB64: base64Encode(macBytes),
    );
  }

  /// Descifra [payload] verificando previamente su integridad con HMAC-SHA256.
  static String? decryptPassword(EncryptedSecretPayload payload) {
    try {
      final salt = base64Decode(payload.saltB64);
      final iv = base64Decode(payload.ivB64);
      final cipherBytes = base64Decode(payload.cipherB64);
      final expectedMac = base64Decode(payload.macB64);

      final encKey = _deriveKey(_internalAppSecret, salt, payload.iterations, 'enc');
      final macKey = _deriveKey(_internalAppSecret, salt, payload.iterations, 'mac');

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
