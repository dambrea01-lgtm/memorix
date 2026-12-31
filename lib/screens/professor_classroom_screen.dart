/// Aula interactiva con escenario **Flutter Flame** y sistema de diálogos RPG.
library;

import 'dart:async';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/constants/app_icons.dart';
import '../core/theme/app_theme.dart';
import '../games/professor/professor_classroom_game.dart';
import '../models/school_lesson.dart';
import '../models/study_topic.dart';
import '../state/memorix_store.dart';
import 'flashcards_screen.dart';
import 'games/memory_flip_game_screen.dart';

/// Pantalla interactiva del **Aula del Profesor** (Flutter Flame + Diálogos RPG).
///
/// Divide la experiencia en dos zonas complementarias:
/// - **Superior**: escenario 60 FPS en [ProfessorClassroomGame] con las 50
///   animaciones expresivas del *Profesor Memo* (5 junto a Memi) y su pizarra.
/// - **Inferior**: cuadrante de diálogo moderno estilo RPG con efecto máquina
///   de escribir, placa de personaje, flecha pulsante para avanzar y soporte de teclado.
class ProfessorClassroomScreen extends StatefulWidget {
  /// Abre el aula interactiva para reproducir la lección [lesson].
  const ProfessorClassroomScreen({
    super.key,
    required this.store,
    required this.lesson,
  });

  /// Estado global donde se registra la recompensa (+15 pts) al acabar la clase.
  final MemorixStore store;

  /// Lección escolar con la secuencia de diálogos y animaciones del profesor.
  final SchoolLesson lesson;

  @override
  State<ProfessorClassroomScreen> createState() =>
      _ProfessorClassroomScreenState();
}

