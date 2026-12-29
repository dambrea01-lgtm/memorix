/// Shell de navegación multiplataforma de **Memorix** (móvil, web y escritorio).
library;

import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/school_lesson.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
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
class HomeShell extends StatefulWidget {
  /// Crea el shell de navegación conectado al [store] global.
  const HomeShell({super.key, required this.store});

  /// Estado reactivo compartido por todas las pantallas hijas.
  final MemorixStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

/// Estado interno del shell de navegación y enrutamiento al Editor.
class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  EditorDomain _editorDomain = EditorDomain.cards;
  StudyTopic? _topicToEdit;
  SchoolLesson? _lessonToEdit;

  /// Abre la pestaña *Crear* en modo Tarjetas, opcionalmente precargando [topic].
  void _openCardsEditor(StudyTopic? topic) {
    setState(() {
      _editorDomain = EditorDomain.cards;
      _topicToEdit = topic;
      _lessonToEdit = null;
      _selectedIndex = 3;
    });
  }

  /// Abre la pestaña *Crear* en modo Escuela, opcionalmente precargando [lesson].
  void _openSchoolEditor(SchoolLesson? lesson) {
    setState(() {
      _editorDomain = EditorDomain.school;
      _lessonToEdit = lesson;
      _topicToEdit = null;
      _selectedIndex = 3;
    });
  }

  /// Navega directamente a la pestaña de Zona de Juegos.
  void _goToGamesTab() {
    setState(() {
      _selectedIndex = 2;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Escuchamos los cambios de MemorixStore para refrescar toda la navegación.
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

        final pages = [
          CategoriesScreen(
            key: const ValueKey('tab_categories'),
            store: widget.store,
            onOpenEditor: _openCardsEditor,
            onOpenGames: _goToGamesTab,
          ),
          SchoolHubScreen(
            key: const ValueKey('tab_school'),
            store: widget.store,
            onCreateOrEditLesson: _openSchoolEditor,
          ),
          GamesHubScreen(
            key: const ValueKey('tab_games'),
            store: widget.store,
          ),
          JsonEditorScreen(
            key: const ValueKey('tab_editor'),
            store: widget.store,
            initialDomain: _editorDomain,
            initialTopic: _topicToEdit,
            initialLesson: _lessonToEdit,
            onConsumeInitialData: () {
              if (_topicToEdit != null || _lessonToEdit != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() {
                      _topicToEdit = null;
                      _lessonToEdit = null;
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

        // Transición animada suave al cambiar entre las 5 secciones principales.
        final animatedBody = AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: pages[_selectedIndex],
        );

        // Usamos NavigationRail en escritorio/web (>= 860px) y NavigationBar en móvil.
        final isWide = MediaQuery.sizeOf(context).width >= 860;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) {
                    setState(() {
                      if (idx != 3) {
                        _topicToEdit = null;
                        _lessonToEdit = null;
                      }
                      _selectedIndex = idx;
                    });
                  },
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
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.primary, AppTheme.primaryDark],
                            ),
                            borderRadius: BorderRadius.circular(13),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.primary.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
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
                Expanded(child: animatedBody),
              ],
            ),
          );
        }

        return Scaffold(
          body: animatedBody,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) {
              setState(() {
                if (idx != 3) {
                  _topicToEdit = null;
                  _lessonToEdit = null;
                }
                _selectedIndex = idx;
              });
            },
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
      },
    );
  }
}
