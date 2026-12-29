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
/// - Pantalla principal de perfiles: lista de usuarios, crear usuario (nick + clave),
///   entrar pinchando en un usuario y eliminar con contraseña + doble confirmación.
/// - Arranque desde 0 con temario y clase **Tutorial**, CRUD de tarjetas y bloqueo de juegos.
/// - Validación de JSON de tarjetas/Escuela y las 20 animaciones del Prof. Memo.
/// - Cero desbordamientos (`RenderFlex overflow`) a `320×640` en Auth y todas las pestañas.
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

  group('MemorixRepository Topic & School JSON parsers', () {
    test('parses valid sample template JSON correctly', () {
      final result = MemorixRepository.parsePortableTopicJson(
        MemorixRepository.sampleJsonTemplate(),
        categoryId: 'tutorial_bienvenida',
      );

      expect(result.isValid, isTrue);
      expect(result.topic, isNotNull);
      expect(result.topic!.cards.length, 3);
    });

    test('rejects invalid JSON syntax and empty cards', () {
      expect(
        MemorixRepository.parsePortableTopicJson(
          '{ invalid',
          categoryId: 'x',
        ).isValid,
        isFalse,
      );
      expect(
        MemorixRepository.parsePortableTopicJson(
          '{"metadata": {}, "cards": []}',
          categoryId: 'x',
        ).isValid,
        isFalse,
      );
    });

    test('exposes exactly 20 distinct professor animations', () {
      expect(ProfessorAnimation.values.length, 20);
      for (final anim in ProfessorAnimation.values) {
        expect(ProfessorAnimation.fromKey(anim.key), anim);
        expect(anim.label.isNotEmpty, isTrue);
      }
    });

    test('parses valid sample school lesson JSON and rejects empty dialogues', () {
      final ok = MemorixRepository.parsePortableSchoolLessonJson(
        MemorixRepository.sampleSchoolLessonJsonTemplate(),
        categoryId: 'tutorial_bienvenida',
      );
      expect(ok.isValid, isTrue);
      expect(ok.lesson!.dialogues.length, 4);

      final bad = MemorixRepository.parsePortableSchoolLessonJson(
        '{"metadata": {}, "dialogues": []}',
        categoryId: 'tutorial_bienvenida',
      );
      expect(bad.isValid, isFalse);
    });
  });

  group('MemorixStore Profiles List, Tutorial Seed, Card CRUD & Game Lock', () {
    testWidgets(
      'lists users, registers from 0 with Tutorial, edits cards, locks games when empty, and deletes account securely',
      (WidgetTester tester) async {
        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        // Sin usuarios -> muestra estado vacío y botón Crear usuario (sin Eliminar usuario).
        expect(store.isAuthenticated, isFalse);
        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Crear usuario'), findsOneWidget);
        expect(find.text('Eliminar usuario'), findsNothing);

        // Registrar 2 usuarios (solo nick + contraseña).
        final reg1 = await tester.runAsync(
          () => store.registerAccount(username: 'Daniel', password: 'pass1234'),
        );
        expect(reg1!.success, isTrue);
        expect(store.categories.length, 1);
        expect(store.categories.first.title, 'Tutorial de Bienvenida');
        expect(store.totalTopicsCount, 1);
        expect(store.totalCardsCount, 6);
        expect(store.schoolLessons.length, 1);

        // Cerrar sesión -> ahora AuthScreen muestra a Daniel y botón Eliminar usuario.
        await tester.runAsync(() => store.logout());
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Daniel'), findsOneWidget);
        expect(find.text('Eliminar usuario'), findsOneWidget);

        // Volver a entrar con contraseña correcta.
        final loginBad = await tester.runAsync(
          () => store.loginAccount(
            accountId: store.accounts.first.id,
            password: 'mal',
          ),
        );
        expect(loginBad!.success, isFalse);

        final loginOk = await tester.runAsync(
          () => store.loginAccount(
            accountId: store.accounts.first.id,
            password: 'pass1234',
          ),
        );
        expect(loginOk!.success, isTrue);

        // Editar tarjetas del Tutorial y luego borrar el único temario -> juegos bloqueados.
        final tutorialTopic = store.categories.first.topics.first;
        final editedCards = [
          ...tutorialTopic.cards.skip(1),
          const Flashcard(
            id: 'extra_1',
            concept: 'Nueva tarjeta',
            definition: 'Editada desde prueba unitaria.',
          ),
        ];
        await tester.runAsync(
          () => store.updateTopicCards(tutorialTopic.id, editedCards),
        );
        expect(store.topicById(tutorialTopic.id)!.cards.length, 6);

        await tester.runAsync(() => store.deleteCustomTopic(tutorialTopic.id));
        expect(store.hasPlayableTopics, isFalse);

        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Juegos').last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Juegos bloqueados: faltan tarjetas'), findsOneWidget);

        // Importar paquete opcional de ejemplo -> 19 temarios + 19 clases (20 animaciones).
        await tester.runAsync(() => store.importSampleStarterPack());
        expect(store.hasPlayableTopics, isTrue);
        expect(store.totalTopicsCount, 19);
        final usedAnims = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnims.length, 20);

        // Eliminar usuario con contraseña errónea falla, con correcta borra todo.
        final accId = store.activeAccount!.id;
        final badDel = await tester.runAsync(
          () => store.deleteAccount(accountId: accId, password: 'wrong'),
        );
        expect(badDel!.success, isFalse);

        final okDel = await tester.runAsync(
          () => store.deleteAccount(accountId: accId, password: 'pass1234'),
        );
        expect(okDel!.success, isTrue);
        expect(store.isAuthenticated, isFalse);
        expect(store.accounts, isEmpty);

        store.dispose();
      },
    );

    testWidgets(
      'renders AuthScreen (empty & with users) and all 5 tabs cleanly at 320px width with zero overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        // 1) AuthScreen vacío a 320px.
        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        // 2) Crear 2 usuarios y comprobar AuthScreen con lista de usuarios a 320px.
        await tester.runAsync(
          () => store.registerAccount(username: 'TesterUno', password: 'pass1234'),
        );
        await tester.runAsync(() => store.logout());
        await tester.runAsync(
          () => store.registerAccount(username: 'TesterDos', password: 'pass1234'),
        );
        await tester.runAsync(() => store.logout());
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('TesterUno'), findsOneWidget);
        expect(find.text('TesterDos'), findsOneWidget);

        // 3) Entrar y verificar las 5 pestañas a 320px.
        await tester.runAsync(
          () => store.loginAccount(
            accountId: store.accounts.first.id,
            password: 'pass1234',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        for (final tabLabel in ['Escuela', 'Juegos', 'Crear', 'Perfil', 'Tarjetas']) {
          await tester.tap(find.text(tabLabel).last);
          await tester.pump(const Duration(milliseconds: 300));
          final err = tester.takeException();
          expect(
            err,
            isNull,
            reason: 'Overflow en $tabLabel a 320px: $err',
          );
        }

        store.dispose();
      },
    );
  });
}
