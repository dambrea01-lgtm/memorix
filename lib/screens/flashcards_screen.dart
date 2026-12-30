/// Pantalla de estudio de tarjetas (flashcards) con diseño visual 3D mejorado,
/// barra superior del estudiante y 5 botones creativos de clasificación por color e icono.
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
import '../widgets/memi_mascot.dart';
import '../widgets/student_top_status_bar.dart';

/// Pantalla de estudio interactivo con **Tarjetas 3D** de diseño premium.
///
/// Características:
/// - Cabecera superior creativa ([StudentTopStatusBar]) con la asignatura,
///   nick del estudiante, barra de progreso y medalla de nivel.
/// - Mazo con ilusión de profundidad 3D, borde degradado y volteo suave
///   (`CONCEPTO` ↔ `DEFINICIÓN`).
/// - **5 botones creativos de clasificación** (`Importante`, `Difícil`, `Repasar`,
///   `Dominada`, `Clave`): al pulsar uno, la tarjeta adopta su color e icono
///   de forma persistente y permite filtrar por etiqueta al repasar.
class FlashcardsScreen extends StatefulWidget {
  /// Crea la sesión de estudio para [initialTopic] dentro de [category].
  const FlashcardsScreen({
    super.key,
    required this.store,
    required this.category,
    required this.initialTopic,
  });

  /// Almacén global donde se contabiliza cada repaso y se guardan las etiquetas.
  final MemorixStore store;

  /// Asignatura a la que pertenece el temario en curso.
  final StudyCategory category;

  /// Temario inicial que se cargará al abrir la pantalla.
  final StudyTopic initialTopic;

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

/// Estado interno de [FlashcardsScreen] para volteo 3D, orden y filtro por etiqueta.
class _FlashcardsScreenState extends State<FlashcardsScreen>
    with SingleTickerProviderStateMixin {
  late String _currentTopicId;
  late List<String> _orderedCardIds;
  FlashcardTag? _activeFilterTag;
  int _currentIndex = 0;
  bool _isFlipped = false;
  final Set<String> _reviewedIdsInSession = {};
  final FocusNode _focusNode = FocusNode();

  late final AnimationController _flipController;
  late final Animation<double> _flipAnimation;

  @override
  void initState() {
    super.initState();
    _currentTopicId = widget.initialTopic.id;
    _orderedCardIds = widget.initialTopic.cards.map((c) => c.id).toList();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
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

  /// Obtiene la versión más reciente del temario activo desde [MemorixStore].
  StudyTopic get _currentTopic =>
      widget.store.topicById(_currentTopicId) ?? widget.initialTopic;

  /// Obtiene la asignatura actualizada desde [MemorixStore].
  StudyCategory get _currentCategory =>
      widget.store.categoryById(widget.category.id) ?? widget.category;

  /// Construye la lista visible de tarjetas respetando el orden actual y el filtro.
  List<Flashcard> _visibleCards(StudyTopic topic) {
    final byId = {for (final c in topic.cards) c.id: c};
    final ordered = <Flashcard>[];
    for (final id in _orderedCardIds) {
      final card = byId.remove(id);
      if (card != null) ordered.add(card);
    }
    ordered.addAll(byId.values);

    if (_activeFilterTag == null) return ordered;
    return ordered.where((c) => c.tag == _activeFilterTag).toList();
  }

  /// Cambia el temario activo dentro de la misma asignatura y reinicia el mazo.
  void _selectTopic(StudyTopic topic) {
    setState(() {
      _currentTopicId = topic.id;
      _orderedCardIds = topic.cards.map((c) => c.id).toList();
      _activeFilterTag = null;
      _currentIndex = 0;
      _isFlipped = false;
      _reviewedIdsInSession.clear();
    });
    _flipController.value = 0;
    widget.store.selectTopic(topic.categoryId, topic.id);
  }

  /// Voltea la tarjeta actual entre Concepto y Definición y registra el repaso (+1 pt).
  void _flipCard(List<Flashcard> cards) {
    if (cards.isEmpty) return;
    final safeIdx = _currentIndex.clamp(0, cards.length - 1);
    setState(() {
      _isFlipped = !_isFlipped;
    });
    if (_isFlipped) {
      _flipController.forward();
      final cardId = cards[safeIdx].id;
      if (_reviewedIdsInSession.add(cardId)) {
        final completedDeck = cards.isNotEmpty &&
            (_reviewedIdsInSession.length >= (cards.length / 2).ceil() ||
                safeIdx == cards.length - 1);
        widget.store.recordFlashcardReviewed(
          topicId: _currentTopic.id,
          markTopicCompleted: completedDeck,
        );
      }
    } else {
      _flipController.reverse();
    }
  }

  /// Avanza cíclicamente a la siguiente tarjeta visible del mazo.
  void _nextCard(List<Flashcard> cards) {
    if (cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + 1) % cards.length;
      _isFlipped = false;
    });
    _flipController.value = 0;
  }