/// Estado de [ProfessorClassroomScreen] que coordina el temporizador de texto y Flame.
class _ProfessorClassroomScreenState extends State<ProfessorClassroomScreen>
    with SingleTickerProviderStateMixin {
  late final ProfessorClassroomGame _game;
  late final AnimationController _arrowPulseCtrl;
  final FocusNode _focusNode = FocusNode();

  int _dialogueIndex = 0;
  String _visibleText = '';
  bool _isTyping = false;
  bool _lessonFinished = false;
  bool _rewardClaimed = false;
  Timer? _typingTimer;

  ProfessorDialogue get _currentDialogue =>
      widget.lesson.dialogues[_dialogueIndex];

  @override
  void initState() {
    super.initState();
    final cat = widget.store.categoryById(widget.lesson.categoryId);
    final accent = AppIcons.colorFromHex(cat?.colorHex ?? '#6C63FF');

    final first = widget.lesson.dialogues.first;
    _game = ProfessorClassroomGame(
      initialMood: first.animation,
      initialBoardTitle:
          first.boardTitle.isNotEmpty ? first.boardTitle : widget.lesson.title,
      accentColor: accent,
    );

    _arrowPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..repeat(reverse: true);

    _startCurrentDialogue();
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _arrowPulseCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  /// Inicia el diálogo actual actualizando la animación en Flame y el efecto escritura.
  void _startCurrentDialogue() {
    _typingTimer?.cancel();
    final dlg = _currentDialogue;
    final fullText = dlg.text;

    _game.updateState(
      mood: dlg.animation,
      boardTitle:
          dlg.boardTitle.isNotEmpty ? dlg.boardTitle : widget.lesson.title,
      isTalking: true,
    );

    setState(() {
      _visibleText = '';
      _isTyping = true;
      _lessonFinished = false;
    });

    var charPos = 0;
    _typingTimer = Timer.periodic(const Duration(milliseconds: 22), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (charPos >= fullText.length) {
        timer.cancel();
        _game.setTalking(false);
        setState(() {
          _visibleText = fullText;
          _isTyping = false;
        });
        return;
      }
      charPos += 2;
      if (charPos > fullText.length) charPos = fullText.length;
      setState(() {
        _visibleText = fullText.substring(0, charPos);
      });
    });
  }

  /// Completa de golpe el texto del diálogo actual y detiene el movimiento de boca.
  void _completeTypingImmediately() {
    _typingTimer?.cancel();
    _game.setTalking(false);
    setState(() {
      _visibleText = _currentDialogue.text;
      _isTyping = false;
    });
  }

  /// Si el texto aún se escribe lo completa; si terminó, avanza al siguiente diálogo.
  void _advanceDialogue() {
    if (_isTyping) {
      _completeTypingImmediately();
      return;
    }

    if (_dialogueIndex < widget.lesson.dialogues.length - 1) {
      setState(() {
        _dialogueIndex++;
      });
      _startCurrentDialogue();
    } else {
      _finishLesson();
    }
  }

  /// Retrocede al diálogo inmediatamente anterior.
  void _previousDialogue() {
    if (_dialogueIndex <= 0) return;
    setState(() {
      _dialogueIndex--;
      _lessonFinished = false;
    });
    _startCurrentDialogue();
  }

  /// Reinicia la explicación desde el primer diálogo de la clase.
  void _restartLesson() {
    setState(() {
      _dialogueIndex = 0;
      _lessonFinished = false;
    });
    _startCurrentDialogue();
  }

  /// Finaliza la clase, celebra en Flame y otorga la recompensa de puntos una sola vez.
  void _finishLesson() {
    _typingTimer?.cancel();
    _game.updateState(
      mood: ProfessorAnimation.celebrating,
      boardTitle: '¡CLASE COMPLETADA!',
      isTalking: false,
    );
    setState(() {
      _lessonFinished = true;
      _isTyping = false;
    });
    if (!_rewardClaimed) {
      _rewardClaimed = true;
      widget.store.recordSchoolLessonCompleted(widget.lesson.id);
    }
  }

  /// Resuelve el temario de tarjetas vinculado para ofrecer accesos directos al acabar.
  StudyTopic? _resolveLinkedTopic() {
    final cat = widget.store.categoryById(widget.lesson.categoryId);
    if (cat == null || cat.topics.isEmpty) return null;
    if (widget.lesson.topicId != null) {
      for (final t in cat.topics) {
        if (t.id == widget.lesson.topicId) return t;
      }
    }
    return cat.topics.first;
  }

  @override
  Widget build(BuildContext context) {
    final dlg = _currentDialogue;
    final total = widget.lesson.dialogues.length;
    final speaker = dlg.speaker.isNotEmpty
        ? dlg.speaker
        : widget.lesson.professorName;
    final mood = _lessonFinished ? ProfessorAnimation.celebrating : dlg.animation;
    final isLast = _dialogueIndex == total - 1;
    final linkedCat = widget.store.categoryById(widget.lesson.categoryId);
    final linkedTopic = _resolveLinkedTopic();

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is! KeyDownEvent) return;
        if (event.logicalKey == LogicalKeyboardKey.space ||
            event.logicalKey == LogicalKeyboardKey.enter ||
            event.logicalKey == LogicalKeyboardKey.arrowRight) {
          if (!_lessonFinished) _advanceDialogue();
        } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _previousDialogue();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1120),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B1120),
          foregroundColor: Colors.white,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.lesson.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'Escuela · Diálogo ${_dialogueIndex + 1} de $total',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Reiniciar clase',
              onPressed: _restartLesson,
              icon: const Icon(Icons.replay_rounded),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  children: [
                    // Segmented lesson progress bar
                    Row(
                      children: List.generate(total, (i) {
                        final active = i <= _dialogueIndex;
                        return Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            height: 5,
                            margin: EdgeInsets.only(right: i == total - 1 ? 0 : 6),
                            decoration: BoxDecoration(
                              color: active
                                  ? mood.color
                                  : Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),

                    // UPPER STAGE: Flutter Flame Professor Classroom
                    Expanded(
                      flex: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: mood.color.withValues(alpha: 0.45),
                              width: 1.5,
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: GameWidget(
                                  game: _game,
                                  loadingBuilder: (_) => const ColoredBox(
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              // Mood pill overlay top-left
                              Positioned(
                                top: 12,
                                left: 12,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0F172A)
                                        .withValues(alpha: 0.78),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: mood.color.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(mood.icon, size: 15, color: mood.color),
                                      const SizedBox(width: 6),
                                      Text(
                                        mood.label,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              // Subtle interactive hint top-right
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.42),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Toca el escenario ✨',
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.8),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // LOWER STAGE: Modern RPG-inspired Dialogue Box
                    Expanded(
                      flex: 4,
                      child: _lessonFinished
                          ? _buildCompletionBox(linkedCat != null ? linkedTopic : null)
                          : _buildDialogueBox(
                              speaker: speaker,
                              mood: mood,
                              isLast: isLast,
                              total: total,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Construye el cuadrante inferior moderno de diálogo con efecto máquina de escribir.
  Widget _buildDialogueBox({
    required String speaker,
    required ProfessorAnimation mood,
    required bool isLast,
    required int total,
  }) {
    return GestureDetector(
      onTap: _advanceDialogue,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF162036), Color(0xFF0F172A)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: mood.color.withValues(alpha: 0.65),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: mood.color.withValues(alpha: 0.2),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Speaker header row (blindada con Expanded contra pantallas estrechas).
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: mood.color,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.school_rounded,
                          color: Colors.white,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            speaker,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isTyping ? 'Hablando...' : 'Toca o pulsa ▶',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _isTyping
                          ? mood.color.withValues(alpha: 0.9)
                          : Colors.white.withValues(alpha: 0.55),
                      fontSize: 11.5,
                      fontWeight:
                          _isTyping ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${_dialogueIndex + 1}/$total',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Dialogue text area
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  _visibleText,
                  style: const TextStyle(
                    color: Color(0xFFF1F5F9),
                    fontSize: 16.5,
                    fontWeight: FontWeight.w500,
                    height: 1.52,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Bottom RPG control bar with animated bouncing arrow
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _dialogueIndex > 0 ? _previousDialogue : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white.withValues(alpha: 0.25),
                    side: BorderSide(
                      color: Colors.white.withValues(
                        alpha: _dialogueIndex > 0 ? 0.25 : 0.1,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: const Text('Anterior'),
                ),
                const Spacer(),
                AnimatedBuilder(
                  animation: _arrowPulseCtrl,
                  builder: (context, child) {
                    final dx = _isTyping ? 0.0 : _arrowPulseCtrl.value * 5.0;
                    return Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    );
                  },
                  child: FilledButton.icon(
                    onPressed: _advanceDialogue,
                    style: FilledButton.styleFrom(
                      backgroundColor: mood.color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Text(
                      _isTyping
                          ? 'Mostrar todo'
                          : isLast
                              ? 'Finalizar clase'
                              : 'Siguiente',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    label: Icon(
                      _isTyping
                          ? Icons.fast_forward_rounded
                          : isLast
                              ? Icons.check_circle_rounded
                              : Icons.play_arrow_rounded,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Construye el panel de cierre al completar la clase con opción de continuar
  /// a la siguiente clase del Profesor Memo (si existe), repasar flashcards o jugar.
  Widget _buildCompletionBox(StudyTopic? linkedTopic) {
    final linkedCat = widget.store.categoryById(widget.lesson.categoryId);
    final nextLesson = widget.store.nextLessonAfter(widget.lesson);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppTheme.accentMint.withValues(alpha: 0.7),
          width: 2,
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Icon(
                    Icons.emoji_events_rounded,
                    color: Color(0xFFFBBF24),
                    size: 26,
                  ),
                  Text(
                    '¡Clase completada! (+15 pts)',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                nextLesson != null
                    ? 'Siguiente clase disponible: "${nextLesson.title}". ¿Cómo quieres continuar?'
                    : 'Has terminado la explicación de ${widget.lesson.professorName}. ¿Cómo quieres continuar?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  if (nextLesson != null)
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => ProfessorClassroomScreen(
                              store: widget.store,
                              lesson: nextLesson,
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: const Color(0xFF451A03),
                      ),
                      icon: const Icon(Icons.skip_next_rounded, size: 20),
                      label: const Text(
                        'Continuar otra clase',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  if (linkedTopic != null && linkedCat != null)
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => FlashcardsScreen(
                              store: widget.store,
                              category: linkedCat,
                              initialTopic: linkedTopic,
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.accentMint,
                      ),
                      icon: const Icon(Icons.style_rounded, size: 18),
                      label: const Text('Repasar Flashcards'),
                    ),
                  if (linkedTopic != null)
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => MemoryFlipGameScreen(
                              store: widget.store,
                              topic: linkedTopic,
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                      ),
                      icon: const Icon(Icons.grid_view_rounded, size: 18),
                      label: const Text('Jugar Cartas Boca Abajo'),
                    ),
                  OutlinedButton.icon(
                    onPressed: _restartLesson,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    icon: const Icon(Icons.replay_rounded, size: 18),
                    label: const Text('Repetir clase'),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text('Volver a temarios'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
