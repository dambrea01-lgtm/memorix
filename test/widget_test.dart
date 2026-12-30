/// Pruebas unitarias y de integración de interfaz para **Memorix v0.2.0**.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
/// - Catálogo completo de **40 animaciones** del Prof. Memo.
/// - Semilla inicial de usuario nuevo: **Tutorial** + **4 asignaturas**
///   (*Astronomía, Botánica, Informática y Cocina*), 3 temas × 20 tarjetas y
///   clases de 8 diálogos usando las 40 animaciones.
/// - CRUD completo de asignaturas, temas, tarjetas sueltas, bloqueo de juegos
///   sin tarjetas y borrado seguro de cuenta.
/// - Nuevo Editor de 3 áreas (Asignaturas, Tarjetas, Escuela) con Memi en Modo JSON.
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

  group('ProfessorAnimation (40) & JSON Parsers', () {
    test('exposes exactly 40 distinct professor animations', () {
      expect(ProfessorAnimation.values.length, 40);
      for (final anim in ProfessorAnimation.values) {
        expect(ProfessorAnimation.fromKey(anim.key), anim);
        expect(anim.label.isNotEmpty, isTrue);
        expect(anim.shortHint.isNotEmpty, isTrue);
      }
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

  group('New User Starter Curriculum (Tutorial + 4 Subjects), CRUD & Editor', () {
    testWidgets(
      'registers new user with Tutorial + 4 subjects (3 topics x 20 cards, 8-dialogue classes, 40 anims), supports full CRUD and game lock',
      (WidgetTester tester) async {
        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Crear usuario'), findsOneWidget);
        expect(find.text('Eliminar usuario'), findsNothing);

        // Crear nuevo usuario -> siembra Tutorial + Astronomía, Botánica, Informática y Cocina.
        final reg = await tester.runAsync(
          () => store.registerAccount(username: 'Daniel', password: 'pass1234'),
        );
        expect(reg!.success, isTrue);
        expect(store.categories.length, 5);
        expect(store.totalTopicsCount, 13);
        expect(store.totalCardsCount, 246);
        expect(store.schoolLessons.length, 13);

        // Verificar que las 4 asignaturas tienen 3 temas x 20 tarjetas y clases de >= 8 diálogos.
        final starterSubjectIds = ['astronomia', 'botanica', 'informatica', 'cocina'];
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

        // Verificar que las 40 animaciones del Prof. Memo están representadas.
        final usedAnims = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnims.length, 40);

        // Editar una asignatura.
        await tester.runAsync(
          () => store.updateCategory(
            id: 'cocina',
            title: 'Cocina Creativa',
            description: 'Actualizada',
            icon: 'book',
            colorHex: '#EA580C',
          ),
        );
        expect(store.categoryById('cocina')!.title, 'Cocina Creativa');

        // Editar / borrar tarjetas sueltas en un tema.
        final astroTopic = store.categoryById('astronomia')!.topics.first;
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

        // Borrar todas las asignaturas -> juegos deben quedar bloqueados.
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
      'renders AuthScreen, all 5 tabs, and all 3 Editor domains (+ JSON tabs with Memi) at 320px with zero overflow',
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
          () => store.registerAccount(username: 'Tester320', password: 'pass1234'),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        for (final tabLabel in ['Escuela', 'Juegos', 'Crear', 'Perfil', 'Tarjetas']) {
          await tester.tap(find.text(tabLabel).last);
          await tester.pump(const Duration(milliseconds: 300));
          final err = tester.takeException();
          expect(err, isNull, reason: 'Overflow en $tabLabel a 320px: $err');
        }

        // Probar los 3 dominios del Editor + pestañas Modo JSON con Memi a 320px.
        await tester.tap(find.text('Crear').last);
        await tester.pump(const Duration(milliseconds: 300));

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
        expect(find.textContaining('respetar el formato JSON de Escuela'), findsOneWidget);
        expect(tester.takeException(), isNull);

        store.dispose();
      },
    );
  });
}
