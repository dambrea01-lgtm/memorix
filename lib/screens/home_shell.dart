/// Shell de navegación multiplataforma de **Memorix** (móvil, web y escritorio).
///
/// Unifica **Tarjetas y Escuela** dentro de la pestaña principal **Asignaturas**
/// (con navegador anidado para mantener siempre visible la barra inferior) junto
/// a **Juegos**, **Crear** y **Perfil**.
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

/// Contenedor principal de navegación adaptativa de **Memorix**.
///
/// Muestra un [NavigationRail] lateral en pantallas amplias (escritorio y web)
/// y una [NavigationBar] inferior en dispositivos móviles con **4 secciones**:
/// 1. **Asignaturas** (Tarjetas + Clases del Profesor Memo + acceso a Juegos por tema)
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

/// Estado interno del shell de navegación, navegador anidado y enrutamiento al Editor.
class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  EditorDomain _editorDomain = EditorDomain.cards;
  StudyTopic? _topicToEdit;
  SchoolLesson? _lessonToEdit;
  String? _editorTargetCategoryId;
  String? _editorTargetTopicId;

  /// Navegador anidado de la pestaña unificada *Asignaturas* (índice 0).
  final GlobalKey<NavigatorState> _studyNavKey = GlobalKey<NavigatorState>();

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

  /// Abre la pestaña *Crear* (índice 2) en modo Escuela (Profesor Memo).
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

  /// Selecciona una pestaña; si el usuario toca la pestaña *Asignaturas* ya
  /// activa y está dentro de una asignatura, regresa al listado principal.
  void _onDestinationSelected(int idx) {
    if (idx == _selectedIndex) {
      if (idx == 0) {
        _studyNavKey.currentState?.popUntil((route) => route.isFirst);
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

        // 4 pestañas unificadas: Asignaturas (con Navigator anidado), Juegos, Crear y Perfil.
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
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _onDestinationSelected,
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
              );

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (_selectedIndex == 0 &&
                (_studyNavKey.currentState?.canPop() ?? false)) {
              _studyNavKey.currentState!.pop();
            }
          },
          child: scaffold,
        );
      },
    );
  }
}
