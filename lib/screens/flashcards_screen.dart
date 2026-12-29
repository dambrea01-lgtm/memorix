/// Pantalla de estudio de tarjetas (flashcards) con volteo 3D y atajos de teclado.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../models/flashcard.dart';
import '../models/study_category.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import 'games/match_connect_game_screen.dart';
import 'games/memory_flip_game_screen.dart';

/// Pantalla de estudio interactivo con **Flashcards 3D**.
///
/// Permite cambiar de temario dentro de la categoría, voltear tarjetas con
/// animación tridimensional (`CONCEPTO` ↔ `DEFINICIÓN`), mezclar, reiniciar,
/// navegar con teclado (`Espacio`, `←`, `→`) y saltar a los minijuegos.
class FlashcardsScreen extends StatefulWidget {
  /// Crea la sesión de estudio para [initialTopic] dentro de [category].
  const FlashcardsScreen({
    super.key,
    required this.store,
    required this.category,
    required this.initialTopic,
  });

  /// Almacén global donde se contabiliza cada tarjeta repasada (+1 punto).
  final MemorixStore store;

  /// Temática a la que pertenece el temario en curso.
  final StudyCategory category;

  /// Temario inicial que se cargará al abrir la pantalla.
  final StudyTopic initialTopic;

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

/// Estado interno de [FlashcardsScreen] que gestiona la animación 3D y el mazo actual.
class _FlashcardsScreenState extends State<FlashcardsScreen>
    with SingleTickerProviderStateMixin {
  late StudyTopic _currentTopic;
  late List<Flashcard> _cards;
  int _currentIndex = 0;
  bool _isFlipped = false;
  final Set<String> _reviewedIdsInSession = {};
  final FocusNode _focusNode = FocusNode();

  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _currentTopic = widget.initialTopic;
    _cards = List<Flashcard>.from(_currentTopic.cards);
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Cambia el temario activo dentro de la misma temática y reinicia el índice.
  void _selectTopic(StudyTopic topic) {
    setState(() {
      _currentTopic = topic;
      _cards = List<Flashcard>.from(topic.cards);
      _currentIndex = 0;
      _isFlipped = false;
      _reviewedIdsInSession.clear();
    });
    _flipController.value = 0;
    widget.store.selectTopic(topic.categoryId, topic.id);
  }

  /// Voltea la tarjeta actual entre Concepto y Definición y registra el repaso (+1 pt).
  void _flipCard() {
    if (_cards.isEmpty) return;
    setState(() {
      _isFlipped = !_isFlipped;
    });
    if (_isFlipped) {
      _flipController.forward();
      final cardId = _cards[_currentIndex].id;
      if (_reviewedIdsInSession.add(cardId)) {
        widget.store.recordFlashcardReviewed();
      }
    } else {
      _flipController.reverse();
    }
  }

  /// Avanza cíclicamente a la siguiente tarjeta del mazo.
  void _nextCard() {
    if (_cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + 1) % _cards.length;
      _isFlipped = false;
    });
    _flipController.value = 0;
  }

  /// Retrocede cíclicamente a la tarjeta anterior del mazo.
  void _previousCard() {
    if (_cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex - 1 + _cards.length) % _cards.length;
      _isFlipped = false;
    });
    _flipController.value = 0;
  }

  /// Baraja aleatoriamente las tarjetas en memoria sin alterar el JSON original.
  void _shuffleCards() {
    if (_cards.isEmpty) return;
    setState(() {
      _cards.shuffle();
      _currentIndex = 0;
      _isFlipped = false;
    });
    _flipController.value = 0;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tarjetas mezcladas aleatoriamente.'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  /// Restaura el orden original del temario desde la primera tarjeta.
  void _resetDeck() {
    setState(() {
      _cards = List<Flashcard>.from(_currentTopic.cards);
      _currentIndex = 0;
      _isFlipped = false;
    });
    _flipController.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppIcons.colorFromHex(widget.category.colorHex);
    final currentCard = _cards.isNotEmpty ? _cards[_currentIndex] : null;
    final progress =
        _cards.isEmpty ? 0.0 : (_currentIndex + 1) / _cards.length;

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        if (event.logicalKey == LogicalKeyboardKey.space) {
          _flipCard();
        } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
          _nextCard();
        } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _previousCard();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.category.title} · Flashcards'),
          actions: [
            IconButton(
              tooltip: 'Mezclar tarjetas',
              onPressed: _shuffleCards,
              icon: const Icon(Icons.shuffle_rounded),
            ),
            IconButton(
              tooltip: 'Reiniciar orden',
              onPressed: _resetDeck,
              icon: const Icon(Icons.refresh_rounded),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                // Topic selector & progress
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: _currentTopic.id,
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Tema seleccionado',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                items: widget.category.topics
                                    .map(
                                      (t) => DropdownMenuItem(
                                        value: t.id,
                                        child: Text(
                                          t.title,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (topicId) {
                                  if (topicId == null) return;
                                  final selected = widget.category.topics
                                      .firstWhere((t) => t.id == topicId);
                                  _selectTopic(selected);
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${_cards.isEmpty ? 0 : _currentIndex + 1} / ${_cards.length}',
                                style: TextStyle(
                                  color: accent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor: AppTheme.background,
                            color: accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 3D Flip Flashcard
                if (currentCard == null)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(
                        child: Text('Este tema no contiene tarjetas.'),
                      ),
                    ),
                  )
                else
                  GestureDetector(
                    onTap: _flipCard,
                    child: AnimatedBuilder(
                      animation: _flipAnimation,
                      builder: (context, child) {
                        final angle = _flipAnimation.value * math.pi;
                        final showBack = angle > math.pi / 2;
                        return Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, 0.001)
                            ..rotateY(angle),
                          child: showBack
                              ? Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..rotateY(math.pi),
                                  child: _FlashcardFace(
                                    label: 'DEFINICIÓN',
                                    text: currentCard.definition,
                                    hint: 'Toca la tarjeta para volver al concepto',
                                    accent: accent,
                                    isBack: true,
                                  ),
                                )
                              : _FlashcardFace(
                                  label: 'CONCEPTO',
                                  text: currentCard.concept,
                                  hint: 'Toca para ver la definición (Espacio)',
                                  accent: accent,
                                  isBack: false,
                                ),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 20),

                // Navigation controls
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _previousCard,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Anterior'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _flipCard,
                        style: FilledButton.styleFrom(backgroundColor: accent),
                        icon: const Icon(Icons.flip_rounded),
                        label: const Text('Voltear'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _nextCard,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Siguiente'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Quick launch to Games
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MatchConnectGameScreen(
                              store: widget.store,
                              topic: _currentTopic,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.hub_rounded, size: 18),
                      label: const Text('Jugar: Conectar Conceptos'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => MemoryFlipGameScreen(
                              store: widget.store,
                              topic: _currentTopic,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.grid_view_rounded, size: 18),
                      label: const Text('Jugar: Cartas Boca Abajo'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Modo profesor tip
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: accent.withValues(alpha: 0.2)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, color: AppTheme.primary),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Modo profesor',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Intenta explicar el concepto con tus propias palabras antes de voltear la tarjeta. Cada tarjeta volteada suma +1 punto a tu progreso.',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.textMuted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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

/// Cara visual (anverso o reverso) de la tarjeta 3D de estudio.
class _FlashcardFace extends StatelessWidget {
  const _FlashcardFace({
    required this.label,
    required this.text,
    required this.hint,
    required this.accent,
    required this.isBack,
  });

  final String label;
  final String text;
  final String hint;
  final Color accent;
  final bool isBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 300),
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: isBack ? accent.withValues(alpha: 0.06) : AppTheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isBack ? accent.withValues(alpha: 0.45) : AppTheme.border,
          width: isBack ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF233050).withValues(alpha: 0.09),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: isBack ? 17 : 26,
              fontWeight: isBack ? FontWeight.w500 : FontWeight.w800,
              color: AppTheme.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            hint,
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
