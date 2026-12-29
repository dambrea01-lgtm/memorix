/// Pantalla de perfil del usuario, estadísticas locales y hoja de ruta de Memorix.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../state/memorix_store.dart';
import '../widgets/memi_mascot.dart';

/// Pantalla de **Perfil y Progreso** del estudiante en Memorix.
///
/// Muestra el nombre editable, rango, nivel actual, barra de experiencia,
/// estadísticas de partidas/tarjetas/clases, avance por temática y la hoja de
/// ruta evolutiva del proyecto.
class ProfileScreen extends StatelessWidget {
  /// Crea la pantalla de perfil conectada al [store] global.
  const ProfileScreen({super.key, required this.store});

  /// Almacén global desde el que se leen y actualizan los datos del usuario.
  final MemorixStore store;

  /// Muestra el JSON local de cuentas con contraseñas cifradas (verificación visual).
  Future<void> _showEncryptedVaultJson(BuildContext context) async {
    final pretty = await store.getEncryptedAccountsJsonPreview();
    if (!context.mounted) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('JSON local de cuentas cifradas'),
        content: SizedBox(
          width: 620,
          height: 360,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                pretty,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: Color(0xFFE2E8F0),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: pretty));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('JSON cifrado copiado.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: const Text('Copiar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  /// Flujo de borrado de la cuenta activa:
  /// 1) Solicita contraseña + clave maestra.
  /// 2) Segunda confirmación Sí/No advirtiendo de la pérdida total de datos.
  Future<void> _deleteCurrentAccount(BuildContext context) async {
    final account = store.activeAccount;
    if (account == null) return;

    final passCtrl = TextEditingController();
    final keyCtrl = TextEditingController();
    String? error;

    final verified = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Eliminar mi cuenta'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Paso 1 de 2: Introduce tu contraseña y clave maestra para confirmar tu identidad.',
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
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () {
                final ok = store.verifyAccountCredentials(
                  accountId: account.id,
                  password: passCtrl.text,
                  masterKey: keyCtrl.text,
                );
                if (!ok) {
                  setDlgState(() {
                    error = 'Contraseña o clave maestra incorrectas.';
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

    if (verified != true || !context.mounted) {
      passCtrl.dispose();
      keyCtrl.dispose();
      return;
    }

    final finalConfirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: Colors.redAccent,
          size: 40,
        ),
        title: const Text('¿Eliminar cuenta definitivamente?'),
        content: const Text(
          'Paso 2 de 2: Si pulsas "Sí", VAS A PERDER TODOS TUS DATOS (temáticas, temarios, tarjetas, clases de Escuela y puntuación) de forma irreversible.',
          style: TextStyle(height: 1.45),
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No, conservar datos'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, eliminar todo'),
          ),
        ],
      ),
    );

    if (finalConfirm == true) {
      await store.deleteAccount(
        accountId: account.id,
        password: passCtrl.text,
        masterKey: keyCtrl.text,
      );
    }

    passCtrl.dispose();
    keyCtrl.dispose();
  }

