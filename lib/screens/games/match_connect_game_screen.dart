/// Minijuego educativo **Conectar Conceptos** basado en parejas por rondas.
library;

import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/flashcard.dart';
import '../../models/study_topic.dart';
import '../../state/memorix_store.dart';

/// Minijuego educativo **Conectar Conceptos**.
///
/// Divide el temario JSON en rondas de hasta 8 parejas y enfrenta al jugador
/// a relacionar cada término de la columna de conceptos con su definición
/// correspondiente, contabilizando aciertos, fallos y puntuación neta.
class MatchConnectGameScreen extends StatefulWidget {
  /// Inicia una partida de Conectar Conceptos con las tarjetas de [topic].
  const MatchConnectGameScreen({
    super.key,
    required this.store,
    required this.topic,
  });

  /// Estado global donde se guarda la puntuación al completar la partida.
  final MemorixStore store;

  /// Temario JSON origen de los pares concepto-definición.
  final StudyTopic topic;

  @override
  State<MatchConnectGameScreen> createState() => _MatchConnectGameScreenState();
}

/// Estado de [MatchConnectGameScreen] que controla rondas, selección y puntuación.
class _MatchConnectGameScreenState extends State<MatchConnectGameScreen> {
  static const int _cardsPerRound = 8;

  late List<Flashcard> _remainingCards;
  List<Flashcard> _currentRoundCards = [];
  List<Flashcard> _shuffledTerms = [];
  List<Flashcard> _shuffledDefinitions = [];

  String? _selectedTermId;
  String? _selectedDefId;
  String? _wrongTermId;
  String? _wrongDefId;

  final Set<String> _matchedIds = {};

  int _round = 1;
  int _score = 0;
  int _mistakes = 0;
  int _roundMistakes = 0;
  bool _isTransitioning = false;
  bool _gameFinished = false;
  bool _sessionSaved = false;
  String _feedbackMessage = 'Selecciona un término y después su definición.';
  bool? _feedbackPositive;

  Timer? _transitionTimer;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  @override
  void dispose() {
    _transitionTimer?.cancel();
    super.dispose();
  }

  /// Reinicia por completo la partida mezclando todas las tarjetas del temario.
  void _startNewGame() {
    _transitionTimer?.cancel();
    setState(() {
      _remainingCards = List<Flashcard>.from(widget.topic.cards)..shuffle();
      _round = 1;
      _score = 0;
      _mistakes = 0;
      _roundMistakes = 0;
      _gameFinished = false;
      _sessionSaved = false;
      _isTransitioning = false;
      _feedbackMessage = 'Selecciona un término y después su definición.';
      _feedbackPositive = null;
    });
    _startRound();
  }

  /// Toma hasta [_cardsPerRound] tarjetas restantes y baraja términos y definiciones.
  void _startRound() {
    if (_remainingCards.isEmpty) {
      _finishGame();
      return;
    }

    final count = _remainingCards.length < _cardsPerRound
        ? _remainingCards.length
        : _cardsPerRound;
    final roundCards = _remainingCards.sublist(0, count);
    _remainingCards.removeRange(0, count);

    setState(() {
      _currentRoundCards = roundCards;
      _shuffledTerms = List<Flashcard>.from(roundCards)..shuffle();
      _shuffledDefinitions = List<Flashcard>.from(roundCards)..shuffle();
      _selectedTermId = null;
      _selectedDefId = null;
      _wrongTermId = null;
      _wrongDefId = null;
      _matchedIds.clear();
      _roundMistakes = 0;
      _isTransitioning = false;
      _feedbackMessage = 'Ronda $_round: conecta las ${roundCards.length} parejas.';
      _feedbackPositive = null;
    });
  }

  /// Reinicia únicamente la ronda en curso descontando sus aciertos y fallos previos.
  void _resetRound() {
    if (_gameFinished || _isTransitioning || _currentRoundCards.isEmpty) return;
    setState(() {
      _score -= _matchedIds.length;
      _mistakes -= _roundMistakes;
      _roundMistakes = 0;
      _matchedIds.clear();
      _selectedTermId = null;
      _selectedDefId = null;
      _wrongTermId = null;
      _wrongDefId = null;
      _shuffledTerms = List<Flashcard>.from(_currentRoundCards)..shuffle();
      _shuffledDefinitions = List<Flashcard>.from(_currentRoundCards)..shuffle();
      _feedbackMessage = 'Ronda reiniciada.';
      _feedbackPositive = null;
    });
  }

