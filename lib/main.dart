import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/home_shell.dart';
import 'state/memorix_store.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MemorixApp());
}

class MemorixApp extends StatefulWidget {
  const MemorixApp({super.key, this.store});

  final MemorixStore? store;

  @override
  State<MemorixApp> createState() => _MemorixAppState();
}

class _MemorixAppState extends State<MemorixApp> {
  late final MemorixStore _store;
  late final bool _ownsStore;

  @override
  void initState() {
    super.initState();
    _ownsStore = widget.store == null;
    _store = widget.store ?? MemorixStore();
    if (_ownsStore) {
      _store.initialize();
    }
  }

  @override
  void dispose() {
    if (_ownsStore) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Memorix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeShell(store: _store),
    );
  }
}