  /// Abre un diálogo para modificar y persistir el nombre visible del estudiante.
  Future<void> _editUsername(BuildContext context) async {
    final ctrl = TextEditingController(text: store.profile.username);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Editar nombre de usuario'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Tu nombre o alias',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (confirmed == true && ctrl.text.trim().isNotEmpty) {
      await store.updateUsername(ctrl.text.trim());
    }
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = store.profile;

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            children: [
              MemiCompanionBar(
                mood: MemiMood.proud,
                message:
                    '¡Nivel ${profile.level} (${profile.rankTitle})! Tu cuenta está cifrada localmente con clave maestra.',
              ),
              const SizedBox(height: 14),
              // User profile banner
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppTheme.primary, AppTheme.primaryDark],
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Center(
                              child: Text(
                                profile.username.isNotEmpty
                                    ? profile.username[0].toUpperCase()
                                    : 'M',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        profile.username,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Cambiar nombre',
                                      onPressed: () => _editUsername(context),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 18,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${profile.rankTitle} · Nivel ${profile.level}',
                                  style: const TextStyle(
                                    color: AppTheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  '${profile.totalPoints}',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.primary,
                                  ),
                                ),
                                const Text(
                                  'PUNTOS',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Progreso hacia Nivel ${profile.level + 1}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${profile.currentLevelPoints} / 100 pts',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: profile.levelProgress,
                          minHeight: 8,
                          backgroundColor: AppTheme.background,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Seguridad, cuenta local y paquete de ejemplo opcional.
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            color: AppTheme.primary,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Cuenta local y seguridad',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Tu contraseña se guarda cifrada con tu clave maestra en el almacenamiento JSON local.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _showEncryptedVaultJson(context),
                            icon: const Icon(Icons.vpn_key_outlined, size: 18),
                            label: const Text('Ver JSON cifrado'),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () async {
                              final added =
                                  await store.importSampleStarterPack();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      added > 0
                                          ? 'Importadas 5 temáticas de ejemplo ($added temarios y 19 clases).'
                                          : 'El paquete de ejemplo ya estaba importado en tu cuenta.',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(
                              Icons.download_for_offline_outlined,
                              size: 18,
                            ),
                            label: const Text('Importar temarios de ejemplo'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => store.logout(),
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text('Cerrar sesión'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.redAccent,
                              side: BorderSide(
                                color: Colors.redAccent.withValues(alpha: 0.45),
                              ),
                            ),
                            onPressed: () => _deleteCurrentAccount(context),
                            icon: const Icon(
                              Icons.delete_forever_outlined,
                              size: 18,
                            ),
                            label: const Text('Eliminar cuenta'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Stats Grid
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _ProfileMetricCard(
                    icon: Icons.sports_esports_rounded,
                    label: 'Partidas jugadas',
                    value: '${profile.gamesPlayed}',
                    color: AppTheme.primary,
                  ),
                  _ProfileMetricCard(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Parejas acertadas',
                    value: '${profile.correctMatches}',
                    color: AppTheme.accentMint,
                  ),
                  _ProfileMetricCard(
                    icon: Icons.style_outlined,
                    label: 'Tarjetas repasadas',
                    value: '${profile.cardsReviewed}',
                    color: const Color(0xFF0284C7),
                  ),
                  _ProfileMetricCard(
                    icon: Icons.school_rounded,
                    label: 'Clases Escuela',
                    value: '${store.schoolLessons.length}',
                    color: const Color(0xFF7C3AED),
                  ),
                  _ProfileMetricCard(
                    icon: Icons.data_object_rounded,
                    label: 'Temarios propios',
                    value: '${store.customTopicsCount}',
                    color: const Color(0xFFD97706),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Progreso por temática (base de desbloqueos)
              const Text(
                'Dominio y desbloqueo de temáticas',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'En v0.1.0 todas las temáticas iniciales están abiertas para que puedas probarlas. Aquí se refleja tu avance y en v0.2.0 añadiremos desbloqueos por puntos y logros.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 12),

              ...store.categories.map((cat) {
                final accent = AppIcons.colorFromHex(cat.colorHex);
                final completed = cat.topics
                    .where((t) => profile.completedTopicIds.contains(t.id))
                    .length;
                final total = cat.topics.length;
                final pct = total == 0 ? 0.0 : completed / total;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              AppIcons.fromKey(cat.icon),
                              color: accent,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        cat.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$completed / $total temarios',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: accent,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 6,
                                    backgroundColor: AppTheme.background,
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),

              // Roadmap
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.map_outlined, color: AppTheme.primary),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hoja de ruta · Memorix',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _RoadmapItem(
                        version: 'v0.1.0',
                        status: 'Completado',
                        description:
                            'Arquitectura multiplataforma, 5 temáticas con JSON locales, Flashcards 3D, Editor dual de JSON, juegos Conectar Conceptos y Cartas Boca Abajo, y perfil local.',
                        done: true,
                      ),
                      _RoadmapItem(
                        version: 'v0.2.0',
                        status: 'Actual',
                        description:
                            'Sección Escuela con Flutter Flame y 20 animaciones del Prof. Memo, 19 clases de ejemplo, cuadrante de diálogos moderno, 4 minijuegos (incluyendo Quiz Contrarreloj y Verdadero/Falso) y creador visual por defecto.',
                        done: true,
                      ),
                      _RoadmapItem(
                        version: 'v0.3.0',
                        status: 'Siguiente',
                        description:
                            'Sistema de desbloqueo de temarios por puntos/logros, Quiz Contrarreloj, Verdadero/Falso, repaso espaciado (SRS) y tema oscuro.',
                        done: false,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tarjeta de métrica numérica individual (partidas, aciertos, clases, etc.).
class _ProfileMetricCard extends StatelessWidget {
  const _ProfileMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 150, maxWidth: 220),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Elemento visual de la hoja de ruta por versión dentro del perfil.
class _RoadmapItem extends StatelessWidget {
  const _RoadmapItem({
    required this.version,
    required this.status,
    required this.description,
    required this.done,
  });

  final String version;
  final String status;
  final String description;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 18,
            color: done ? AppTheme.accentMint : AppTheme.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$version · $status',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textMuted,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
