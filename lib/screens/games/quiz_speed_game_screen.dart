/// Minijuego educativo **Quiz Contrarreloj** de opción múltiple basado en JSON.
library;

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/flashcard.dart';
import '../../models/study_topic.dart';
import '../../state/memorix_store.dart';

/// Pregunta de opción múltiple generada dinámicamente a partir de un temario JSON.
class _QuizQuestion {
  const _QuizQuestion({
    required this.targetCard,
    required this.options,
  });

  /// Tarjeta objetivo cuya respuesta correcta debe identificar el usuario.
  final Flashcard targetCard;

  /// Lista mezclada de hasta 4 tarjetas candidatas (1 correcta + distractores).
  final List<Flashcard> options;
}

/// Minijuego educativo **Quiz Contrarreloj**.
///
/// Genera preguntas tipo test de 4 opciones usando directamente los datos JSON
/// de [topic]. Incluye temporizador por pregunta, bonificación por rapidez,
/// multiplicador de racha y cambio de dirección (Concepto → Definición o viceversa).
class QuizSpeedGameScreen extends StatefulWidget {
  /// Crea la pantalla del juego Quiz Contrarreloj para un [topic] concreto.
  const QuizSpeedGameScreen({
    super.key,
    required this.store,
    required this.topic,
  });

  /// Almacén global donde se guardan puntos y estadísticas al finalizar.
  final MemorixStore store;

  /// Temario JSON del cual se extraen preguntas y distractores.
  final StudyTopic topic;

  @override
  State<QuizSpeedGameScreen> createState() => _QuizSpeedGameScreenState();
}

/// Estado interno de [QuizSpeedGameScreen] que gestiona temporizador, rachas y resumen.
class _QuizSpeedGameScreenState extends State<QuizSpeedGameScreen> {
  static const int _secondsPerQuestion = 20;
  static const int _maxQuestionsPerMatch = 10;

  final math.Random _rng = math.Random();
  List<_QuizQuestion> _questions = [];
  int _currentIndex = 0;

  /// Si es `true`, pregunta el Concepto y las opciones son Definiciones.
  /// Si es `false`, pregunta la Definición y las opciones son Conceptos.
  bool _askConcept = true;

  int _secondsLeft = _secondsPerQuestion;
  Timer? _countdownTimer;
  Timer? _nextQuestionTimer;

  String? _selectedOptionId;
  bool _answered = false;
  bool _timedOut = false;
  bool _gameFinished = false;
  bool _sessionSaved = false;

