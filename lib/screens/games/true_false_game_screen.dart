/// Minijuego educativo **Verdadero o Falso Express** con sistema de 3 vidas.
library;

import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/flashcard.dart';
import '../../models/study_topic.dart';
import '../../state/memorix_store.dart';

/// Enunciado individual de Verdadero o Falso construido desde el JSON del temario.
class _TrueFalsePrompt {
  const _TrueFalsePrompt({
    required this.card,
    required this.shownDefinition,
    required this.isTruthful,
  });

  /// Tarjeta original cuyo concepto se muestra en pantalla.
  final Flashcard card;

  /// Definición mostrada al usuario (puede ser la real o la de otra tarjeta).
  final String shownDefinition;

  /// `true` si [shownDefinition] coincide con [card.definition].
  final bool isTruthful;
}

/// Minijuego educativo **Verdadero o Falso Express**.
///
/// Presenta afirmaciones rápidas (concepto + definición) generadas desde
/// los datos JSON de [topic]. El jugador dispone de 3 vidas, acumula rachas
/// y recibe retroalimentación inmediata mostrando la definición real cuando
/// un enunciado es falso para reforzar la retención activa.
class TrueFalseGameScreen extends StatefulWidget {
  /// Crea la pantalla de Verdadero o Falso Express para el [topic] indicado.
  const TrueFalseGameScreen({
    super.key,
    required this.store,
    required this.topic,
  });

  /// Almacén global de Memorix para registrar puntos y partidas jugadas.
  final MemorixStore store;

  /// Temario JSON con las tarjetas usadas para generar afirmaciones.
  final StudyTopic topic;

  @override
  State<TrueFalseGameScreen> createState() => _TrueFalseGameScreenState();
}

/// Estado de [TrueFalseGameScreen] que controla afirmaciones, vidas y feedback educativo.
class _TrueFalseGameScreenState extends State<TrueFalseGameScreen> {
  static const int _maxLives = 3;
  static const int _maxPrompts = 12;

  final math.Random _rng = math.Random();
  List<_TrueFalsePrompt> _prompts = [];
  int _index = 0;

  int _lives = _maxLives;
  int _correct = 0;
  int _mistakes = 0;
  int _streak = 0;
  int _points = 0;

  bool _answered = false;
  bool? _lastAnswerWasCorrect;
  bool _finished = false;
  bool _sessionSaved = false;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  /// Genera una ronda aleatoria equilibrada (~50% verdaderas, ~50% falsas).
  void _startNewGame() {
    final cards = List<Flashcard>.from(widget.topic.cards)..shuffle(_rng);
    final total = math.min(cards.length, _maxPrompts);
    final generated = <_TrueFalsePrompt>[];

    for (var i = 0; i < total; i++) {
      final card = cards[i];
      final canBeFalse = widget.topic.cards.length >= 2;
      final makeTrue = !canBeFalse || _rng.nextBool();

      if (makeTrue) {
        generated.add(
          _TrueFalsePrompt(
            card: card,
            shownDefinition: card.definition,
            isTruthful: true,
          ),
        );
      } else {
        final others =
            widget.topic.cards.where((c) => c.id != card.id).toList();
        final decoy = others[_rng.nextInt(others.length)];
        generated.add(
          _TrueFalsePrompt(
            card: card,
            shownDefinition: decoy.definition,
            isTruthful: false,
          ),
        );
      }
    }

    setState(() {
      _prompts = generated;
      _index = 0;
      _lives = _maxLives;
      _correct = 0;
      _mistakes = 0;
      _streak = 0;
      _points = 0;
      _answered = false;
      _lastAnswerWasCorrect = null;
      _finished = generated.isEmpty;
      _sessionSaved = false;
    });
  }

  /// Procesa la decisión del jugador (`userSaysTrue`) y actualiza vidas y racha.
  void _submitAnswer(bool userSaysTrue) {
    if (_answered || _finished) return;
    final current = _prompts[_index];
    final isRight = userSaysTrue == current.isTruthful;

    setState(() {
      _answered = true;
      _lastAnswerWasCorrect = isRight;
      if (isRight) {
        _correct++;
        _streak++;
        _points += 2 + (_streak >= 3 ? 1 : 0);
      } else {
        _mistakes++;
        _streak = 0;
        _lives = (_lives - 1).clamp(0, _maxLives);
      }
    });
  }

