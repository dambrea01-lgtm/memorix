/// Implementación stub para Web del almacenamiento de archivos `.vault.json`
/// (en Web la persistencia cifrada se apoya en `SharedPreferences`/localStorage).
library;

/// Gestor de archivos locales cifrados en entornos sin sistema de ficheros nativo.
class LocalVaultFileStorage {
  /// Lee el contenido de [fileName] si existe en disco (siempre `null` en Web).
  static Future<String?> readVaultFile(String fileName) async => null;

  /// Escribe [content] en [fileName] en disco (sin efecto en Web).
  static Future<void> writeVaultFile(String fileName, String content) async {}

  /// Elimina [fileName] de disco (sin efecto en Web).
  static Future<void> deleteVaultFile(String fileName) async {}

  /// Devuelve una ruta descriptiva del almacenamiento cifrado.
  static String describeVaultPath(String fileName) =>
      'localStorage://$fileName (Web)';
}
