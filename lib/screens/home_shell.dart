/// Shell de navegación multiplataforma de **Memorix** (móvil, web y escritorio).
///
/// Mantiene la barra de navegación inferior ([NavigationBar]) y el raíl lateral
/// ([NavigationRail]) **siempre visibles** incluso al entrar dentro de una
/// asignatura en *Tarjetas* o *Escuela*, mediante navegadores anidados por pestaña.
library;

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
import 'school_hub_screen.dart';

/// Contenedor principal de navegación adaptativa de **Memorix**.
///
/// Muestra un [NavigationRail] lateral en pantallas amplias (escritorio y web)
/// y una [NavigationBar] inferior en dispositivos móviles, gestionando las 5
/// secciones principales: Tarjetas, Escuela, Juegos, Crear y Perfil.
///
/// Las pestañas *Tarjetas* y *Escuela* poseen su propio [Navigator] anidado para
/// que al entrar en cualquier asignatura los iconos de navegación permanezcan
/// accesibles en el pie de la app.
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

  /// Navegador anidado de la pestaña *Tarjetas* (índice 0).
  final GlobalKey<NavigatorState> _cardsNavKey = GlobalKey<NavigatorState>();

  /// Navegador anidado de la pestaña *Escuela* (índice 1).
  final GlobalKey<NavigatorState> _schoolNavKey = GlobalKey<NavigatorState>();

  /// Abre la pestaña *Crear* en modo Tarjetas, opcionalmente precargando [topic]
  /// o apuntando a una asignatura [categoryId].
  void _openCardsEditor(StudyTopic? topic, {String? categoryId}) {
    setState(() {
      _editorDomain = EditorDomain.cards;
      _topicToEdit = topic;
      _lessonToEdit = null;
      _editorTargetCategoryId = topic?.categoryId ?? categoryId;
      _editorTargetTopicId = null;
      _selectedIndex = 3;
    });
  }

  /// Abre la pestaña *Crear* en modo Escuela, opcionalmente precargando [lesson]
  /// o preseleccionando una asignatura [categoryId] y tema [topicId] para crear
  /// una clase nueva enlazada a ese temario.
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
      _selectedIndex = 3;
    });
  }

  /// Navega directamente a la pestaña de Zona de Juegos.
  void _goToGamesTab() {
    setState(() {
      _selectedIndex = 2;
    });
  }

  /// Selecciona una pestaña; si el usuario toca la pestaña ya activa y ésta
  /// tiene rutas anidadas abiertas, regresa a la raíz de esa sección.
  void _onDestinationSelected(int idx) {
    if (idx == _selectedIndex) {
      if (idx == 0) {
        _cardsNavKey.currentState?.popUntil((route) => route.isFirst);
      } else if (idx == 1) {
        _schoolNavKey.currentState?.popUntil((route) => route.isFirst);
      }
      return;
    }
    setState(() {
      if (idx != 3) {
        _topicToEdit = null;
        _lessonToEdit = null;
        _editorTargetCategoryId = null;
        _editorTargetTopicId = null;
      }
      _selectedIndex = idx;
    });
  }

  /// Devuelve el estado del navegador anidado activo (si la pestaña usa uno).
  NavigatorState? get _activeNestedNavigator {
    if (_selectedIndex == 0) return _cardsNavKey.currentState;
    if (_selectedIndex == 1) return _schoolNavKey.currentState;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    // Escuchamos los cambios de MemorixStore para refrescar autenticación y pestañas.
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

        // Pestañas con navegadores anidados en Tarjetas y Escuela para mantener
        // la barra de navegación inferior siempre visible al abrir una asignatura.
        final pages = [
          Navigator(
            key: _cardsNavKey,
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => CategoriesScreen(
                key: const ValueKey('tab_categories'),
                store: widget.store,
                onOpenEditor: (topic, {String? categoryId}) =>
                    _openCardsEditor(topic, categoryId: categoryId),
                onOpenGames: _goToGamesTab,
              ),
            ),
          ),
          Navigator(
            key: _schoolNavKey,
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => SchoolHubScreen(
                key: const ValueKey('tab_school'),
                store: widget.store,
                onCreateOrEditLesson: (
                  lesson, {
                  String? categoryId,
                  String? topicId,
                }) =>
                    _openSchoolEditor(
                  lesson,
                  categoryId: categoryId,
                  topicId: topicId,
                ),
              ),
            ),
          ),
          GamesHubScreen(
            key: const ValueKey('tab_games'),
            store: widget.store,
            onGoCreateCards: () => _openCardsEditor(null),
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

        // IndexedStack mantiene las 5 pestañas montadas en memoria para que los
        // iconos, buscadores y pilas de navegación carguen instantáneamente.
        final tabBody = IndexedStack(
          index: _selectedIndex,
          children: pages,
        );

        // Usamos NavigationRail en escritorio/web (>= 860px) y NavigationBar en móvil.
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
                          icon: Icon(Icons.layers_outlined),
                          selectedIcon: Icon(Icons.layers_rounded),
                          label: Text('Tarjetas'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.school_outlined),
                          selectedIcon: Icon(Icons.school_rounded),
                          label: Text('Escuela'),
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
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.layers_outlined),
                      selectedIcon: Icon(Icons.layers_rounded),
                      label: 'Tarjetas',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.school_outlined),
                      selectedIcon: Icon(Icons.school_rounded),
                      label: 'Escuela',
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
              );

        // Interceptamos el botón "Atrás" del sistema para retroceder dentro de
        // la pestaña anidada antes de cerrar la aplicación.
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            final nav = _activeNestedNavigator;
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
