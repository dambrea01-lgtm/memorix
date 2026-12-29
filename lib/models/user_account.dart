/// Modelo de cuenta de usuario local con contraseña cifrada por clave maestra.
library;

import 'dart:convert';
import '../core/security/local_crypto_service.dart';

/// Cuenta local almacenada en el archivo JSON de usuarios de **Memorix**.
///
/// La contraseña nunca se guarda en texto plano: se almacena dentro de
/// [encryptedPassword], cifrada con la clave maestra elegida al crear el perfil.
class UserAccount {
  /// Crea una instancia inmutable de [UserAccount].
  const UserAccount({
    required this.id,
    required this.username,
    required this.encryptedPassword,
    required this.createdAtIso,
  });

  /// Identificador único de la cuenta (usado como namespace de sus datos locales).
  final String id;

  /// Nombre visible del perfil elegido por el usuario.
  final String username;

  /// Carga útil cifrada que contiene la contraseña protegida por clave maestra.
  final EncryptedSecretPayload encryptedPassword;

  /// Fecha ISO-8601 de creación del perfil.
  final String createdAtIso;

  /// Serializa la cuenta a mapa JSON para persistencia local.
  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'createdAt': createdAtIso,
        'encryptedPassword': encryptedPassword.toJson(),
      };

  /// Devuelve el JSON formateado de esta cuenta (útil para inspección en Perfil).
  String toPrettyJson() {
    const encoder = JsonEncoder.withIndent('  ');
    return encoder.convert(toJson());
  }

  /// Reconstruye una [UserAccount] a partir de su representación JSON.
  factory UserAccount.fromJson(Map<String, dynamic> json) {
    return UserAccount(
      id: (json['id'] ?? '').toString(),
      username: (json['username'] ?? 'Usuario').toString(),
      createdAtIso: (json['createdAt'] ?? '').toString(),
      encryptedPassword: EncryptedSecretPayload.fromJson(
        (json['encryptedPassword'] as Map<String, dynamic>? ?? const {}),
      ),
    );
  }

  /// Crea una copia modificada manteniendo inmutabilidad.
  UserAccount copyWith({
    String? id,
    String? username,
    EncryptedSecretPayload? encryptedPassword,
    String? createdAtIso,
  }) {
    return UserAccount(
      id: id ?? this.id,
      username: username ?? this.username,
      encryptedPassword: encryptedPassword ?? this.encryptedPassword,
      createdAtIso: createdAtIso ?? this.createdAtIso,
    );
  }
}