  /// Retrocede cíclicamente a la tarjeta anterior visible del mazo.
  void _previousCard(List<Flashcard> cards) {
    if (cards.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex - 1 + cards.length) % cards.length;
      _isFlipped = false;
    });
    _flipController.value = 0;
  }

  /// Baraja aleatoriamente el orden de estudio sin alterar el orden guardado.
  void _shuffleCards(StudyTopic topic) {
    if (topic.cards.isEmpty) return;
    setState(() {
      _orderedCardIds = topic.cards.map((c) => c.id).toList()..shuffle();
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

  /// Restaura el orden original del temario y quita cualquier filtro activo.
  void _resetDeck(StudyTopic topic) {
    setState(() {
      _orderedCardIds = topic.cards.map((c) => c.id).toList();
      _activeFilterTag = null;
      _currentIndex = 0;
      _isFlipped = false;
    });
    _flipController.value = 0;
  }

  /// Asigna o quita una de las 5 etiquetas creativas sobre [card].
  Future<void> _toggleCardTag(Flashcard card, FlashcardTag tag) async {
    final nextTag = card.tag == tag ? null : tag;
    await widget.store.setFlashcardTag(
      topicId: _currentTopic.id,
      cardId: card.id,
      tag: nextTag,
    );
    // Si estamos filtrando por una etiqueta y la quitamos, evitamos índices fuera de rango.
    if (mounted && _activeFilterTag != null && nextTag != _activeFilterTag) {
      final remaining = _visibleCards(_currentTopic);
      setState(() {
        if (remaining.isEmpty) {
          _activeFilterTag = null;
          _currentIndex = 0;
        } else if (_currentIndex >= remaining.length) {
          _currentIndex = remaining.length - 1;
        }
        _isFlipped = false;
      });
      _flipController.value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final category = _currentCategory;
        final topic = _currentTopic;
        final cards = _visibleCards(topic);
        final safeIndex =
            cards.isEmpty ? 0 : _currentIndex.clamp(0, cards.length - 1);
        final currentCard = cards.isNotEmpty ? cards[safeIndex] : null;
        final subjectAccent = AppIcons.colorFromHex(category.colorHex);
        final activeTag = currentCard?.tag;
        final cardPrimaryColor = activeTag?.color ?? subjectAccent;
        final cardSecondaryColor = activeTag?.secondaryColor ??
            Color.lerp(subjectAccent, const Color(0xFF818CF8), 0.45)!;
        final deckProgress =
            cards.isEmpty ? 0.0 : (safeIndex + 1) / cards.length;
        final taggedCount = topic.cards.where((c) => c.tag != null).length;

        return KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: (event) {
            if (event is! KeyDownEvent) return;
            if (event.logicalKey == LogicalKeyboardKey.space) {
              _flipCard(cards);
            } else if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
              _nextCard(cards);
            } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
              _previousCard(cards);
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(
                '${category.title} · Tarjetas',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  tooltip: 'Mezclar tarjetas',
                  onPressed: () => _shuffleCards(topic),
                  icon: const Icon(Icons.shuffle_rounded),
                ),
                IconButton(
                  tooltip: 'Reiniciar orden',
                  onPressed: () => _resetDeck(topic),
                  icon: const Icon(Icons.refresh_rounded),
                ),
                const SizedBox(width: 6),
              ],
            ),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    // Cabecera superior creativa: Asignatura + Nick + Barra XP + Nivel.
                    StudentTopStatusBar(
                      profile: widget.store.profile,
                      category: category,
                      subtitle: topic.title,
                    ),
                    const SizedBox(height: 14),

                    // Selector de tema y progreso del mazo actual.
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey('deck_${topic.id}'),
                                    initialValue: topic.id,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Tema seleccionado',
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                    ),
                                    items: category.topics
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
                                      final selected = category.topics
                                          .firstWhere((t) => t.id == topicId);
                                      _selectTopic(selected);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        cardPrimaryColor,
                                        cardSecondaryColor,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${cards.isEmpty ? 0 : safeIndex + 1} / ${cards.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: deckProgress,
                                minHeight: 7,
                                backgroundColor: AppTheme.background,
                                color: cardPrimaryColor,
                              ),
                            ),

                            // Filtro rápido por clasificación si el usuario marcó tarjetas.
                            if (taggedCount > 0) ...[
                              const SizedBox(height: 10),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: ChoiceChip(
                                        label: Text(
                                          'Todas (${topic.cards.length})',
                                        ),
                                        selected: _activeFilterTag == null,
                                        onSelected: (_) {
                                          setState(() {
                                            _activeFilterTag = null;
                                            _currentIndex = 0;
                                            _isFlipped = false;
                                          });
                                          _flipController.value = 0;
                                        },
                                      ),
                                    ),
                                    ...FlashcardTag.values.map((tag) {
                                      final count = topic.cards
                                          .where((c) => c.tag == tag)
                                          .length;
                                      if (count == 0) {
                                        return const SizedBox.shrink();
                                      }
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(right: 6),
                                        child: ChoiceChip(
                                          avatar: Icon(
                                            tag.icon,
                                            size: 16,
                                            color: tag.color,
                                          ),
                                          label: Text('${tag.label} ($count)'),
                                          selected: _activeFilterTag == tag,
                                          selectedColor:
                                              tag.color.withValues(alpha: 0.18),
                                          onSelected: (_) {
                                            setState(() {
                                              _activeFilterTag = tag;
                                              _currentIndex = 0;
                                              _isFlipped = false;
                                            });
                                            _flipController.value = 0;
                                          },
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Tarjeta 3D mejorada con efecto de mazo apilado y cambio de color por etiqueta.
                    if (currentCard == null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(36),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.style_outlined,
                                size: 44,
                                color: AppTheme.textMuted,
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'No hay tarjetas en esta vista.',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              if (_activeFilterTag != null) ...[
                                const SizedBox(height: 10),
                                OutlinedButton(
                                  onPressed: () =>
                                      setState(() => _activeFilterTag = null),
                                  child: const Text('Ver todas las tarjetas'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      )
                    else
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          // Capa trasera del mazo (profundidad visual).
                          Positioned(
                            bottom: -10,
                            left: 20,
                            right: 20,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              height: 36,
                              decoration: BoxDecoration(
                                color:
                                    cardPrimaryColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -5,
                            left: 10,
                            right: 10,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              height: 36,
                              decoration: BoxDecoration(
                                color:
                                    cardPrimaryColor.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => _flipCard(cards),
                            child: AnimatedBuilder(
                              animation: _flipAnimation,
                              builder: (context, _) {
                                final angle = _flipAnimation.value * math.pi;
                                final showBack = angle > math.pi / 2;
                                return Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.0012)
                                    ..rotateY(angle),
                                  child: showBack
                                      ? Transform(
                                          alignment: Alignment.center,
                                          transform: Matrix4.identity()
                                            ..rotateY(math.pi),
                                          child: _FlashcardFace(
                                            label: 'DEFINICIÓN',
                                            text: currentCard.definition,
                                            hint:
                                                'Toca la tarjeta para volver al concepto',
                                            primaryColor: cardPrimaryColor,
                                            secondaryColor: cardSecondaryColor,
                                            tag: activeTag,
                                            cardNumber: safeIndex + 1,
                                            totalCards: cards.length,
                                            isBack: true,
                                          ),
                                        )
                                      : _FlashcardFace(
                                          label: 'CONCEPTO',
                                          text: currentCard.concept,
                                          hint:
                                              'Toca para girar y ver la definición (Espacio)',
                                          primaryColor: cardPrimaryColor,
                                          secondaryColor: cardSecondaryColor,
                                          tag: activeTag,
                                          cardNumber: safeIndex + 1,
                                          totalCards: cards.length,
                                          isBack: false,
                                        ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 22),

                    // Controles de navegación entre tarjetas.
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _previousCard(cards),
                            icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            label: const Text(
                              'Anterior',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => _flipCard(cards),
                            style: FilledButton.styleFrom(
                              backgroundColor: cardPrimaryColor,
                            ),
                            icon: const Icon(Icons.flip_rounded, size: 18),
                            label: const Text(
                              'Voltear',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _nextCard(cards),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: const Text(
                              'Siguiente',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Panel creativo con los 5 botones de clasificación de la tarjeta.
                    if (currentCard != null)
                      _FlashcardTagSelectorCard(
                        selectedTag: activeTag,
                        onSelectTag: (tag) => _toggleCardTag(currentCard, tag),
                      ),
                    const SizedBox(height: 16),

                    // Mascota Memi acompañando el estudio.
                    const MemiCompanionBar(
                      mood: MemiMood.studying,
                      message:
                          'Marca cada tarjeta con uno de los 5 iconos de color según cómo la lleves: así verás al instante las difíciles o importantes al repasar.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Cara visual premium (anverso o reverso) de la tarjeta 3D que adapta su color,
/// marco degradado e insignia cuando el estudiante la clasifica con un [FlashcardTag].
class _FlashcardFace extends StatelessWidget {
  const _FlashcardFace({
    required this.label,
    required this.text,
    required this.hint,
    required this.primaryColor,
    required this.secondaryColor,
    required this.tag,
    required this.cardNumber,
    required this.totalCards,
    required this.isBack,
  });

  final String label;
  final String text;
  final String hint;
  final Color primaryColor;
  final Color secondaryColor;
  final FlashcardTag? tag;
  final int cardNumber;
  final int totalCards;
  final bool isBack;

  @override
  Widget build(BuildContext context) {
    final hasTag = tag != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 320),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: hasTag
              ? [
                  primaryColor.withValues(alpha: isBack ? 0.19 : 0.12),
                  secondaryColor.withValues(alpha: isBack ? 0.11 : 0.05),
                  Colors.white,
                ]
              : isBack
                  ? [
                      primaryColor.withValues(alpha: 0.11),
                      Colors.white,
                    ]
                  : const [
                      Colors.white,
                      Color(0xFFF8FAFF),
                    ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: hasTag
              ? primaryColor.withValues(alpha: 0.72)
              : isBack
                  ? primaryColor.withValues(alpha: 0.5)
                  : AppTheme.border,
          width: hasTag ? 2.4 : (isBack ? 1.8 : 1.3),
        ),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: hasTag ? 0.24 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Franja superior con degradado que ilumina la tarjeta con su color actual.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryColor, secondaryColor],
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (tag != null)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(tag!.icon, size: 14, color: tag!.color),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                tag!.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: tag!.color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  if (tag != null) const Spacer(),
                  Text(
                    '#$cardNumber/$totalCards',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            // Cuerpo central de la tarjeta con icono sutil si está clasificada.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (tag != null) ...[
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: tag!.color.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tag!.color.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(tag!.icon, color: tag!.color, size: 24),
                    ),
                    const SizedBox(height: 14),
                  ] else
                    const SizedBox(height: 12),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isBack ? 17.5 : 25,
                      fontWeight: isBack ? FontWeight.w600 : FontWeight.w900,
                      color: AppTheme.textPrimary,
                      height: 1.42,
                      letterSpacing: isBack ? 0 : -0.3,
                    ),
                  ),
                  const SizedBox(height: 26),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 14,
                          color: primaryColor,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: primaryColor,
                              fontWeight: FontWeight.w700,
                            ),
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
    );
  }
}

/// Panel interactivo con los **5 botones creativos** para clasificar la tarjeta
/// activa (`Importante`, `Difícil`, `Repasar`, `Dominada`, `Clave`).
class _FlashcardTagSelectorCard extends StatelessWidget {
  const _FlashcardTagSelectorCard({
    required this.selectedTag,
    required this.onSelectTag,
  });

  final FlashcardTag? selectedTag;
  final ValueChanged<FlashcardTag> onSelectTag;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.palette_rounded,
                  size: 18,
                  color: AppTheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selectedTag == null
                        ? 'Clasifica esta tarjeta'
                        : 'Marcada como ${selectedTag!.label} (toca de nuevo para quitar)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: FlashcardTag.values.map((tag) {
                final isSelected = selectedTag == tag;
                return Tooltip(
                  message: tag.hint,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelectTag(tag),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? LinearGradient(
                                colors: [tag.color, tag.secondaryColor],
                              )
                            : null,
                        color: isSelected
                            ? null
                            : tag.color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? tag.color
                              : tag.color.withValues(alpha: 0.35),
                          width: isSelected ? 2 : 1,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: tag.color.withValues(alpha: 0.34),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            tag.icon,
                            size: 17,
                            color: isSelected ? Colors.white : tag.color,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tag.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isSelected ? Colors.white : tag.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
