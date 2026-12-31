/// Implementación nativa (`dart:io`) para guardar los archivos `.json` cifrados
/// de cada usuario en la carpeta de datos local del sistema operativo.
library;

import 'dart:io';

/// Gestor de archivos `.vault.json` locales en plataformas nativas (Windows,
/// Linux, macOS y Android).
///
/// Durante pruebas unitarias (`FLUTTER_TEST`) evita escribir en el disco real
/// del usuario para mantener los tests completamente aislados.
class LocalVaultFileStorage {
  /// Indica si el entorno actual corresponde a una ejecución de `flutter test`.
  static bool get _isFlutterTest =>
      Platform.environment.containsKey('FLUTTER_TEST');

  /// Resuelve el directorio de bóveda cifrada según el sistema operativo.
  static Directory? _resolveVaultDir() {
    if (_isFlutterTest) return null;
    try {
      if (Platform.isWindows) {
        final base = Platform.environment['LOCALAPPDATA'] ??
            Platform.environment['APPDATA'];
        if (base != null && base.isNotEmpty) {
          return Directory('$base${Platform.pathSeparator}Memorix${Platform.pathSeparator}vault');
        }
      } else {
        final home = Platform.environment['HOME'];
        if (home != null && home.isNotEmpty) {
          return Directory('$home${Platform.pathSeparator}.memorix${Platform.pathSeparator}vault');
        }
      }
    } catch (_) {}
    return null;
  }

  /// Lee el archivo `.json` cifrado [fileName] desde disco si existe.
  static Future<String?> readVaultFile(String fileName) async {
    final dir = _resolveVaultDir();
    if (dir == null) return null;
    try {
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      if (await file.exists()) {
        return await file.readAsString();
      }
    } catch (_) {}
    return null;
  }

  /// Escribe el contenido cifrado [content] en el archivo local [fileName].
  static Future<void> writeVaultFile(String fileName, String content) async {
    final dir = _resolveVaultDir();
    if (dir == null) return;
    try {
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsString(content, flush: true);
    } catch (_) {}
  }

  /// Borra el archivo local [fileName] cuando se elimina una cuenta.
  static Future<void> deleteVaultFile(String fileName) async {
    final dir = _resolveVaultDir();
    if (dir == null) return;
    try {
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }

  /// Devuelve la ruta legible del archivo `.json` cifrado para mostrarla en Perfil.
  static String describeVaultPath(String fileName) {
    final dir = _resolveVaultDir();
    if (dir == null) return 'Almacenamiento seguro local · $fileName';
    return '${dir.path}${Platform.pathSeparator}$fileName';
  }
}
