/// Shell de navegación multiplataforma de **Memorix** (móvil, web y escritorio).
///
/// Mantiene el menú inferior **siempre visible** en toda la aplicación (incluso
/// dentro de tarjetas, clases del Profesor Memo y juegos) mediante navegadores
/// anidados, con un fondo elegante semitransparente y borde superior difuminado
/// que diferencia claramente el menú del contenido principal.
library;

import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import '../widgets/memorix_logo.dart';
import 'auth_screen.dart';
import 'categories_screen.dart';
import 'games_hub_screen.dart';
import 'json_editor_screen.dart';
import 'profile_screen.dart';

/// Contenedor principal de navegación adaptativa de **Memorix**.
///
/// Muestra un [NavigationRail] lateral en pantallas amplias (escritorio y web)
/// y una barra inferior elegante semitransparente ([NavigationBar]) en móvil
/// con **4 secciones**:
/// 1. **Asignaturas** (Tarjetas + Baúl + Clases del Profesor Memo + Juegos)
/// 2. **Juegos** (Zona arcade de 4 minijuegos)
/// 3. **Crear** (Asignaturas, Tarjetas y Clases del Profesor Memo)
/// 4. **Perfil** (Progreso, seguridad local y logros)
class HomeShell extends StatefulWidget {
  /// Crea el shell de navegación conectado al [store] global.
  const HomeShell({super.key, required this.store});

  /// Estado reactivo compartido por todas las pantallas hijas.
  final MemorixStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

/// Estado interno del shell de navegación, navegadores anidados y enrutamiento al Editor.
class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  EditorDomain _editorDomain = EditorDomain.cards;
  StudyTopic? _topicToEdit;
  SchoolLesson? _lessonToEdit;
  String? _editorTargetCategoryId;
  String? _editorTargetTopicId;

  /// Navegador anidado de la pestaña unificada *Asignaturas* (índice 0).
  final GlobalKey<NavigatorState> _studyNavKey = GlobalKey<NavigatorState>();

  /// Navegador anidado de la pestaña *Juegos* (índice 1) para conservar el menú inferior.
  final GlobalKey<NavigatorState> _gamesNavKey = GlobalKey<NavigatorState>();

  /// Abre la pestaña *Crear* (índice 2) en modo Tarjetas.
  void _openCardsEditor(StudyTopic? topic, {String? categoryId}) {
    setState(() {
      _editorDomain = EditorDomain.cards;
      _topicToEdit = topic;
      _lessonToEdit = null;
      _editorTargetCategoryId = topic?.categoryId ?? categoryId;
      _editorTargetTopicId = null;
      _selectedIndex = 2;
    });
  }

  /// Abre la pestaña *Crear* (índice 2) en modo Clases del Profesor Memo.
  void _openSchoolEditor(
    SchoolLesson? lesson, {
    String? categoryId,
    String? topicId,
  }) {
    setState(() {
      _editorDomain = EditorDomain.school;
      _lessonToEdit = lesson;
      _topicToEdit = null;
      _editorTargetCategoryId = lesson?.categoryId ?? categoryId;
      _editorTargetTopicId = lesson?.topicId ?? topicId;
      _selectedIndex = 2;
    });
  }

  /// Navega directamente a la pestaña de Zona de Juegos (índice 1).
  void _goToGamesTab() {
    setState(() {
      _selectedIndex = 1;
    });
  }

  /// Selecciona una pestaña; si el usuario toca la pestaña ya activa y ésta
  /// tiene rutas abiertas, vuelve a la pantalla raíz de esa sección.
  void _onDestinationSelected(int idx) {
    if (idx == _selectedIndex) {
      if (idx == 0) {
        _studyNavKey.currentState?.popUntil((route) => route.isFirst);
      } else if (idx == 1) {
        _gamesNavKey.currentState?.popUntil((route) => route.isFirst);
      }
      return;
    }
    setState(() {
      if (idx != 2) {
        _topicToEdit = null;
        _lessonToEdit = null;
        _editorTargetCategoryId = null;
        _editorTargetTopicId = null;
      }
      _selectedIndex = idx;
    });
  }

