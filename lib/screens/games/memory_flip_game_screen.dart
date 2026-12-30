/// Minijuego educativo **Cartas Boca Abajo (Memoria)** con parejas Concepto-Definición.
library;

import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/flashcard.dart';
import '../../models/study_topic.dart';
import '../../state/memorix_store.dart';

/// Distingue si una carta oculta del tablero contiene un concepto o una definición.
enum _MemoryTileKind { concept, definition }

/// Carta individual colocada boca abajo en el tablero de memoria.
class _MemoryTile {
  const _MemoryTile({
    required this.uid,
    required this.cardId,
    required this.kind,
    required this.text,
  });

  final String uid;
  final String cardId;
  final _MemoryTileKind kind;
  final String text;
}

/// Minijuego educativo **Cartas Boca Abajo (Memoria)**.
///
/// Genera un tablero de cartas ocultas diferenciando por color los conceptos
/// (morado) y las definiciones (azul). El jugador voltea dos cartas por turno
/// para emparejar cada concepto con su definición usando memoria espacial.
class MemoryFlipGameScreen extends StatefulWidget {
  /// Inicia una partida de Cartas Boca Abajo usando las tarjetas de [topic].
  const MemoryFlipGameScreen({
    super.key,
    required this.store,
    required this.topic,
  });

  /// Estado global para persistir los puntos ganados al finalizar cada ronda.
  final MemorixStore store;

  /// Temario JSON utilizado para construir las parejas ocultas.
  final StudyTopic topic;

  @override
  State<MemoryFlipGameScreen> createState() => _MemoryFlipGameScreenState();
}

/// Estado de [MemoryFlipGameScreen] que gestiona el tablero, volteos y emparejamiento.
class _MemoryFlipGameScreenState extends State<MemoryFlipGameScreen> {
  int _pairsPerRound = 6;
  late List<Flashcard> _deckPool;
  List<_MemoryTile> _tiles = [];

  final Set<String> _flippedUids = {};
  final Set<String> _matchedCardIds = {};

  _MemoryTile? _firstFlipped;
  bool _isLocked = false;
  bool _roundCompleted = false;

  int _round = 1;
  int _moves = 0;
  int _matchesCount = 0;
  int _mistakes = 0;
  String _statusText = 'Voltea dos cartas boca abajo para conectar Concepto + Definición.';
  bool? _statusPositive;

  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  /// Reinicia la partida completa desde la ronda 1 barajando todo el mazo JSON.
  void _startNewGame() {
    _hideTimer?.cancel();
    setState(() {
      _deckPool = List<Flashcard>.from(widget.topic.cards)..shuffle();
      _round = 1;
      _moves = 0;
      _matchesCount = 0;
      _mistakes = 0;
      _roundCompleted = false;
      _isLocked = false;
    });
    _dealRound();
  }

  /// Reparte un nuevo tablero de `_pairsPerRound` parejas (2 cartas por concepto).
  void _dealRound() {
    _hideTimer?.cancel();
    if (_deckPool.isEmpty) {
      _deckPool = List<Flashcard>.from(widget.topic.cards)..shuffle();
    }

    final takeCount = _deckPool.length < _pairsPerRound
        ? _deckPool.length
        : _pairsPerRound;
    final roundCards = _deckPool.sublist(0, takeCount);
    _deckPool.removeRange(0, takeCount);

    final tiles = <_MemoryTile>[];
    for (final card in roundCards) {
      tiles.add(
        _MemoryTile(
          uid: '${card.id}_concept',
          cardId: card.id,
          kind: _MemoryTileKind.concept,
          text: card.concept,
        ),
      );
      tiles.add(
        _MemoryTile(
          uid: '${card.id}_definition',
          cardId: card.id,
          kind: _MemoryTileKind.definition,
          text: card.definition,
        ),
      );
    }
    tiles.shuffle();

    setState(() {
      _tiles = tiles;
      _flippedUids.clear();
      _matchedCardIds.clear();
      _firstFlipped = null;
      _isLocked = false;
      _roundCompleted = false;
      _statusText =
          'Ronda $_round: encuentra las $takeCount parejas ocultas (Concepto + Definición).';
      _statusPositive = null;
    });
  }

