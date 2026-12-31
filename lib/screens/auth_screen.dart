/// Pantalla principal animada de selección, creación y eliminación de usuarios
/// locales con bóveda JSON cifrada y validación de contraseña segura.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/security/local_crypto_service.dart';
import '../core/theme/app_theme.dart';
import '../models/user_account.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';
import '../widgets/memorix_logo.dart';

/// Paleta de degradados vibrantes para diferenciar visualmente a cada usuario.
const List<List<Color>> _userAvatarGradients = [
  [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  [Color(0xFF0EA5E9), Color(0xFF2563EB)],
  [Color(0xFF10B981), Color(0xFF059669)],
  [Color(0xFFF59E0B), Color(0xFFEA580C)],
  [Color(0xFFEC4899), Color(0xFFE11D48)],
  [Color(0xFF8B5CF6), Color(0xFFD946EF)],
];

/// Pantalla principal animada y multiusuario de **Memorix**.
///
/// Ofrece una bienvenida profesional y dinámica con:
/// - Fondo degradado animado con orbes flotantes y la mascota **Memi** junto al
///   logotipo oficial.
/// - Lista de **usuarios existentes** con avatares en degradado: al pulsar en
///   cualquiera de ellos, solicita su contraseña para descifrar su bóveda JSON
///   local y abrir su sesión aislada.
/// - Botón creativo **Crear usuario** con medidor en vivo de **contraseña
///   segura** (mínimo 8 caracteres, mayúscula, minúscula y número + confirmación).
/// - Botón **Eliminar usuario** (si existe al menos uno) con verificación de
///   contraseña y doble confirmación Sí/No.
class AuthScreen extends StatefulWidget {
  /// Crea la pantalla principal de usuarios conectada al [store] global.
  const AuthScreen({super.key, required this.store});

  /// Almacén global de cuentas locales y bóvedas cifradas por perfil.
  final MemorixStore store;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

/// Estado de [AuthScreen] encargado de la animación ambiental y los modales
/// de creación, inicio de sesión multiusuario y eliminación protegida.
class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _bgController.dispose();
    super.dispose();
  }

  /// Selecciona un degradado consistente y vistoso para el avatar de [account].
  List<Color> _gradientForAccount(UserAccount account, int index) {
    final seed = account.username.codeUnits.fold<int>(index, (a, b) => a + b);
    return _userAvatarGradients[seed.abs() % _userAvatarGradients.length];
  }

  /// Devuelve el color asociado al nivel de fortaleza [score] (0..4).
  Color _strengthColor(int score) {
    return switch (score) {
      0 || 1 => Colors.redAccent,
      2 => const Color(0xFFF59E0B),
      3 => const Color(0xFF0EA5E9),
      _ => const Color(0xFF10B981),
    };
  }

  /// Abre el diálogo de alta de usuario con medidor en vivo de contraseña segura.
  Future<void> _showCreateUserDialog() async {
    final nickCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var obscure = true;
    var obscureConfirm = true;
    var submitting = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final assessment = LocalCryptoService.evaluatePassword(passCtrl.text);
          final strengthColor = _strengthColor(assessment.score);
          final strengthProgress = (assessment.score / 4).clamp(0.08, 1.0);

          Future<void> submit() async {
            if (submitting) return;
            if (passCtrl.text != confirmCtrl.text) {
              setDlgState(
                () => error = 'Las contraseñas no coinciden. Revísalas.',
              );
              return;
            }
            setDlgState(() {
              submitting = true;
              error = null;
            });
            final res = await widget.store.registerAccount(
              username: nickCtrl.text,
              password: passCtrl.text,
            );
            if (!ctx.mounted) return;
            if (!res.success) {
              setDlgState(() {
                submitting = false;
                error = res.error;
              });
              return;
            }
            Navigator.pop(ctx);
          }

          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person_add_alt_1_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Crear nuevo usuario',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_rounded,
                          size: 18,
                          color: AppTheme.primary,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Tus asignaturas, tarjetas y clases se cifrarán en un archivo JSON local con tu contraseña. Incluye el Tutorial + 4 asignaturas.',
                            style: TextStyle(
                              fontSize: 12.2,
                              color: AppTheme.textPrimary,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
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
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: obscure,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setDlgState(() => error = null),
                    decoration: InputDecoration(
                      labelText: 'Contraseña segura *',
                      hintText: 'Ej: Memorix2026',
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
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
                  const SizedBox(height: 10),
                  // Barra de fortaleza en vivo.
                  Row(
                    children: [
                      const Text(
                        'Seguridad:',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          passCtrl.text.isEmpty
                              ? 'Pendiente'
                              : assessment.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: passCtrl.text.isEmpty
                                ? AppTheme.textMuted
                                : strengthColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: passCtrl.text.isEmpty ? 0.0 : strengthProgress,
                      minHeight: 6,
                      backgroundColor: AppTheme.border,
                      valueColor: AlwaysStoppedAnimation<Color>(strengthColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Chips de requisitos obligatorios (adaptables sin overflow).
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _PasswordRuleChip(
                        label: '8+ car.',
                        met: assessment.hasMinLength,
                      ),
                      _PasswordRuleChip(
                        label: 'Mayúscula',
                        met: assessment.hasUppercase,
                      ),
                      _PasswordRuleChip(
                        label: 'Minúscula',
                        met: assessment.hasLowercase,
                      ),
                      _PasswordRuleChip(
                        label: 'Número',
                        met: assessment.hasDigit,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: obscureConfirm,
                    onChanged: (_) => setDlgState(() => error = null),
                    onSubmitted: (_) => submit(),
                    decoration: InputDecoration(
                      labelText: 'Confirmar contraseña *',
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        onPressed: () => setDlgState(
                          () => obscureConfirm = !obscureConfirm,
                        ),
                        icon: Icon(
                          obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.redAccent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: submitting ? null : submit,
                icon: Icon(
                  submitting ? Icons.hourglass_top_rounded : Icons.check_rounded,
                  size: 18,
                ),
                label: Text(submitting ? 'Cifrando...' : 'Crear y entrar'),
              ),
            ],
          );
        },
      ),
    );

    nickCtrl.dispose();
    passCtrl.dispose();
    confirmCtrl.dispose();
  }

  /// Al pulsar sobre un usuario existente, solicita su contraseña para
  /// descifrar su bóveda JSON local e iniciar sesión.
  Future<void> _showLoginDialog(UserAccount account, int index) async {
    final passCtrl = TextEditingController();
    var obscure = true;
    var submitting = false;
    String? error;
    final grad = _gradientForAccount(account, index);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          Future<void> submit() async {
            if (submitting) return;
            setDlgState(() {
              submitting = true;
              error = null;
            });
            final res = await widget.store.loginAccount(
              accountId: account.id,
              password: passCtrl.text,
            );
            if (!ctx.mounted) return;
            if (!res.success) {
              setDlgState(() {
                submitting = false;
                error = res.error;
              });
              return;
            }
            Navigator.pop(ctx);
          }

          return AlertDialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: grad),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    account.username.isNotEmpty
                        ? account.username[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        account.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Desbloquear bóveda local',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
                    'Introduce tu contraseña para descifrar tus asignaturas, tarjetas y progreso.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textMuted,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    autofocus: true,
                    obscureText: obscure,
                    onChanged: (_) => setDlgState(() => error = null),
                    onSubmitted: (_) => submit(),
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.redAccent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.2,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: submitting ? null : () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: submitting ? null : submit,
                icon: Icon(
                  submitting
                      ? Icons.hourglass_top_rounded
                      : Icons.lock_open_rounded,
                  size: 18,
                ),
                label: Text(submitting ? 'Descifrando...' : 'Entrar'),
              ),
            ],
          );
        },
      ),
    );

    passCtrl.dispose();
  }

  /// Permite elegir qué usuario eliminar al pulsar el botón "Eliminar usuario".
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
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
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
                    acc.username.isNotEmpty
                        ? acc.username[0].toUpperCase()
                        : 'U',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  acc.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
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

  /// Flujo seguro en 2 pasos para eliminar un usuario y su bóveda JSON cifrada:
  /// 1) Verifica su contraseña.
  /// 2) Segunda confirmación Sí/No avisando de la pérdida irreversible de datos.
  Future<void> _showDeleteUserFlow(UserAccount account) async {
    final passCtrl = TextEditingController();
    String? dialogError;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 20,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: Text('Eliminar "${account.username}"'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paso 1 de 2: Introduce la contraseña de este usuario para autorizar la eliminación.',
                  style: TextStyle(fontSize: 13.2, color: AppTheme.textMuted),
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
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.redAccent,
          size: 40,
        ),
        title: const Text('¿Eliminar definitivamente?'),
        content: Text(
          'Paso 2 de 2: Si pulsas "Sí", se borrará el usuario "${account.username}" y su archivo JSON cifrado. VAS A PERDER TODOS TUS DATOS (asignaturas, temarios, tarjetas, clases del Profesor Memo y puntuación) para siempre.',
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
      body: Stack(
        children: [
          // Fondo atmosférico animado con degradado profundo y orbes flotantes.
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _bgController,
              builder: (context, _) {
                final t = _bgController.value * math.pi * 2;
                return CustomPaint(
                  painter: _AnimatedAuthBackdropPainter(phase: t),
                );
              },
            ),
          ),

          // Contenido principal adaptable y protegido contra desbordamiento.
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 20,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      // Cabecera hero animada con logotipo Memi + mascota viva.
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Colors.white.withValues(alpha: 0.16),
                              Colors.white.withValues(alpha: 0.06),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                          ),
                        ),
                        child: Column(
                          children: [
                            // Emblema Memi + mascota animada flotando juntos.
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const MemorixLogo(size: 60),
                                const SizedBox(width: 14),
                                MemiMascot(
                                  mood: MemiMood.welcoming,
                                  size: 76,
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(MemiMood.welcoming.tapQuip),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Memorix',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tu academia inteligente de tarjetas, clases y minijuegos',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.86),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 14),
                            // Insignias creativas de capacidades (Wrap anti-overflow).
                            const Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              alignment: WrapAlignment.center,
                              children: [
                                _HeroFeatureChip(
                                  icon: Icons.verified_user_rounded,
                                  label: 'JSON Cifrado',
                                  color: Color(0xFF34D399),
                                ),
                                _HeroFeatureChip(
                                  icon: Icons.school_rounded,
                                  label: 'Profesor Memo',
                                  color: Color(0xFFC084FC),
                                ),
                                _HeroFeatureChip(
                                  icon: Icons.style_rounded,
                                  label: 'Tarjetas 3D',
                                  color: Color(0xFF38BDF8),
                                ),
                                _HeroFeatureChip(
                                  icon: Icons.sports_esports_rounded,
                                  label: '4 Minijuegos',
                                  color: Color(0xFFFBBF24),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Panel elegante de perfiles multiusuario y acciones.
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.96),
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A)
                                  .withValues(alpha: 0.24),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.groups_rounded,
                                    color: AppTheme.primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        accounts.isEmpty
                                            ? 'Crea tu primer perfil'
                                            : 'Usuarios disponibles (${accounts.length})',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const Text(
                                        'Cada cuenta cifra su propio JSON local',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.8,
                                          color: AppTheme.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (accounts.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      AppTheme.primary.withValues(alpha: 0.06),
                                      const Color(0xFF0EA5E9)
                                          .withValues(alpha: 0.06),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: AppTheme.primary
                                        .withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.primary
                                                .withValues(alpha: 0.16),
                                            blurRadius: 14,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 28,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Aún no hay perfiles creados',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Pulsa "Crear usuario" para proteger tus estudios con contraseña segura y estrenar 5 asignaturas listas.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: AppTheme.textMuted,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Column(
                                children: List.generate(accounts.length, (idx) {
                                  final acc = accounts[idx];
                                  final grad = _gradientForAccount(acc, idx);
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Material(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(18),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(18),
                                        onTap: () => _showLoginDialog(acc, idx),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 11,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                              color: grad.first
                                                  .withValues(alpha: 0.28),
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 44,
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin: Alignment.topLeft,
                                                    end: Alignment.bottomRight,
                                                    colors: grad,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: grad.first
                                                          .withValues(
                                                        alpha: 0.30,
                                                      ),
                                                      blurRadius: 10,
                                                      offset:
                                                          const Offset(0, 4),
                                                    ),
                                                  ],
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  acc.username.isNotEmpty
                                                      ? acc.username[0]
                                                          .toUpperCase()
                                                      : 'U',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w900,
                                                    fontSize: 19,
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
                                                        fontSize: 15.5,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppTheme
                                                            .textPrimary,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          Icons.lock_rounded,
                                                          size: 12,
                                                          color: grad.first,
                                                        ),
                                                        const SizedBox(
                                                          width: 4,
                                                        ),
                                                        const Expanded(
                                                          child: Text(
                                                            'Pulsa para desbloquear',
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style: TextStyle(
                                                              fontSize: 11.8,
                                                              color: AppTheme
                                                                  .textMuted,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'Eliminar usuario',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                onPressed: () =>
                                                    _showDeleteUserFlow(acc),
                                                icon: const Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: Colors.redAccent,
                                                  size: 20,
                                                ),
                                              ),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: grad.first
                                                      .withValues(alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Icon(
                                                  Icons.login_rounded,
                                                  color: grad.first,
                                                  size: 18,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),

                            const SizedBox(height: 16),

                            // Botones creativos principales.
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _CreativeGradientButton(
                                  icon: Icons.person_add_alt_1_rounded,
                                  label: 'Crear usuario',
                                  onPressed: _showCreateUserDialog,
                                ),
                                if (accounts.isNotEmpty)
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.redAccent,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 13,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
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
                                    label: const Text(
                                      'Eliminar usuario',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip translúcido de característica destacada en el hero de inicio.
class _HeroFeatureChip extends StatelessWidget {
  const _HeroFeatureChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Chip compacto que indica si un requisito de contraseña segura se cumple.
class _PasswordRuleChip extends StatelessWidget {
  const _PasswordRuleChip({
    required this.label,
    required this.met,
  });

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final color = met ? const Color(0xFF10B981) : AppTheme.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: met
            ? const Color(0xFF10B981).withValues(alpha: 0.12)
            : AppTheme.background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: met
              ? const Color(0xFF10B981).withValues(alpha: 0.45)
              : AppTheme.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón principal con degradado vibrante y sombra luminosa para crear cuenta.
class _CreativeGradientButton extends StatelessWidget {
  const _CreativeGradientButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED), Color(0xFF0EA5E9)],
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withValues(alpha: 0.34),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white, size: 18),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pintor del fondo animado con degradado índigo profundo y orbes suaves.
class _AnimatedAuthBackdropPainter extends CustomPainter {
  const _AnimatedAuthBackdropPainter({required this.phase});

  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Degradado principal moderno y profesional.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E1B4B),
            Color(0xFF312E81),
            Color(0xFF4C1D95),
            Color(0xFF0F172A),
          ],
          stops: [0.0, 0.36, 0.72, 1.0],
        ).createShader(rect),
    );

    // Orbes luminosos flotando suavemente.
    void drawOrb(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final w = size.width;
    final h = size.height;
    drawOrb(
      Offset(
        w * (0.18 + 0.06 * math.sin(phase)),
        h * (0.16 + 0.04 * math.cos(phase)),
      ),
      w * 0.42,
      const Color(0xFF38BDF8).withValues(alpha: 0.24),
    );
    drawOrb(
      Offset(
        w * (0.86 + 0.05 * math.cos(phase * 1.2)),
        h * (0.28 + 0.05 * math.sin(phase * 1.2)),
      ),
      w * 0.38,
      const Color(0xFFC084FC).withValues(alpha: 0.22),
    );
    drawOrb(
      Offset(
        w * (0.50 + 0.07 * math.sin(phase * 0.8)),
        h * (0.88 + 0.04 * math.cos(phase * 0.8)),
      ),
      w * 0.48,
      const Color(0xFF6366F1).withValues(alpha: 0.22),
    );
  }

  @override
  bool shouldRepaint(covariant _AnimatedAuthBackdropPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
