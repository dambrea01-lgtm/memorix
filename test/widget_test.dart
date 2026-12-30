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
/// - Catálogo completo de **30 sprites creativos** de asignaturas (`AppIcons.sprites`).
/// - Catálogo completo de **50 animaciones** del Prof. Memo (5 junto a Memi).
/// - Semilla inicial de usuario nuevo: **Tutorial** + **4 asignaturas**
///   (*Astronomía, Botánica, Informática y Cocina*), 3 temas × 20 tarjetas y
///   clases de 8 diálogos cubriendo las 50 animaciones (y Memi en el Tutorial).
/// - Progreso granular (clases leídas, tarjetas repasadas y juegos `0/4`..`4/4`).
/// - Navegación inferior (`NavigationBar`) siempre visible al entrar en una asignatura.
/// - Rediseño de Escuela (buscador creativo sin "Todas las temáticas", tarjetas por asignatura).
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

  group('Sprites (30), ProfessorAnimation (50) & JSON Parsers', () {
    test('exposes 30 distinct creative subject sprites', () {
      expect(AppIcons.sprites.length, 30);
      final keys = AppIcons.sprites.map((s) => s.key).toSet();
      expect(keys.length, 30);
      for (final sprite in AppIcons.sprites) {
        expect(sprite.label.isNotEmpty, isTrue);
        expect(AppIcons.spriteForKey(sprite.key).key, sprite.key);
      }
      // Compatibilidad con clave heredada 'code'.
      expect(AppIcons.spriteForKey('code').key, 'laptop');
    });

    test('exposes exactly 50 distinct professor animations including 5 with Memi', () {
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

  group('Starter Curriculum, Granular Progress, Persistent Nav & School UX', () {
    testWidgets(
      'registers new user with Tutorial + 4 subjects (50 anims, Memi in Tutorial), tracks granular progress, CRUD & game lock',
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

        // El Tutorial debe mostrar a Memi en el primer diálogo.
        final tutLesson = store.lessonForTopic('tutorial_memorix_01');
        expect(tutLesson, isNotNull);
        expect(
          tutLesson!.dialogues.first.animation,
          ProfessorAnimation.withMemiWave,
        );

        // Las 4 asignaturas tienen 3 temas × 20 tarjetas y clases de >= 8 diálogos.
        final starterSubjectIds = [
          'astronomia',
          'botanica',
          'informatica',
          'cocina',
        ];
        for (final id in starterSubjectIds) {
          final cat = store.categoryById(id);
          expect(cat, isNotNull, reason: 'Debe existir la asignatura $id');
          expect(cat!.topics.length, 3);
          for (final t in cat.topics) {
            expect(t.cards.length, 20);
            final lesson = store.lessonForTopic(t.id);
            expect(lesson, isNotNull);
            expect(lesson!.dialogues.length, greaterThanOrEqualTo(8));
          }
        }

        // Todas las 50 animaciones deben estar representadas en el paquete inicial.
        final usedAnims = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnims.length, 50);

        // Progreso granular: tarjetas, clase y juegos independientes.
        final astroTopic = store.categoryById('astronomia')!.topics.first;
        final astroLesson = store.lessonForTopic(astroTopic.id)!;
        expect(store.profile.isFlashcardsCompleted(astroTopic.id), isFalse);
        expect(store.profile.isLessonCompleted(astroLesson.id), isFalse);
        expect(store.profile.gamesCompletedCountForTopic(astroTopic.id), 0);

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

        // Editar una asignatura con uno de los 30 sprites.
        await tester.runAsync(
          () => store.updateCategory(
            id: 'cocina',
            title: 'Cocina Creativa',
            description: 'Actualizada',
            icon: 'chef_hat',
            colorHex: '#EA580C',
          ),
        );
        expect(store.categoryById('cocina')!.title, 'Cocina Creativa');

        // Editar / borrar tarjetas sueltas en un tema.
        await tester.runAsync(
          () => store.updateTopicCards(
            astroTopic.id,
            [
              ...astroTopic.cards.skip(1),
              const Flashcard(
                id: 'custom_1',
                concept: 'Quásar',
                definition: 'Núcleo galáctico activo extremadamente luminoso.',
              ),
            ],
          ),
        );
        expect(store.topicById(astroTopic.id)!.cards.length, 20);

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
      'keeps NavigationBar visible inside subjects, redesigns School with search bar, and renders at 320x640 with zero overflow',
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
        expect(find.byType(NavigationBar), findsOneWidget);

        // Entrar en la asignatura Tutorial desde Tarjetas -> NavigationBar sigue visible
        // y NO existe el antiguo banner superior "Escuela · Clase del Prof. Memo".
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
        expect(find.text('Escuela · Clase del Prof. Memo'), findsNothing);
        await tester.scrollUntilVisible(
          find.text('Clase disponible del Prof. Memo'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Clase disponible del Prof. Memo'), findsOneWidget);

        // Cambiar a la pestaña Escuela -> sin "Todas las temáticas", con buscador creativo.
        await tester.tap(find.text('Escuela').last);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.text('Todas las temáticas'), findsNothing);

        final schoolScrollable = find.descendant(
          of: find.byKey(const ValueKey('tab_school')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.byType(TextField),
          240,
          scrollable: schoolScrollable.first,
        );
        expect(
          find.text('Buscar tu asignatura (Astronomía, Cocina...)'),
          findsOneWidget,
        );

        // Buscar "Cocina" en el buscador de Escuela y entrar a la asignatura Cocina.
        await tester.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('tab_school')),
            matching: find.byType(TextField),
          ),
          'Cocina',
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Mostrando 1 de 5 asignaturas'), findsOneWidget);

        final cocinaCardTitle = find.descendant(
          of: find.byKey(const ValueKey('tab_school')),
          matching: find.descendant(
            of: find.byType(Card),
            matching: find.text('Cocina'),
          ),
        );
        await tester.scrollUntilVisible(
          cocinaCardTitle,
          240,
          scrollable: schoolScrollable.first,
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(cocinaCardTitle);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        // La barra de navegación inferior sigue visible dentro de la asignatura en Escuela.
        expect(find.byType(NavigationBar), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Temarios de la asignatura'),
          240,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Temarios de la asignatura'), findsOneWidget);

        // Verificar el resto de pestañas y los 3 dominios del Editor + Modo JSON a 320px.
        for (final tabLabel in ['Juegos', 'Perfil', 'Crear']) {
          await tester.tap(find.text(tabLabel).last);
          await tester.pump(const Duration(milliseconds: 300));
          final err = tester.takeException();
          expect(err, isNull, reason: 'Overflow en $tabLabel a 320px: $err');
        }

        await tester.tap(find.text('Asignaturas'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Crear asignatura nueva'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Tarjetas').first);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Modo JSON'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.textContaining('respeta el formato'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Escuela').first);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Modo JSON Escuela'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.textContaining('respetar el formato JSON de Escuela'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        store.dispose();
      },
    );
  });
}