  /// Devuelve el navegador anidado correspondiente a la pestaña activa, si tiene.
  NavigatorState? get _activeNestedNav {
    if (_selectedIndex == 0) return _studyNavKey.currentState;
    if (_selectedIndex == 1) return _gamesNavKey.currentState;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        if (widget.store.isLoading) {
          return const Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text(
                    'Preparando Memorix v0.2.0...',
                    style: TextStyle(
                      color: AppTheme.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (!widget.store.isAuthenticated) {
          return AuthScreen(store: widget.store);
        }

        // 4 pestañas con navegadores anidados en Asignaturas y Juegos para que
        // el menú inferior nunca desaparezca al abrir tarjetas, clases o juegos.
        final pages = [
          Navigator(
            key: _studyNavKey,
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => CategoriesScreen(
                key: const ValueKey('tab_categories'),
                store: widget.store,
                onOpenEditor: (topic, {String? categoryId}) =>
                    _openCardsEditor(topic, categoryId: categoryId),
                onOpenSchoolEditor: (
                  lesson, {
                  String? categoryId,
                  String? topicId,
                }) =>
                    _openSchoolEditor(
                  lesson,
                  categoryId: categoryId,
                  topicId: topicId,
                ),
                onOpenGames: _goToGamesTab,
              ),
            ),
          ),
          Navigator(
            key: _gamesNavKey,
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => GamesHubScreen(
                key: const ValueKey('tab_games'),
                store: widget.store,
                onGoCreateCards: () => _openCardsEditor(null),
              ),
            ),
          ),
          JsonEditorScreen(
            key: const ValueKey('tab_editor'),
            store: widget.store,
            initialDomain: _editorDomain,
            initialTopic: _topicToEdit,
            initialLesson: _lessonToEdit,
            initialCategoryId: _editorTargetCategoryId,
            initialLinkedTopicId: _editorTargetTopicId,
            onConsumeInitialData: () {
              if (_topicToEdit != null ||
                  _lessonToEdit != null ||
                  _editorTargetCategoryId != null ||
                  _editorTargetTopicId != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() {
                      _topicToEdit = null;
                      _lessonToEdit = null;
                      _editorTargetCategoryId = null;
                      _editorTargetTopicId = null;
                    });
                  }
                });
              }
            },
          ),
          ProfileScreen(
            key: const ValueKey('tab_profile'),
            store: widget.store,
          ),
        ];

        final tabBody = IndexedStack(
          index: _selectedIndex,
          children: pages,
        );

        final isWide = MediaQuery.sizeOf(context).width >= 860;

        final scaffold = isWide
            ? Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: _onDestinationSelected,
                      extended: MediaQuery.sizeOf(context).width >= 1140,
                      backgroundColor: AppTheme.surface,
                      indicatorColor: AppTheme.primary.withValues(alpha: 0.14),
                      leading: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 12,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const MemorixLogo(size: 42),
                            if (MediaQuery.sizeOf(context).width >= 1140) ...[
                              const SizedBox(width: 12),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Memorix',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 18,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    'v0.2.0',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.auto_stories_outlined),
                          selectedIcon: Icon(Icons.auto_stories_rounded),
                          label: Text('Asignaturas'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.sports_esports_outlined),
                          selectedIcon: Icon(Icons.sports_esports_rounded),
                          label: Text('Juegos'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.add_circle_outline_rounded),
                          selectedIcon: Icon(Icons.add_circle_rounded),
                          label: Text('Crear'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(Icons.person_rounded),
                          label: Text('Perfil'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1, color: AppTheme.border),
                    Expanded(child: tabBody),
                  ],
                ),
              )
            : Scaffold(
                body: tabBody,
                bottomNavigationBar: _FrostedBottomMenuBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                ),
              );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final nav = _activeNestedNav;
            if (nav != null && nav.canPop()) {
              nav.pop();
            }
          },
          child: scaffold,
        );
      },
    );
  }
}

/// Barra inferior elegante con banda superior semitransparente difuminada y
/// efecto cristal (*frosted glass*) para separar nítidamente el menú de la pantalla.
class _FrostedBottomMenuBar extends StatelessWidget {
  const _FrostedBottomMenuBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        // Sombra suave ascendente que despega el menú del contenido principal.
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E1B4B).withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Banda superior semitransparente elegante que separa menú y pantalla.
              Container(
                height: 6,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      AppTheme.primary.withValues(alpha: 0.22),
                      const Color(0xFF38BDF8).withValues(alpha: 0.24),
                      const Color(0xFF7C3AED).withValues(alpha: 0.22),
                    ],
                  ),
                  border: Border(
                    top: BorderSide(
                      color: AppTheme.primary.withValues(alpha: 0.28),
                      width: 1,
                    ),
                  ),
                ),
              ),
              // Superficie translúcida satinada con el NavigationBar.
              Container(
                color: const Color(0xFFF6F8FF).withValues(alpha: 0.90),
                child: NavigationBar(
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  indicatorColor: AppTheme.primary.withValues(alpha: 0.16),
                  selectedIndex: selectedIndex,
                  onDestinationSelected: onDestinationSelected,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.auto_stories_outlined),
                      selectedIcon: Icon(Icons.auto_stories_rounded),
                      label: 'Asignaturas',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.sports_esports_outlined),
                      selectedIcon: Icon(Icons.sports_esports_rounded),
                      label: 'Juegos',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.add_circle_outline_rounded),
                      selectedIcon: Icon(Icons.add_circle_rounded),
                      label: 'Crear',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(Icons.person_rounded),
                      label: 'Perfil',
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