  /// Avanza a la siguiente tarjeta o finaliza si se acabaron las vidas o preguntas.
  void _nextPrompt() {
    if (_lives <= 0 || _index >= _prompts.length - 1) {
      _finishGame();
      return;
    }
    setState(() {
      _index++;
      _answered = false;
      _lastAnswerWasCorrect = null;
    });
  }

  /// Cierra la partida y guarda los puntos ganados en [MemorixStore].
  void _finishGame() {
    setState(() => _finished = true);
    if (!_sessionSaved) {
      _sessionSaved = true;
      widget.store.recordGameSession(
        topicId: widget.topic.id,
        gameType: 'true_false',
        earnedPoints: _points,
        correctMatches: _correct,
        completed: _lives > 0 && _correct >= (_prompts.length / 2).ceil(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verdadero o Falso Express'),
        actions: [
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
          constraints: const BoxConstraints(maxWidth: 820),
          child: _finished ? _buildResultScreen() : _buildGameBody(),
        ),
      ),
    );
  }

  /// Construye la tarjeta principal de afirmación, los botones y el panel de corrección.
  Widget _buildGameBody() {
    final prompt = _prompts[_index];
    final progress = (_index + 1) / _prompts.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // Barra de vidas, racha y progreso.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Row(
                      children: List.generate(_maxLives, (i) {
                        final active = i < _lives;
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            active
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: active ? Colors.redAccent : AppTheme.border,
                            size: 22,
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                    Text(
                      'Racha x$_streak · $_points pts',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.topic.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      '${_index + 1} / ${_prompts.length}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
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
        const SizedBox(height: 18),

        // Tarjeta de afirmación.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'CONCEPTO',
                    style: TextStyle(
                      color: AppTheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  prompt.card.concept,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: AppTheme.border),
                ),
                const Text(
                  '¿CORRESPONDE A ESTA DEFINICIÓN?',
                  style: TextStyle(
                    color: AppTheme.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  prompt.shownDefinition,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        if (!_answered)
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _submitAnswer(false),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  icon: const Icon(Icons.close_rounded, size: 22),
                  label: const Text(
                    'FALSO',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _submitAnswer(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.accentMint,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 22),
                  label: const Text(
                    'VERDADERO',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          )
        else
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: (_lastAnswerWasCorrect == true
                      ? AppTheme.accentMint
                      : Colors.redAccent)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: (_lastAnswerWasCorrect == true
                        ? AppTheme.accentMint
                        : Colors.redAccent)
                    .withValues(alpha: 0.5),
                width: 1.6,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _lastAnswerWasCorrect == true
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      color: _lastAnswerWasCorrect == true
                          ? AppTheme.accentMint
                          : Colors.redAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lastAnswerWasCorrect == true
                            ? '¡Correcto! Era ${prompt.isTruthful ? "VERDADERO" : "FALSO"}.'
                            : '¡Ups! En realidad era ${prompt.isTruthful ? "VERDADERO" : "FALSO"}.',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                if (!prompt.isTruthful) ...[
                  const SizedBox(height: 10),
                  const Text(
                    'Definición real:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    prompt.card.definition,
                    style: const TextStyle(fontSize: 13.5, height: 1.4),
                  ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _nextPrompt,
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      _lives <= 0
                          ? 'Ver resultado'
                          : _index == _prompts.length - 1
                              ? 'Finalizar'
                              : 'Siguiente afirmación',
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Construye el resumen final al completar las afirmaciones o quedarse sin vidas.
  Widget _buildResultScreen() {
    final won = _lives > 0;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  won
                      ? Icons.emoji_events_rounded
                      : Icons.favorite_border_rounded,
                  size: 56,
                  color: won ? const Color(0xFFF59E0B) : Colors.redAccent,
                ),
                const SizedBox(height: 12),
                Text(
                  won ? '¡Ráfaga completada!' : '¡Sin vidas!',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Aciertos: $_correct · Fallos: $_mistakes · +$_points puntos guardados.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _startNewGame,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Volver a jugar'),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Salir'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
