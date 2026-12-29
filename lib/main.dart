/// Punto de entrada principal de la aplicación multiplataforma **Memorix**.
///
/// Configura el entorno de widgets de Flutter, inicializa el estado global
/// [MemorixStore] y monta la interfaz raíz con el tema [AppTheme.light].
library;

import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/home_shell.dart';
import 'state/memorix_store.dart';

/// Punto de entrada principal de **Memorix**.
///
/// Inicializa el enlace de widgets de Flutter y arranca [MemorixApp].
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MemorixApp());
}

/// Widget raíz multiplataforma de la aplicación **Memorix**.
///
/// Admite inyectar un [store] externo (muy útil en pruebas automatizadas)
/// o crea e inicializa su propia instancia de [MemorixStore].
class MemorixApp extends StatefulWidget {
  /// Crea la aplicación Memorix con un [store] opcional.
  const MemorixApp({super.key, this.store});

  /// Gestor de estado opcional para inyección en tests.
  final MemorixStore? store;

  @override
  State<MemorixApp> createState() => _MemorixAppState();
}

class _MemorixAppState extends State<MemorixApp> {
  /// Instancia del gestor de estado utilizada durante el ciclo de vida de la app.
  late final MemorixStore _store;

  /// Indica si este widget creó el [_store] y por tanto debe liberarlo en [dispose].
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    // Si no se inyectó un store (ejecución normal), creamos uno propio y cargamos los JSON.
    _ownsStore = widget.store == null;
    _store = widget.store ?? MemorixStore();
    if (_ownsStore) {
      _store.initialize();
    }
  }

  @override
  void dispose() {
    // Liberamos los recursos del ChangeNotifier solo si somos propietarios de la instancia.
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Montamos MaterialApp con el tema claro Material 3 y el shell adaptativo.
    return MaterialApp(
      title: 'Memorix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeShell(store: _store),
    );
  }
}
