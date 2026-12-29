import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import 'categories_screen.dart';
import 'games_hub_screen.dart';
import 'json_editor_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.store});

  final MemorixStore store;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  StudyTopic? _topicToEdit;

  void _openEditorWithTopic(StudyTopic? topic) {
    setState(() {
      _topicToEdit = topic;
      _selectedIndex = 2;
    });
  }

  void _goToGamesTab() {
    setState(() {
      _selectedIndex = 1;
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
                    'Cargando temarios locales de Memorix...',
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
            store: widget.store,
            onOpenEditor: _openEditorWithTopic,
            onOpenGames: _goToGamesTab,
          ),
          GamesHubScreen(store: widget.store),
          JsonEditorScreen(
            store: widget.store,
            initialTopic: _topicToEdit,
            onConsumeInitialTopic: () {
              if (_topicToEdit != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    setState(() => _topicToEdit = null);
                  }
                });
              }
            },
          ),
          ProfileScreen(store: widget.store),
        ];

        final isWide = MediaQuery.sizeOf(context).width >= 860;

        if (isWide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) {
                    setState(() {
                      if (idx != 2) _topicToEdit = null;
                      _selectedIndex = idx;
                    });
                  },
                  extended: MediaQuery.sizeOf(context).width >= 1120,
                  backgroundColor: AppTheme.surface,
                  indicatorColor: AppTheme.primary.withValues(alpha: 0.14),
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.primary, AppTheme.primaryDark],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        if (MediaQuery.sizeOf(context).width >= 1120) ...[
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
                                'v0.1.0',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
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
                      label: Text('Temáticas'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.sports_esports_outlined),
                      selectedIcon: Icon(Icons.sports_esports_rounded),
                      label: Text('Juegos'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.data_object_outlined),
                      selectedIcon: Icon(Icons.data_object_rounded),
                      label: Text('Editor JSON'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline_rounded),
                      selectedIcon: Icon(Icons.person_rounded),
                      label: Text('Perfil'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppTheme.border),
                Expanded(child: pages[_selectedIndex]),
              ],
            ),
          );
        }

        return Scaffold(
          body: pages[_selectedIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) {
              setState(() {
                if (idx != 2) _topicToEdit = null;
                _selectedIndex = idx;
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.layers_outlined),
                selectedIcon: Icon(Icons.layers_rounded),
                label: 'Temáticas',
              ),
              NavigationDestination(
                icon: Icon(Icons.sports_esports_outlined),
                selectedIcon: Icon(Icons.sports_esports_rounded),
                label: 'Juegos',
              ),
              NavigationDestination(
                icon: Icon(Icons.data_object_outlined),
                selectedIcon: Icon(Icons.data_object_rounded),
                label: 'Editor JSON',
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
