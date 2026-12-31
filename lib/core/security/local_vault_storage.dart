/// Almacenamiento local multiplataforma de archivos `.json` cifrados de bóveda.
library;

export 'local_vault_storage_stub.dart'
    if (dart.library.io) 'local_vault_storage_io.dart';