  int _correctCount = 0;
  int _mistakesCount = 0;
  int _streak = 0;
  int _bestStreak = 0;
  int _points = 0;
  final List<Flashcard> _missedCards = [];

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _nextQuestionTimer?.cancel();
    super.dispose();
  }

  /// Prepara una nueva partida mezclando tarjetas y generando distractores.
  void _startNewGame() {
    _countdownTimer?.cancel();
    _nextQuestionTimer?.cancel();

    final pool = List<Flashcard>.from(widget.topic.cards)..shuffle(_rng);
    final count = math.min(pool.length, _maxQuestionsPerMatch);
    final selected = pool.sublist(0, count);

    final builtQuestions = selected.map((target) {
      final distractors = widget.topic.cards
          .where((c) => c.id != target.id)
          .toList()
        ..shuffle(_rng);
      final opts = <Flashcard>[
        target,
        ...distractors.take(3),
      ]..shuffle(_rng);
      return _QuizQuestion(targetCard: target, options: opts);
    }).toList();

    setState(() {
      _questions = builtQuestions;
      _currentIndex = 0;
      _correctCount = 0;
      _mistakesCount = 0;
      _streak = 0;
      _bestStreak = 0;
      _points = 0;
      _missedCards.clear();
      _selectedOptionId = null;
      _answered = false;
      _timedOut = false;
      _gameFinished = builtQuestions.isEmpty;
      _sessionSaved = false;
    });

    if (builtQuestions.isNotEmpty) {
      _startQuestionTimer();
    }
  }

  /// Arranca el temporizador descendente de [_secondsPerQuestion] segundos.
  void _startQuestionTimer() {
    _countdownTimer?.cancel();
    setState(() {
      _secondsLeft = _secondsPerQuestion;
      _selectedOptionId = null;
      _answered = false;
      _timedOut = false;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        timer.cancel();
        _handleTimeout();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  /// Gestiona el agotamiento del tiempo como respuesta fallida y avanza.
  void _handleTimeout() {
    if (_answered || _gameFinished) return;
    final current = _questions[_currentIndex];
    setState(() {
      _answered = true;
      _timedOut = true;
      _mistakesCount++;
      _streak = 0;
      _missedCards.add(current.targetCard);
    });
    _scheduleNextQuestion();
  }

  /// Evalúa la opción seleccionada por el usuario y otorga puntos + racha.
  void _selectOption(Flashcard chosen) {
    if (_answered || _gameFinished) return;
    _countdownTimer?.cancel();

    final current = _questions[_currentIndex];
    final isCorrect = chosen.id == current.targetCard.id;

    setState(() {
      _answered = true;
      _selectedOptionId = chosen.id;
      if (isCorrect) {
        _correctCount++;
        _streak++;
        if (_streak > _bestStreak) _bestStreak = _streak;
        // Base 3 pts + bonus por rapidez + bonus por racha.
        final speedBonus = (_secondsLeft / 5).floor();
        final streakBonus = _streak >= 3 ? 2 : 0;
        _points += 3 + speedBonus + streakBonus;
      } else {
        _mistakesCount++;
        _streak = 0;
        _missedCards.add(current.targetCard);
      }
    });

    _scheduleNextQuestion();
  }

  /// Espera brevemente para que el alumno vea la corrección y pasa a la siguiente.
  void _scheduleNextQuestion() {
    _nextQuestionTimer?.cancel();
    _nextQuestionTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      if (_currentIndex < _questions.length - 1) {
        setState(() => _currentIndex++);
        _startQuestionTimer();
      } else {
        _finishGame();
      }
    });
  }

  /// Concluye la partida y persiste la puntuación en [MemorixStore].
  void _finishGame() {
    _countdownTimer?.cancel();
    setState(() => _gameFinished = true);

    if (!_sessionSaved) {
      _sessionSaved = true;
      widget.store.recordGameSession(
        topicId: widget.topic.id,
        gameType: 'quiz',
        earnedPoints: _points,
        correctMatches: _correctCount,
        completed: _correctCount >= (_questions.length / 2).ceil(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final timerRatio = _secondsLeft / _secondsPerQuestion;
    final timerColor = _secondsLeft > 10
        ? AppTheme.accentMint
        : _secondsLeft > 5
            ? const Color(0xFFF59E0B)
            : Colors.redAccent;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz Contrarreloj'),
        actions: [
          TextButton.icon(
            onPressed: () {
              setState(() => _askConcept = !_askConcept);
              _startNewGame();
            },
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(_askConcept ? 'Modo: Concepto' : 'Modo: Definición'),
          ),
          IconButton(
            tooltip: 'Reiniciar partida',
            onPressed: _startNewGame,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 880),
          child: _gameFinished
              ? _buildSummaryView()
              : _buildQuestionView(timerRatio, timerColor),
        ),
      ),
    );
  }

  /// Construye la vista activa de pregunta con temporizador y 4 opciones A-D.
  Widget _buildQuestionView(double timerRatio, Color timerColor) {
    final question = _questions[_currentIndex];
    final promptLabel = _askConcept ? '¿QUÉ DEFINICIÓN CORRESPONDE A...?' : '¿A QUÉ CONCEPTO PERTENECE...?';
    final promptText = _askConcept
        ? question.targetCard.concept
        : question.targetCard.definition;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // Marcador superior y temporizador.
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.topic.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: timerColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.timer_rounded, size: 15, color: timerColor),
                          const SizedBox(width: 4),
                          Text(
                            '${_secondsLeft}s',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: timerColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _QuizPill(
                      label: 'Pregunta',
                      value: '${_currentIndex + 1}/${_questions.length}',
                    ),
                    _QuizPill(
                      label: 'Aciertos',
                      value: '$_correctCount',
                      color: AppTheme.accentMint,
                    ),
                    _QuizPill(
                      label: 'Racha',
                      value: 'x$_streak',
                      color: const Color(0xFFF59E0B),
                    ),
                    _QuizPill(
                      label: 'Puntos',
                      value: '$_points',
                      color: AppTheme.primary,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: timerRatio,
                    minHeight: 7,
                    backgroundColor: AppTheme.background,
                    color: timerColor,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Tarjeta de enunciado.
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E1B4B), Color(0xFF4F46E5)],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primary.withValues(alpha: 0.24),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                promptLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                promptText,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: _askConcept ? 23 : 16.5,
                  fontWeight: FontWeight.w800,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_timedOut)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.redAccent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.timer_off_rounded, color: Colors.redAccent, size: 18),
                SizedBox(width: 8),
                Text(
                  '¡Se acabó el tiempo! Fíjate en la respuesta correcta en verde.',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ],
            ),
          ),

        // Opciones múltiples (A, B, C, D).
        ...List.generate(question.options.length, (i) {
          final option = question.options[i];
          final letter = String.fromCharCode(65 + i);
          final isCorrect = option.id == question.targetCard.id;
          final isChosen = option.id == _selectedOptionId;

          Color bg = AppTheme.surface;
          Color border = AppTheme.border;
          if (_answered) {
            if (isCorrect) {
              bg = AppTheme.accentMint.withValues(alpha: 0.14);
              border = AppTheme.accentMint;
            } else if (isChosen) {
              bg = Colors.redAccent.withValues(alpha: 0.14);
              border = Colors.redAccent;
            }
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _answered ? null : () => _selectOption(option),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: border,
                      width: (_answered && (isCorrect || isChosen)) ? 2 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: _answered && isCorrect
                              ? AppTheme.accentMint
                              : _answered && isChosen
                                  ? Colors.redAccent
                                  : AppTheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Text(
                            letter,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: (_answered && (isCorrect || isChosen))
                                  ? Colors.white
                                  : AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _askConcept ? option.definition : option.concept,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      if (_answered && isCorrect)
                        const Icon(
                          Icons.check_circle_rounded,
                          color: AppTheme.accentMint,
                        ),
                      if (_answered && isChosen && !isCorrect)
                        const Icon(
                          Icons.cancel_rounded,
                          color: Colors.redAccent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  /// Construye la pantalla final con puntuación, mejor racha y lista de fallos a repasar.
  Widget _buildSummaryView() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(26),
            child: Column(
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  size: 56,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(height: 12),
                const Text(
                  '¡Quiz Contrarreloj finalizado!',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(
                  'Aciertos: $_correctCount / ${_questions.length} · Fallos: $_mistakesCount · Mejor racha: x$_bestStreak',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '+$_points puntos guardados en tu perfil',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: _startNewGame,
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Jugar de nuevo'),
                    ),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Volver a Juegos'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (_missedCards.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text(
            'Conceptos para repasar',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ..._missedCards.map(
            (card) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        card.concept,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        card.definition,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.textMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Píldora compacta de estadísticas mostrada en la cabecera del Quiz.
class _QuizPill extends StatelessWidget {
  const _QuizPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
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
