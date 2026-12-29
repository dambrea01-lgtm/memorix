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
/// - Cifrado y descifrado local con clave maestra (`LocalCryptoService`).
/// - Registro de cuenta nueva desde 0 con temario y clase **Tutorial**.
/// - Edición/eliminación de tarjetas y bloqueo de juegos sin tarjetas.
/// - Validación de JSON de tarjetas/Escuela y las 20 animaciones del Prof. Memo.
/// - Cero desbordamientos (`RenderFlex overflow`) a `320×640` en Auth y todas las pestañas.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalCryptoService Master-Key Encryption', () {
    test('encrypts and decrypts password only with matching master key', () {
      final payload = LocalCryptoService.encryptWithMasterKey(
        plainSecret: 'miPassSecreta123',
        masterKey: 'llaveMaestraSuper',
      );

      expect(payload.cipherB64, isNot(contains('miPassSecreta123')));
      expect(
        LocalCryptoService.decryptWithMasterKey(
          payload: payload,
          masterKey: 'llaveMaestraSuper',
        ),
        'miPassSecreta123',
      );
      expect(
        LocalCryptoService.decryptWithMasterKey(
          payload: payload,
          masterKey: 'llaveEquivocada',
        ),
        isNull,
      );
      expect(
        LocalCryptoService.verifyCredentials(
          payload: payload,
          candidatePassword: 'miPassSecreta123',
          candidateMasterKey: 'llaveMaestraSuper',
        ),
        isTrue,
      );
      expect(
        LocalCryptoService.verifyCredentials(
          payload: payload,
          candidatePassword: 'otraPassword',
          candidateMasterKey: 'llaveMaestraSuper',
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

  group('MemorixStore Accounts, Tutorial Seed, Card CRUD & Game Lock', () {
    testWidgets(
      'starts on AuthScreen, registers from 0 with Tutorial, edits cards, locks games when empty, and deletes account securely',
      (WidgetTester tester) async {
        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        // Sin cuentas creadas -> muestra pantalla de inicio de sesión / registro.
        expect(store.isAuthenticated, isFalse);
        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Crea tu perfil local'), findsOneWidget);

        // Registrar cuenta nueva -> arranca desde 0 con 1 temática Tutorial (6 tarjetas) y 1 clase.
        final reg = await tester.runAsync(
          () => store.registerAccount(
            username: 'Daniel',
            password: 'pass1234',
            masterKey: 'maestra1234',
          ),
        );
        expect(reg!.success, isTrue);
        expect(store.isAuthenticated, isTrue);
        expect(store.categories.length, 1);
        expect(store.categories.first.title, 'Tutorial de Bienvenida');
        expect(store.totalTopicsCount, 1);
        expect(store.totalCardsCount, 6);
        expect(store.schoolLessons.length, 1);
        expect(store.hasPlayableTopics, isTrue);

        // Editar tarjetas del Tutorial (quitar una y añadir otra).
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

        // Eliminar el único temario -> los juegos deben quedar bloqueados.
        await tester.runAsync(() => store.deleteCustomTopic(tutorialTopic.id));
        expect(store.hasPlayableTopics, isFalse);

        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Juegos').last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Juegos bloqueados: faltan tarjetas'), findsOneWidget);

        // Importar paquete opcional de ejemplo -> añade 5 temáticas (19 temarios) + 19 clases (20 animaciones).
        await tester.runAsync(() => store.importSampleStarterPack());
        expect(store.hasPlayableTopics, isTrue);
        expect(store.totalTopicsCount, 19);
        final usedAnims = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnims.length, 20);

        // Borrado de cuenta falla con clave maestra incorrecta y funciona con la correcta.
        final accId = store.activeAccount!.id;
        final badDel = await tester.runAsync(
          () => store.deleteAccount(
            accountId: accId,
            password: 'pass1234',
            masterKey: 'incorrecta',
          ),
        );
        expect(badDel!.success, isFalse);

        final okDel = await tester.runAsync(
          () => store.deleteAccount(
            accountId: accId,
            password: 'pass1234',
            masterKey: 'maestra1234',
          ),
        );
        expect(okDel!.success, isTrue);
        expect(store.isAuthenticated, isFalse);
        expect(store.accounts, isEmpty);

        store.dispose();
      },
    );

    testWidgets(
      'renders AuthScreen and all 5 tabs cleanly at narrow 320px width with zero RenderFlex overflow',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        // 1) Comprobar AuthScreen a 320px.
        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        // 2) Registrar usuario y comprobar todas las pestañas con Memi a 320px.
        await tester.runAsync(
          () => store.registerAccount(
            username: 'Tester320',
            password: 'pass1234',
            masterKey: 'master1234',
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

        // Comprobar modo Escuela dentro de Crear a 320px.
        await tester.tap(find.text('Crear').last);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Escuela (Profesor)'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);

        store.dispose();
      },
    );
  });
}