  /// Voltea una carta boca abajo y evalúa si forma pareja con la carta abierta previa.
  void _onTileTap(_MemoryTile tile) {
    if (_isLocked ||
        _matchedCardIds.contains(tile.cardId) ||
        _flippedUids.contains(tile.uid)) {
      return;
    }

    setState(() {
      _flippedUids.add(tile.uid);
    });

    if (_firstFlipped == null) {
      setState(() {
        _firstFlipped = tile;
        _statusText = tile.kind == _MemoryTileKind.concept
            ? 'Ahora busca la DEFINICIÓN de "${tile.text}".'
            : 'Ahora busca el CONCEPTO que corresponde a esta definición.';
        _statusPositive = null;
      });
      return;
    }

    final first = _firstFlipped!;
    setState(() {
      _moves++;
    });

    if (first.cardId == tile.cardId && first.kind != tile.kind) {
      // Match!
      setState(() {
        _matchedCardIds.add(tile.cardId);
        _matchesCount++;
        _firstFlipped = null;
        _statusText = '¡Pareja conectada! Sigue así.';
        _statusPositive = true;
      });

      final totalPairsInRound = _tiles.length ~/ 2;
      if (_matchedCardIds.length == totalPairsInRound) {
        final earnedPoints = (totalPairsInRound * 3 - _mistakes).clamp(2, 999);
        setState(() {
          _roundCompleted = true;
          _statusText =
              '¡Ronda $_round superada en $_moves movimientos! (+$earnedPoints pts)';
          _statusPositive = true;
        });
        widget.store.recordGameSession(
          topicId: widget.topic.id,
          gameType: 'memory',
          earnedPoints: earnedPoints,
          correctMatches: totalPairsInRound,
          completed: true,
        );
      }
    } else {
      // Mismatch: show both briefly then flip back face-down.
      setState(() {
        _mistakes++;
        _isLocked = true;
        _statusText = 'No coinciden. Memoriza su posición...';
        _statusPositive = false;
      });

      _hideTimer?.cancel();
      _hideTimer = Timer(const Duration(milliseconds: 1150), () {
        if (!mounted) return;
        setState(() {
          _flippedUids.remove(first.uid);
          _flippedUids.remove(tile.uid);
          _firstFlipped = null;
          _isLocked = false;
          _statusText = 'Intenta conectar una pareja nueva.';
          _statusPositive = null;
        });
      });
    }
  }

