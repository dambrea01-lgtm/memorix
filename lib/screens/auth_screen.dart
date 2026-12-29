/// Pantalla de inicio de sesión, creación de perfiles y borrado seguro con clave maestra.
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/user_account.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/memorix_logo.dart';

/// Pantalla de acceso local de **Memorix**.
///
/// Permite:
/// - **Crear un nuevo perfil** indicando nombre, contraseña y clave maestra
///   (la contraseña se cifra localmente en JSON con dicha clave maestra y el
///   usuario arranca desde 0 con el temario Tutorial de bienvenida).
/// - **Iniciar sesión** en un perfil existente descifrando la contraseña con su
///   clave maestra.
/// - **Eliminar un perfil** exigiendo primero contraseña + clave maestra y luego
///   una segunda confirmación explícita Sí/No avisando de la pérdida total de datos.
class AuthScreen extends StatefulWidget {
  /// Crea la pantalla de autenticación vinculada al [store] global.
  const AuthScreen({super.key, required this.store});

  /// Gestor de estado encargado del registro, inicio de sesión y cifrado local.
  final MemorixStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

/// Estado de [AuthScreen] que alterna entre registro, acceso y borrado seguro.
class _AuthScreenState extends State<AuthScreen> {
  /// `true` muestra el formulario de crear perfil; `false` muestra iniciar sesión.
  late bool _isRegisterMode;
  String? _selectedAccountId;

  final _nameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _masterKeyCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureMasterKey = true;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    // Si no existen cuentas todavía, abrimos directamente en Crear nuevo perfil.
    _isRegisterMode = widget.store.accounts.isEmpty;
    if (widget.store.accounts.isNotEmpty) {
      _selectedAccountId = widget.store.accounts.first.id;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _passwordCtrl.dispose();
    _masterKeyCtrl.dispose();
    super.dispose();
  }

