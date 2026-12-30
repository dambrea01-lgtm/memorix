/// Pruebas unitarias y de integración de interfaz para **Memorix v0.2.0**.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:memorix/core/constants/app_icons.dart';
import 'package:memorix/core/security/local_crypto_service.dart';
import 'package:memorix/data/memorix_repository.dart';
import 'package:memorix/main.dart';
import 'package:memorix/models/flashcard.dart';
import 'package:memorix/models/school_lesson.dart';
import 'package:memorix/state/memorix_store.dart';

/// Suite de pruebas unitarias y de widgets de **Memorix**.
///
/// Verifica:
/// - Cifrado y descifrado automático local de contraseñas (`LocalCryptoService`).
/// - **30 sprites creativos** de asignaturas (`AppIcons.sprites`).
/// - **5 etiquetas creativas** de clasificación de tarjetas (`FlashcardTag`) y su persistencia.
/// - **50 animaciones** del Profesor Memo (5 junto a Memi) y nombre `"Profesor Memo"`.
/// - Sección unificada **Asignaturas** (Tarjetas + Clases del Profesor Memo + Juegos),
///   cabecera creativa del estudiante (`StudentTopStatusBar`) y barra inferior persistente.
/// - **Modo Fácil** y **Modo Avanzado** con la guía cotidiana de Memi.
/// - Cero desbordamientos (`RenderFlex overflow`) a `320×640`.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalCryptoService Automatic Local Encryption', () {
    test('encrypts and verifies password without storing plaintext', () {
      final payload = LocalCryptoService.encryptPassword('miPassSecreta123');

      expect(payload.cipherB64, isNot(contains('miPassSecreta123')));
      expect(LocalCryptoService.decryptPassword(payload), 'miPassSecreta123');
      expect(
        LocalCryptoService.verifyPassword(
          payload: payload,
          candidatePassword: 'miPassSecreta123',
        ),
        isTrue,
      );
      expect(
        LocalCryptoService.verifyPassword(
          payload: payload,
          candidatePassword: 'otraPassword',
        ),
        isFalse,
      );
    });
  });

  group('Sprites (30), FlashcardTags (5), ProfessorAnimation (50) & Parsers', () {
    test('exposes 30 distinct creative subject sprites', () {
      expect(AppIcons.sprites.length, 30);
      final keys = AppIcons.sprites.map((s) => s.key).toSet();
      expect(keys.length, 30);
      for (final sprite in AppIcons.sprites) {
        expect(sprite.label.isNotEmpty, isTrue);
        expect(AppIcons.spriteForKey(sprite.key).key, sprite.key);
      }
      expect(AppIcons.spriteForKey('code').key, 'laptop');
    });

    test('exposes 5 creative FlashcardTags and serializes them cleanly', () {
      expect(FlashcardTag.values.length, 5);
      for (final tag in FlashcardTag.values) {
        expect(FlashcardTagX.fromKey(tag.key), tag);
        expect(tag.label.isNotEmpty, isTrue);
      }
      const card = Flashcard(
        id: '10',
        concept: 'Gravedad',
        definition: 'Atracción entre masas.',
        tag: FlashcardTag.hard,
      );
      final decoded = Flashcard.fromJson(card.toJson());
      expect(decoded.tag, FlashcardTag.hard);
      expect(decoded.copyWith(clearTag: true).tag, isNull);
    });

    test('exposes 50 distinct Profesor Memo animations including 5 with Memi', () {
      expect(ProfessorAnimation.values.length, 50);
      for (final anim in ProfessorAnimation.values) {
        expect(ProfessorAnimation.fromKey(anim.key), anim);
        expect(anim.label.isNotEmpty, isTrue);
        expect(anim.shortHint.isNotEmpty, isTrue);
      }
      final memiAnims = ProfessorAnimation.values
          .where((a) => a.key.startsWith('withMemi'))
          .toList();
      expect(memiAnims.length, 5);
    });

    test('parses valid topic & school templates and rejects malformed inputs', () {
      final okTopic = MemorixRepository.parsePortableTopicJson(
        MemorixRepository.sampleJsonTemplate(),
        categoryId: 'astronomia',
      );
      expect(okTopic.isValid, isTrue);
      expect(okTopic.topic!.cards.length, 3);

      expect(
        MemorixRepository.parsePortableTopicJson('{bad', categoryId: 'x')
            .isValid,
        isFalse,
      );

      final okSchool = MemorixRepository.parsePortableSchoolLessonJson(
        MemorixRepository.sampleSchoolLessonJsonTemplate(),
        categoryId: 'astronomia',
      );
      expect(okSchool.isValid, isTrue);
      expect(okSchool.lesson!.professorName, 'Profesor Memo');
      expect(okSchool.lesson!.dialogues.length, 4);

      expect(
        MemorixRepository.parsePortableSchoolLessonJson(
          '{"metadata": {}, "dialogues": []}',
          categoryId: 'astronomia',
        ).isValid,
        isFalse,
      );
    });
  });

  group('Unified Asignaturas, Card Tags, Granular Progress & 320px UX', () {
    testWidgets(
      'registers user with Tutorial + 4 subjects (50 anims, Profesor Memo), tracks granular progress, card tags, CRUD & game lock',
      (WidgetTester tester) async {
        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Crear usuario'), findsOneWidget);
        expect(find.text('Eliminar usuario'), findsNothing);

        final reg = await tester.runAsync(
          () => store.registerAccount(username: 'Daniel', password: 'pass1234'),
        );
        expect(reg!.success, isTrue);
        expect(store.categories.length, 5);
        expect(store.totalTopicsCount, 13);
        expect(store.totalCardsCount, 246);
        expect(store.schoolLessons.length, 13);

        // Todas las clases usan "Profesor Memo" (nunca "Prof.").
        for (final lesson in store.schoolLessons) {
          expect(lesson.professorName, 'Profesor Memo');
          expect(lesson.title, isNot(contains('Prof.')));
        }

        // El Tutorial muestra a Memi en el primer diálogo.
        final tutLesson = store.lessonForTopic('tutorial_memorix_01');
        expect(tutLesson, isNotNull);
        expect(
          tutLesson!.dialogues.first.animation,
          ProfessorAnimation.withMemiWave,
        );

        // Las 50 animaciones están cubiertas.
        final usedAnims = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnims.length, 50);

        // Clasificar una tarjeta con una de las 5 etiquetas creativas y limpiar.
        final astroTopic = store.categoryById('astronomia')!.topics.first;
        final firstCard = astroTopic.cards.first;
        await tester.runAsync(
          () => store.setFlashcardTag(
            topicId: astroTopic.id,
            cardId: firstCard.id,
            tag: FlashcardTag.important,
          ),
        );
        expect(
          store.topicById(astroTopic.id)!.cards.first.tag,
          FlashcardTag.important,
        );

        // Progreso granular: tarjetas, clase y juegos independientes.
        final astroLesson = store.lessonForTopic(astroTopic.id)!;
        await tester.runAsync(
          () => store.recordFlashcardReviewed(
            topicId: astroTopic.id,
            markTopicCompleted: true,
          ),
        );
        await tester.runAsync(
          () => store.recordSchoolLessonCompleted(astroLesson.id),
        );
        await tester.runAsync(
          () => store.recordGameSession(
            topicId: astroTopic.id,
            earnedPoints: 80,
            correctMatches: 6,
            completed: true,
            gameType: 'match',
          ),
        );
        await tester.runAsync(
          () => store.recordGameSession(
            topicId: astroTopic.id,
            earnedPoints: 90,
            correctMatches: 8,
            completed: true,
            gameType: 'quiz',
          ),
        );

        expect(store.profile.isFlashcardsCompleted(astroTopic.id), isTrue);
        expect(store.profile.isLessonCompleted(astroLesson.id), isTrue);
        expect(store.profile.gamesCompletedCountForTopic(astroTopic.id), 2);

        // Borrar todas las asignaturas -> juegos bloqueados.
        for (final cat in List.of(store.categories)) {
          await tester.runAsync(() => store.deleteCategory(cat.id));
        }
        expect(store.hasPlayableTopics, isFalse);

        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Juegos').last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Juegos bloqueados: faltan tarjetas'), findsOneWidget);

        // Borrar cuenta con contraseña correcta.
        final accId = store.activeAccount!.id;
        final del = await tester.runAsync(
          () => store.deleteAccount(accountId: accId, password: 'pass1234'),
        );
        expect(del!.success, isTrue);
        expect(store.isAuthenticated, isFalse);

        store.dispose();
      },
    );

    testWidgets(
      'unifies Asignaturas (4 tabs), shows StudentTopStatusBar, 3 creative topic blocks, 5 flashcard tags, Memi advanced help & zero overflow at 320x640',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        await tester.runAsync(
          () => store.registerAccount(
            username: 'Tester320',
            password: 'pass1234',
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);

        // 4 pestañas unificadas: Asignaturas, Juegos, Crear, Perfil.
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Asignaturas'), findsOneWidget);
        expect(find.text('Tester320'), findsWidgets);

        // Entrar en la asignatura Tutorial -> NavigationBar sigue visible,
        // StudentTopStatusBar arriba y los 3 bloques creativos dentro del tema.
        await tester.scrollUntilVisible(
          find.text('Tutorial de Bienvenida'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Tutorial de Bienvenida').first);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Tarjetas de estudio'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Tarjetas de estudio'), findsOneWidget);
        expect(find.textContaining('Juegos del tema'), findsOneWidget);
        expect(find.text('Clase del Profesor Memo'), findsOneWidget);

        // Abrir las tarjetas del tema -> sin los 2 botones de juegos abajo,
        // y con los 5 botones creativos de clasificación funcionando.
        await tester.ensureVisible(find.text('Estudiar').first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Estudiar').first);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.text('Jugar: Conectar Conceptos'), findsNothing);
        expect(find.text('Jugar: Cartas Boca Abajo'), findsNothing);

        await tester.scrollUntilVisible(
          find.text('Importante'),
          240,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.ensureVisible(find.text('Importante').first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Importante').first);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(
          store.topicById('tutorial_memorix_01')!.cards.first.tag,
          FlashcardTag.important,
        );

        // Volver a la asignatura.
        await tester.tap(find.byType(BackButton).first);
        await tester.pump(const Duration(milliseconds: 400));

        // Verificar Juegos, Perfil y Crear (Modo Avanzado + explicación de Memi) a 320px.
        for (final tabLabel in ['Juegos', 'Perfil', 'Crear']) {
          await tester.tap(find.text(tabLabel).last);
          await tester.pump(const Duration(milliseconds: 300));
          final err = tester.takeException();
          expect(err, isNull, reason: 'Overflow en $tabLabel a 320px: $err');
        }

        // Probar Modo Avanzado y el botón de explicación cotidiana de Memi.
        await tester.tap(find.text('Modo Avanzado'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('¿Qué es esto? Pregúntale a Memi'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('¿Qué es esto? Pregúntale a Memi'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Memi te explica el Modo Avanzado'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('¡Entendido, Memi!'));
        await tester.pump(const Duration(milliseconds: 300));

        store.dispose();
      },
    );
  });
}