  /// Selecciona o deselecciona un término en la columna izquierda y verifica pareja.
  void _onTermTap(String id) {
    if (_gameFinished || _isTransitioning || _matchedIds.contains(id)) return;
    setState(() {
      _selectedTermId = _selectedTermId == id ? null : id;
    });
    _checkPair();
  }

  /// Selecciona o deselecciona una definición en la columna derecha y verifica pareja.
  void _onDefTap(String id) {
    if (_gameFinished || _isTransitioning || _matchedIds.contains(id)) return;
    setState(() {
      _selectedDefId = _selectedDefId == id ? null : id;
    });
    _checkPair();
  }

  /// Comprueba si el término y la definición seleccionados comparten el mismo ID.
  void _checkPair() {
    if (_selectedTermId == null || _selectedDefId == null) return;

    if (_selectedTermId == _selectedDefId) {
      final matchedId = _selectedTermId!;
      setState(() {
        _matchedIds.add(matchedId);
        _score++;
        _selectedTermId = null;
        _selectedDefId = null;
        _feedbackMessage = '¡Correcto! Pareja conectada (+1).';
        _feedbackPositive = true;
      });

      if (_matchedIds.length == _currentRoundCards.length) {
        _completeRound();
      }
    } else {
      final wrongTerm = _selectedTermId;
      final wrongDef = _selectedDefId;
      setState(() {
        _mistakes++;
        _roundMistakes++;
        _wrongTermId = wrongTerm;
        _wrongDefId = wrongDef;
        _isTransitioning = true;
        _feedbackMessage = 'No coincide. ¡Inténtalo de nuevo!';
        _feedbackPositive = false;
      });

      _transitionTimer?.cancel();
      _transitionTimer = Timer(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        setState(() {
          _selectedTermId = null;
          _selectedDefId = null;
          _wrongTermId = null;
          _wrongDefId = null;
          _isTransitioning = false;
        });
      });
    }
  }

  /// Marca la ronda como completada y avanza automáticamente tras una pausa breve.
  void _completeRound() {
    setState(() {
      _isTransitioning = true;
      _feedbackMessage = '¡Ronda $_round completada!';
      _feedbackPositive = true;
    });

    _transitionTimer?.cancel();
    _transitionTimer = Timer(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      if (_remainingCards.isNotEmpty) {
        setState(() => _round++);
        _startRound();
      } else {
        _finishGame();
      }
    });
  }

  /// Concluye la partida y persiste la puntuación neta obtenida en [MemorixStore].
  void _finishGame() {
    final earnedPoints = (_score - _mistakes).clamp(1, 9999);
    setState(() {
      _gameFinished = true;
      _isTransitioning = false;
      _feedbackMessage =
          '¡Partida completada! Aciertos: $_score · Fallos: $_mistakes · +$earnedPoints pts guardados.';
      _feedbackPositive = true;
    });

    if (!_sessionSaved) {
      _sessionSaved = true;
      widget.store.recordGameSession(
        topicId: widget.topic.id,
        gameType: 'match',
        earnedPoints: earnedPoints,
        correctMatches: _score,
        completed: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPairs = _currentRoundCards.length;
    final progress = totalPairs == 0 ? 0.0 : _matchedIds.length / totalPairs;
    final netPoints = _score - _mistakes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Conectar Conceptos'),
        actions: [
          IconButton(
            tooltip: 'Reiniciar ronda',
            onPressed: _resetRound,
            icon: const Icon(Icons.replay_rounded),
          ),
          IconButton(
            tooltip: 'Nueva partida',
            onPressed: _startNewGame,
            icon: const Icon(Icons.casino_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1060),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // Header stats
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.topic.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        children: [
                          _StatPill(label: 'Ronda', value: '$_round'),
                          _StatPill(
                            label: 'Aciertos',
                            value: '$_score',
                            color: AppTheme.accentMint,
                          ),
                          _StatPill(
                            label: 'Fallos',
                            value: '$_mistakes',
                            color: Colors.redAccent,
                          ),
                          _StatPill(
                            label: 'Puntos',
                            value: '$netPoints',
                            color: AppTheme.primary,
                          ),
                          _StatPill(
                            label: 'Restantes',
                            value: '${_remainingCards.length}',
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Parejas completadas en esta ronda',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${_matchedIds.length} / $totalPairs',
                            style: const TextStyle(
                              fontSize: 13,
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
                          value: progress,
                          minHeight: 7,
                          backgroundColor: AppTheme.background,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Feedback banner
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: _feedbackPositive == true
                      ? AppTheme.accentMint.withValues(alpha: 0.12)
                      : _feedbackPositive == false
                          ? Colors.redAccent.withValues(alpha: 0.12)
                          : AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _feedbackPositive == true
                        ? AppTheme.accentMint.withValues(alpha: 0.4)
                        : _feedbackPositive == false
                            ? Colors.redAccent.withValues(alpha: 0.4)
                            : AppTheme.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _feedbackPositive == true
                          ? Icons.check_circle_rounded
                          : _feedbackPositive == false
                              ? Icons.error_outline_rounded
                              : Icons.info_outline_rounded,
                      color: _feedbackPositive == true
                          ? AppTheme.accentMint
                          : _feedbackPositive == false
                              ? Colors.redAccent
                              : AppTheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _feedbackMessage,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_gameFinished)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          size: 56,
                          color: Color(0xFFF59E0B),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          '¡Temario completado!',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Has conectado $_score parejas con $_mistakes fallos.',
                          style: const TextStyle(color: AppTheme.textMuted),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 12,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              onPressed: _startNewGame,
                              icon: const Icon(Icons.replay_rounded),
                              label: const Text('Jugar otra vez'),
                            ),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Volver'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final sideBySide = constraints.maxWidth >= 700;
                    final termsColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Text(
                            'TÉRMINOS',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        ..._shuffledTerms.map(
                          (card) => _MatchTile(
                            text: card.concept,
                            isSelected: _selectedTermId == card.id,
                            isMatched: _matchedIds.contains(card.id),
                            isWrong: _wrongTermId == card.id,
                            onTap: () => _onTermTap(card.id),
                          ),
                        ),
                      ],
                    );

                    final defsColumn = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Text(
                            'DEFINICIONES',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                              color: AppTheme.accentMint,
                            ),
                          ),
                        ),
                        ..._shuffledDefinitions.map(
                          (card) => _MatchTile(
                            text: card.definition,
                            isSelected: _selectedDefId == card.id,
                            isMatched: _matchedIds.contains(card.id),
                            isWrong: _wrongDefId == card.id,
                            onTap: () => _onDefTap(card.id),
                          ),
                        ),
                      ],
                    );

                    if (sideBySide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 4, child: termsColumn),
                          const SizedBox(width: 18),
                          Expanded(flex: 6, child: defsColumn),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        termsColumn,
                        const SizedBox(height: 18),
                        defsColumn,
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón táctil para un término o definición con estados visual de selección/acierto/error.
class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.text,
    required this.isSelected,
    required this.isMatched,
    required this.isWrong,
    required this.onTap,
  });

  final String text;
  final bool isSelected;
  final bool isMatched;
  final bool isWrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color bgColor = AppTheme.surface;
    Color borderColor = AppTheme.border;
    Color textColor = AppTheme.textPrimary;

    if (isMatched) {
      bgColor = AppTheme.accentMint.withValues(alpha: 0.14);
      borderColor = AppTheme.accentMint;
      textColor = const Color(0xFF065F46);
    } else if (isWrong) {
      bgColor = Colors.redAccent.withValues(alpha: 0.14);
      borderColor = Colors.redAccent;
    } else if (isSelected) {
      bgColor = AppTheme.primary.withValues(alpha: 0.12);
      borderColor = AppTheme.primary;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: isMatched ? null : onTap,
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: borderColor,
                width: (isSelected || isMatched || isWrong) ? 1.8 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: textColor,
                      height: 1.35,
                    ),
                  ),
                ),
                if (isMatched) ...[
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.accentMint,
                    size: 18,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Píldora compacta de marcador (ronda, aciertos, fallos, puntos o restantes).
class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    this.color = AppTheme.textPrimary,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12,
              color: AppTheme.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