  /// Procesa el registro de un nuevo perfil o el inicio de sesión cifrado.
  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _errorText = null;
    });

    final AuthActionResult result;
    if (_isRegisterMode) {
      result = await widget.store.registerAccount(
        username: _nameCtrl.text,
        password: _passwordCtrl.text,
        masterKey: _masterKeyCtrl.text,
      );
    } else {
      final accId = _selectedAccountId ??
          (widget.store.accounts.isNotEmpty
              ? widget.store.accounts.first.id
              : '');
      result = await widget.store.loginAccount(
        accountId: accId,
        password: _passwordCtrl.text,
        masterKey: _masterKeyCtrl.text,
      );
    }

    if (!mounted) return;
    setState(() {
      _submitting = false;
      _errorText = result.success ? null : result.error;
    });
  }

  /// Flujo en 2 pasos para eliminar una cuenta desde la pantalla de inicio:
  /// 1) Solicita contraseña + clave maestra.
  /// 2) Segunda confirmación explícita Sí/No advirtiendo que se perderán todos los datos.
  Future<void> _showDeleteAccountFlow(UserAccount account) async {
    final passCtrl = TextEditingController();
    final keyCtrl = TextEditingController();
    String? dialogError;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Eliminar perfil "${account.username}"'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paso 1 de 2: Introduce la contraseña y clave maestra de esta cuenta para autorizar su borrado.',
                  style: TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: keyCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Clave maestra',
                    prefixIcon: Icon(Icons.vpn_key_outlined),
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                final ok = widget.store.verifyAccountCredentials(
                  accountId: account.id,
                  password: passCtrl.text,
                  masterKey: keyCtrl.text,
                );
                if (!ok) {
                  setDlgState(() {
                    dialogError = 'Contraseña o clave maestra incorrectas.';
                  });
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('Continuar'),
            ),
          ],
        ),
      ),
    );

    if (verified != true || !mounted) {
      passCtrl.dispose();
      keyCtrl.dispose();
      return;
    }

    // Paso 2: Segunda confirmación explícita Sí / No.
    final confirmedFinal = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.redAccent,
          size: 40,
        ),
        title: const Text('¿Eliminar definitivamente?'),
        content: Text(
          'Paso 2 de 2: Si pulsas "Sí", se eliminará la cuenta "${account.username}" y VAS A PERDER TODOS TUS DATOS (temáticas, temarios, tarjetas, clases de Escuela y puntuación) de forma irreversible.',
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, conservar cuenta'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, eliminar todo'),
          ),
        ],
      ),
    );

    if (confirmedFinal == true && mounted) {
      await widget.store.deleteAccount(
        accountId: account.id,
        password: passCtrl.text,
        masterKey: keyCtrl.text,
      );
      if (mounted) {
        setState(() {
          if (widget.store.accounts.isEmpty) {
            _isRegisterMode = true;
            _selectedAccountId = null;
          } else {
            _selectedAccountId = widget.store.accounts.first.id;
          }
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Cuenta "${account.username}" eliminada por completo.'),
          ),
        );
      }
    }

    passCtrl.dispose();
    keyCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.store.accounts;
    if (!_isRegisterMode && accounts.isEmpty) {
      _isRegisterMode = true;
    }
    if (_selectedAccountId == null && accounts.isNotEmpty) {
      _selectedAccountId = accounts.first.id;
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  // Identidad visual de Memorix + Mascota Memi dando la bienvenida.
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MemorixLogo(size: 56),
                      SizedBox(width: 14),
                      MemiMascot(mood: MemiMood.welcoming, size: 68),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Memorix',
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tu espacio personal de tarjetas, juegos y Escuela animada',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 22),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (accounts.isNotEmpty) ...[
                            SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<bool>(
                                segments: const [
                                  ButtonSegment(
                                    value: false,
                                    icon: Icon(Icons.login_rounded, size: 17),
                                    label: Text(
                                      'Iniciar sesión',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  ButtonSegment(
                                    value: true,
                                    icon: Icon(Icons.person_add_alt_1_rounded, size: 17),
                                    label: Text(
                                      'Nuevo perfil',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                selected: {_isRegisterMode},
                                onSelectionChanged: (sel) {
                                  setState(() {
                                    _isRegisterMode = sel.first;
                                    _errorText = null;
                                  });
                                },
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],

                          Text(
                            _isRegisterMode
                                ? 'Crea tu perfil local'
                                : 'Entra en tu perfil',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isRegisterMode
                                ? 'Empiezas desde 0 con el temario Tutorial. Tu contraseña se cifra en JSON local usando tu clave maestra.'
                                : 'Introduce tu contraseña y tu clave maestra para descifrar tus credenciales locales.',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textMuted,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),

                          if (_isRegisterMode)
                            TextField(
                              controller: _nameCtrl,
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Tu nombre o alias *',
                                hintText: 'Ej: Daniel, Ana...',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey('acc_$_selectedAccountId'),
                                    initialValue: _selectedAccountId,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Selecciona tu perfil',
                                      prefixIcon: Icon(Icons.badge_outlined),
                                    ),
                                    items: accounts
                                        .map(
                                          (a) => DropdownMenuItem(
                                            value: a.id,
                                            child: Text(
                                              a.username,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) => setState(
                                      () => _selectedAccountId = val,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  tooltip: 'Eliminar este perfil',
                                  onPressed: () {
                                    final acc = accounts.firstWhere(
                                      (a) => a.id == _selectedAccountId,
                                      orElse: () => accounts.first,
                                    );
                                    _showDeleteAccountFlow(acc);
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: Colors.redAccent,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 12),

                          TextField(
                            controller: _passwordCtrl,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: 'Contraseña *',
                              hintText: 'Mínimo 4 caracteres',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          TextField(
                            controller: _masterKeyCtrl,
                            obscureText: _obscureMasterKey,
                            onSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: 'Clave maestra (cifrado local JSON) *',
                              hintText: 'Clave para cifrar y descifrar tu acceso',
                              prefixIcon: const Icon(Icons.vpn_key_outlined),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => _obscureMasterKey = !_obscureMasterKey,
                                ),
                                icon: Icon(
                                  _obscureMasterKey
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                          ),

                          if (_errorText != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.redAccent.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.redAccent.withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: Colors.redAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorText!,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],

                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _submitting ? null : _submit,
                              icon: Icon(
                                _isRegisterMode
                                    ? Icons.rocket_launch_rounded
                                    : Icons.lock_open_rounded,
                              ),
                              label: Text(
                                _submitting
                                    ? 'Procesando cifrado...'
                                    : _isRegisterMode
                                        ? 'Crear perfil y empezar'
                                        : 'Descifrar y entrar',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
