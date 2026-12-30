/// Pantalla principal de selección, creación y eliminación de usuarios locales.
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/user_account.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/memorix_logo.dart';

/// Pantalla principal de perfiles de **Memorix**.
///
/// Muestra de forma clara:
/// - La lista de **usuarios existentes** (si hay alguno): al pulsar sobre un
///   usuario, solicita su **contraseña** para entrar en su sesión aislada.
/// - El botón **Crear usuario**, que pide únicamente **nick + contraseña**
///   (la contraseña se cifra automáticamente en JSON local).
/// - La opción **Eliminar usuario** (solo visible si existe al menos uno), que
///   solicita la contraseña del usuario y una segunda confirmación Sí/No
///   advirtiendo de la pérdida irreversible de todos sus datos.
class AuthScreen extends StatefulWidget {
  /// Crea la pantalla principal de usuarios conectada al [store] global.
  const AuthScreen({super.key, required this.store});

  /// Almacén global de cuentas locales y datos aislados por perfil.
  final MemorixStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

/// Estado de [AuthScreen] encargado de los modales de acceso, alta y borrado.
class _AuthScreenState extends State<AuthScreen> {
  /// Abre el diálogo para crear un nuevo usuario pidiendo solo nick y contraseña.
  Future<void> _showCreateUserDialog() async {
    final nickCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var obscure = true;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.person_add_alt_1_rounded, color: AppTheme.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Crear nuevo usuario',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Incluye el Tutorial más 4 asignaturas completas (Astronomía, Botánica, Informática y Cocina). Tu contraseña se guarda cifrada localmente.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nickCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nick del usuario *',
                    hintText: 'Ej: Daniel, Ana...',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  decoration: InputDecoration(
                    labelText: 'Contraseña *',
                    hintText: 'Mínimo 4 caracteres',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setDlgState(() => obscure = !obscure),
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final res = await widget.store.registerAccount(
                  username: nickCtrl.text,
                  password: passCtrl.text,
                );
                if (!ctx.mounted) return;
                if (!res.success) {
                  setDlgState(() => error = res.error);
                  return;
                }
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.check_rounded, size: 18),
              label: const Text('Crear y entrar'),
            ),
          ],
        ),
      ),
    );

    nickCtrl.dispose();
    passCtrl.dispose();
  }

  /// Al pinchar en un usuario existente, solicita su contraseña para iniciar sesión.
  Future<void> _showLoginDialog(UserAccount account) async {
    final passCtrl = TextEditingController();
    var obscure = true;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppTheme.primary,
                child: Text(
                  account.username.isNotEmpty
                      ? account.username[0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  account.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Introduce tu contraseña para entrar en tu sesión.',
                  style: TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  autofocus: true,
                  obscureText: obscure,
                  onSubmitted: (_) async {
                    final res = await widget.store.loginAccount(
                      accountId: account.id,
                      password: passCtrl.text,
                    );
                    if (!ctx.mounted) return;
                    if (!res.success) {
                      setDlgState(() => error = res.error);
                      return;
                    }
                    Navigator.pop(ctx);
                  },
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setDlgState(() => obscure = !obscure),
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    error!,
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: () async {
                final res = await widget.store.loginAccount(
                  accountId: account.id,
                  password: passCtrl.text,
                );
                if (!ctx.mounted) return;
                if (!res.success) {
                  setDlgState(() => error = res.error);
                  return;
                }
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Entrar'),
            ),
          ],
        ),
      ),
    );

    passCtrl.dispose();
  }

  /// Permite elegir qué usuario eliminar si se pulsa el botón general "Eliminar usuario".
  Future<void> _showPickUserToDelete() async {
    final accounts = widget.store.accounts;
    if (accounts.isEmpty) return;
    if (accounts.length == 1) {
      await _showDeleteUserFlow(accounts.first);
      return;
    }

    final selected = await showDialog<UserAccount>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('¿Qué usuario quieres eliminar?'),
        content: SizedBox(
          width: 360,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: accounts.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (_, idx) {
              final acc = accounts[idx];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.redAccent.withValues(alpha: 0.14),
                  child: Text(
                    acc.username.isNotEmpty ? acc.username[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(acc.username),
                trailing: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
                onTap: () => Navigator.pop(ctx, acc),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
        ],
      ),
    );

    if (selected != null && mounted) {
      await _showDeleteUserFlow(selected);
    }
  }

  /// Flujo seguro en 2 pasos para eliminar un usuario:
  /// 1) Solicita su contraseña.
  /// 2) Segunda confirmación Sí/No avisando de que se perderán todos sus datos.
  Future<void> _showDeleteUserFlow(UserAccount account) async {
    final passCtrl = TextEditingController();
    String? dialogError;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Eliminar "${account.username}"'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paso 1 de 2: Introduce la contraseña de este usuario para autorizar la eliminación.',
                  style: TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  autofocus: true,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: Icon(Icons.lock_outline_rounded),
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
                final ok = widget.store.verifyAccountPassword(
                  accountId: account.id,
                  password: passCtrl.text,
                );
                if (!ok) {
                  setDlgState(() {
                    dialogError = 'Contraseña incorrecta.';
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
          'Paso 2 de 2: Si pulsas "Sí", se borrará el usuario "${account.username}" y VAS A PERDER TODOS TUS DATOS (temáticas, temarios, tarjetas, clases de Escuela y puntuación) para siempre.',
          style: const TextStyle(height: 1.45),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, conservar'),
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
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Usuario "${account.username}" eliminado.'),
          ),
        );
      }
    }

    passCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accounts = widget.store.accounts;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  // Logo oficial de Memorix + Mascota Memi dando la bienvenida.
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MemorixLogo(size: 56),
                      SizedBox(width: 14),
                      MemiMascot(mood: MemiMood.welcoming, size: 70),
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
                    'Elige tu perfil para estudiar o crea un usuario nuevo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 22),

                  // Lista de usuarios existentes (o estado inicial vacío).
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.people_outline_rounded,
                                color: AppTheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  accounts.isEmpty
                                      ? 'Sin usuarios todavía'
                                      : 'Usuarios disponibles (${accounts.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          if (accounts.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppTheme.background,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: const Column(
                                children: [
                                  Icon(
                                    Icons.person_add_outlined,
                                    size: 36,
                                    color: AppTheme.textMuted,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Aún no hay perfiles creados.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Pulsa "Crear usuario" para estrenar tu cuenta con el Tutorial y 4 asignaturas completas.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            Column(
                              children: accounts.map((acc) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Material(
                                    color: AppTheme.background,
                                    borderRadius: BorderRadius.circular(16),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () => _showLoginDialog(acc),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          border: Border.all(
                                            color: AppTheme.border,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 22,
                                              backgroundColor: AppTheme.primary,
                                              child: Text(
                                                acc.username.isNotEmpty
                                                    ? acc.username[0]
                                                        .toUpperCase()
                                                    : 'U',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 18,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    acc.username,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  const Text(
                                                    'Pulsa para introducir contraseña',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: AppTheme.textMuted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Eliminar usuario',
                                              onPressed: () =>
                                                  _showDeleteUserFlow(acc),
                                              icon: const Icon(
                                                Icons.delete_outline_rounded,
                                                color: Colors.redAccent,
                                                size: 20,
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right_rounded,
                                              color: AppTheme.textMuted,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),

                          const SizedBox(height: 16),

                          // Acciones principales: Crear usuario + Eliminar usuario (si existe al menos uno).
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              FilledButton.icon(
                                onPressed: _showCreateUserDialog,
                                icon: const Icon(
                                  Icons.person_add_alt_1_rounded,
                                  size: 18,
                                ),
                                label: const Text('Crear usuario'),
                              ),
                              if (accounts.isNotEmpty)
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
                                    side: BorderSide(
                                      color: Colors.redAccent
                                          .withValues(alpha: 0.45),
                                    ),
                                  ),
                                  onPressed: _showPickUserToDelete,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Eliminar usuario'),
                                ),
                            ],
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