  /// Muestra en un diálogo ampliado el texto completo de una carta abierta al mantener pulsado.
  void _showTileFullDialog(_MemoryTile tile) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tile.kind == _MemoryTileKind.concept ? 'Concepto' : 'Definición',
        ),
        content: Text(tile.text, style: const TextStyle(fontSize: 15, height: 1.5)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalPairs = _tiles.length ~/ 2;
    final progress = totalPairs == 0 ? 0.0 : _matchedCardIds.length / totalPairs;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cartas Boca Abajo'),
        actions: [
          PopupMenuButton<int>(
            tooltip: 'Número de parejas',
            initialValue: _pairsPerRound,
            onSelected: (pairs) {
              setState(() => _pairsPerRound = pairs);
              _startNewGame();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 4, child: Text('4 parejas (8 cartas)')),
              PopupMenuItem(value: 6, child: Text('6 parejas (12 cartas)')),
              PopupMenuItem(value: 8, child: Text('8 parejas (16 cartas)')),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(Icons.grid_view_rounded, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '$_pairsPerRound pares',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Nueva partida',
            onPressed: _startNewGame,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // Stats bar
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
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          _BadgeMetric(label: 'Ronda', value: '$_round'),
                          _BadgeMetric(
                            label: 'Conectadas',
                            value: '${_matchedCardIds.length}/$totalPairs',
                            color: AppTheme.accentMint,
                          ),
                          _BadgeMetric(label: 'Movimientos', value: '$_moves'),
                          _BadgeMetric(
                            label: 'Fallos',
                            value: '$_mistakes',
                            color: Colors.redAccent,
                          ),
                          _BadgeMetric(
                            label: 'Aciertos totales',
                            value: '$_matchesCount',
                            color: AppTheme.primary,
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
                          color: AppTheme.accentMint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Status bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: _statusPositive == true
                      ? AppTheme.accentMint.withValues(alpha: 0.12)
                      : _statusPositive == false
                          ? Colors.redAccent.withValues(alpha: 0.12)
                          : AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _statusPositive == true
                        ? AppTheme.accentMint.withValues(alpha: 0.4)
                        : _statusPositive == false
                            ? Colors.redAccent.withValues(alpha: 0.4)
                            : AppTheme.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _statusPositive == true
                          ? Icons.auto_awesome_rounded
                          : _statusPositive == false
                              ? Icons.visibility_outlined
                              : Icons.touch_app_rounded,
                      color: _statusPositive == true
                          ? AppTheme.accentMint
                          : _statusPositive == false
                              ? Colors.redAccent
                              : AppTheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _statusText,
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

              if (_roundCompleted) ...[
                Card(
                  color: AppTheme.accentMint.withValues(alpha: 0.08),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          color: Color(0xFFF59E0B),
                          size: 40,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '¡Ronda $_round completada!',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Movimientos: $_moves · Fallos: $_mistakes. ¿Listo para la siguiente ronda?',
                                style: const TextStyle(color: AppTheme.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: () {
                            setState(() => _round++);
                            _dealRound();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.accentMint,
                          ),
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Siguiente ronda'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Board grid of face-down cards
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 900
                      ? 4
                      : constraints.maxWidth >= 540
                          ? 3
                          : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _tiles.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 158,
                    ),
                    itemBuilder: (context, index) {
                      final tile = _tiles[index];
                      final isMatched = _matchedCardIds.contains(tile.cardId);
                      final isFaceUp =
                          isMatched || _flippedUids.contains(tile.uid);
                      final isConcept = tile.kind == _MemoryTileKind.concept;

                      return GestureDetector(
                        onTap: () => _onTileTap(tile),
                        onLongPress: isFaceUp
                            ? () => _showTileFullDialog(tile)
                            : null,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: !isFaceUp
                                ? LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: isConcept
                                        ? const [
                                            Color(0xFF6C63FF),
                                            Color(0xFF4F46E5),
                                          ]
                                        : const [
                                            Color(0xFF0EA5E9),
                                            Color(0xFF0284C7),
                                          ],
                                  )
                                : null,
                            color: isFaceUp
                                ? (isMatched
                                    ? AppTheme.accentMint.withValues(alpha: 0.14)
                                    : AppTheme.surface)
                                : null,
                            border: Border.all(
                              color: isMatched
                                  ? AppTheme.accentMint
                                  : isFaceUp
                                      ? AppTheme.primary
                                      : Colors.transparent,
                              width: isFaceUp ? 2 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.06),
                                blurRadius: 12,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: isFaceUp
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (isConcept
                                                    ? AppTheme.primary
                                                    : const Color(0xFF0284C7))
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            isConcept ? 'CONCEPTO' : 'DEFINICIÓN',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              color: isConcept
                                                  ? AppTheme.primary
                                                  : const Color(0xFF0284C7),
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        if (isMatched)
                                          const Icon(
                                            Icons.check_circle_rounded,
                                            color: AppTheme.accentMint,
                                            size: 16,
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Expanded(
                                      child: SingleChildScrollView(
                                        child: Text(
                                          tile.text,
                                          style: TextStyle(
                                            fontSize: isConcept ? 14 : 12,
                                            fontWeight: isConcept
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                            color: AppTheme.textPrimary,
                                            height: 1.3,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      isConcept
                                          ? Icons.lightbulb_outline_rounded
                                          : Icons.description_outlined,
                                      color: Colors.white.withValues(alpha: 0.92),
                                      size: 30,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      isConcept ? 'CONCEPTO' : 'DEFINICIÓN',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.9),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Toca para voltear',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.7),
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 14),
              const Text(
                'Consejo: las cartas moradas ocultan conceptos y las azules ocultan definiciones. Mantén pulsada una carta abierta si quieres leerla ampliada.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Indicador numérico compacto del tablero (ronda, conectadas, movimientos y fallos).
class _BadgeMetric extends StatelessWidget {
  const _BadgeMetric({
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(10),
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
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
