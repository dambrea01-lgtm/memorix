/// Pruebas unitarias y de integración de interfaz para **Memorix v0.2.0**.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:memorix/core/constants/app_icons.dart';
import 'package:memorix/core/security/local_crypto_service.dart';
import 'package:memorix/data/memorix_repository.dart';
import 'package:memorix/main.dart';
import 'package:memorix/models/flashcard.dart';
import 'package:memorix/models/school_lesson.dart';
import 'package:memorix/models/study_topic.dart';
import 'package:memorix/state/memorix_store.dart';

/// Suite de pruebas unitarias y de widgets de **Memorix**.
///
/// Verifica:
/// - Política de **contraseña segura** (`LocalCryptoService.evaluatePassword`)
///   y cifrado/descifrado real de bóvedas JSON por usuario con su contraseña.
/// - Aislamiento **multiusuario** real (varias cuentas con archivos JSON
///   cifrados independientes e ilegibles en texto plano).
/// - Estado **contraído por defecto** en Asignaturas y Temarios (botón inicial
///   `"Desplegar todo"` y alternancia a `"Contraer todo"`).
/// - **30 sprites creativos** de asignaturas (`AppIcons.sprites`), **4 etiquetas**
///   en una fila (`Difícil`, `Repasar`, `Dominada`, `Baúl`) y **50 animaciones**
///   del Profesor Memo (5 junto a Memi).
/// - Iconos oficiales de **Memi** generados en Android, Windows, Web, macOS e iOS.
/// - Menú inferior **siempre visible** y cero desbordamientos a `320×640`
///   (incluida la nueva pantalla animada de inicio y el diálogo de alta).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalCryptoService Strong Passwords & Per-User Encrypted JSON Vaults', () {
    test('enforces strong password rules (8+ chars, upper, lower, digit)', () {
      expect(LocalCryptoService.evaluatePassword('1234').isValid, isFalse);
      expect(LocalCryptoService.evaluatePassword('memorix2026').isValid, isFalse);
      expect(LocalCryptoService.evaluatePassword('MEMORIX2026').isValid, isFalse);
      expect(LocalCryptoService.evaluatePassword('MemorixSolo').isValid, isFalse);

      final strong = LocalCryptoService.evaluatePassword('Memorix2026');
      expect(strong.isValid, isTrue);
      expect(strong.hasMinLength, isTrue);
      expect(strong.hasUppercase, isTrue);
      expect(strong.hasLowercase, isTrue);
      expect(strong.hasDigit, isTrue);
      expect(strong.score, greaterThanOrEqualTo(3));

      final veryStrong = LocalCryptoService.evaluatePassword('Memorix#2026!');
      expect(veryStrong.isValid, isTrue);
      expect(veryStrong.score, 4);
      expect(veryStrong.label, 'Muy fuerte');
    });

    test('encrypts and verifies passwords and full user JSON vaults with password', () {
      final passPayload = LocalCryptoService.encryptPassword('Memorix2026');
      expect(passPayload.cipherB64, isNot(contains('Memorix2026')));
      expect(LocalCryptoService.decryptPassword(passPayload), 'Memorix2026');
      expect(
        LocalCryptoService.verifyPassword(
          payload: passPayload,
          candidatePassword: 'Memorix2026',
        ),
        isTrue,
      );
      expect(
        LocalCryptoService.verifyPassword(
          payload: passPayload,
          candidatePassword: 'OtraClave99',
        ),
        isFalse,
      );

      // Cifrado de un JSON completo de datos del usuario con su propia clave.
      const secretWorkspaceJson =
          '{"secretTopic":"AgujerosNegrosPrivados","cards":42}';
      final vaultPayload = LocalCryptoService.encryptDataWithPassword(
        plainJson: secretWorkspaceJson,
        userPassword: 'Memorix2026',
      );
      expect(vaultPayload.cipherB64, isNot(contains('AgujerosNegrosPrivados')));
      expect(
        LocalCryptoService.decryptDataWithPassword(
          payload: vaultPayload,
          userPassword: 'Memorix2026',
        ),
        secretWorkspaceJson,
      );
      // Otra contraseña jamás puede descifrar el JSON.
      expect(
        LocalCryptoService.decryptDataWithPassword(
          payload: vaultPayload,
          userPassword: 'ClaveIncorrecta99',
        ),
        isNull,
      );
    });

    test('replaces Flutter launcher icons with Memi icon across all platforms', () {
      const iconPaths = [
        'assets/images/memi_app_icon.png',
        'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-hdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png',
        'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png',
        'windows/runner/resources/app_icon.ico',
        'web/favicon.png',
        'web/icons/Icon-192.png',
        'web/icons/Icon-512.png',
        'web/icons/Icon-maskable-192.png',
        'web/icons/Icon-maskable-512.png',
        'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_512.png',
        'ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png',
      ];
      for (final relPath in iconPaths) {
        final file = File(relPath);
        expect(file.existsSync(), isTrue, reason: 'Falta icono: $relPath');
        expect(
          file.lengthSync(),
          greaterThan(400),
          reason: 'Icono vacío o corrupto: $relPath',
        );
      }
    });
  });

  group('Sprites (30), FlashcardTags (4 + Baúl), ProfessorAnimation (50)', () {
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

    test('exposes 4 creative FlashcardTags (Difícil, Repasar, Dominada, Baúl)', () {
      expect(FlashcardTag.values.length, 4);
      expect(
        FlashcardTag.values.map((t) => t.label).toList(),
        ['Difícil', 'Repasar', 'Dominada', 'Baúl'],
      );
      const card = Flashcard(
        id: '10',
        concept: 'Gravedad',
        definition: 'Atracción entre masas.',
        tag: FlashcardTag.vault,
      );
      expect(card.isInVault, isTrue);
      final decoded = Flashcard.fromJson(card.toJson());
      expect(decoded.tag, FlashcardTag.vault);
      expect(decoded.isInVault, isTrue);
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

  group('Multi-User Encrypted Vaults, Default Collapsed & 320px UX', () {
    testWidgets(
      'isolates multiple users in separate encrypted JSON vaults, rejects weak passwords & supports full CRUD',
      (WidgetTester tester) async {
        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Crear usuario'), findsOneWidget);
        expect(find.text('Eliminar usuario'), findsNothing);

        // Una contraseña débil es rechazada.
        final weakReg = await tester.runAsync(
          () => store.registerAccount(username: 'Daniel', password: '1234'),
        );
        expect(weakReg!.success, isFalse);

        // Usuario 1: Daniel con contraseña segura.
        final reg1 = await tester.runAsync(
          () => store.registerAccount(
            username: 'Daniel',
            password: 'Memorix2026',
          ),
        );
        expect(reg1!.success, isTrue);
        final danielId = store.activeAccount!.id;
        expect(store.categories.length, 5);
        expect(store.totalTopicsCount, 17);
        expect(store.totalCardsCount, 270);
        expect(store.schoolLessons.length, 17);

        // Guardamos un tema secreto exclusivo de Daniel y comprobamos que su
        // archivo JSON guardado está cifrado (NO contiene el texto en claro).
        await tester.runAsync(
          () => store.saveCustomTopic(
            const StudyTopic(
              id: 'secret_daniel_topic',
              categoryId: 'astronomia',
              title: 'SecretoCuanticoDeDaniel',
              metadata: TopicMetadata(
                course: 'Astronomía',
                section: 'secreto',
                title: 'SecretoCuanticoDeDaniel',
                description: 'Solo visible con la contraseña de Daniel.',
              ),
              cards: [
                Flashcard(
                  id: 'c1',
                  concept: 'Quark',
                  definition: 'Partícula elemental.',
                ),
              ],
              isCustom: true,
            ),
          ),
        );
        final rawDanielVault = await tester.runAsync(
          () => store.getRawEncryptedVaultForTesting(danielId),
        );
        expect(rawDanielVault, isNotNull);
        expect(rawDanielVault!, contains('"payload"'));
        expect(rawDanielVault, contains('"cipher"'));
        expect(rawDanielVault, isNot(contains('SecretoCuanticoDeDaniel')));

        // Cerramos sesión y creamos Usuario 2 (Ana) -> multiusuario aislado.
        await tester.runAsync(() => store.logout());
        expect(store.isAuthenticated, isFalse);

        final reg2 = await tester.runAsync(
          () => store.registerAccount(
            username: 'Ana',
            password: 'Estudio2026',
          ),
        );
        expect(reg2!.success, isTrue);
        expect(store.accounts.length, 2);
        // Ana NO ve el tema privado de Daniel.
        expect(store.topicById('secret_daniel_topic'), isNull);

        // Cerramos sesión y volvemos a entrar como Daniel con su contraseña ->
        // descifra correctamente su bóveda y recupera su tema privado.
        await tester.runAsync(() => store.logout());
        final badLogin = await tester.runAsync(
          () => store.loginAccount(
            accountId: danielId,
            password: 'ClaveEquivocada99',
          ),
        );
        expect(badLogin!.success, isFalse);

        final goodLogin = await tester.runAsync(
          () => store.loginAccount(
            accountId: danielId,
            password: 'Memorix2026',
          ),
        );
        expect(goodLogin!.success, isTrue);
        expect(store.topicById('secret_daniel_topic'), isNotNull);

        // El Tutorial tiene exactamente 5 temas con tarjetas y 5 clases de 8 diálogos.
        final tutorialCat = store.categoryById('tutorial_bienvenida');
        expect(tutorialCat, isNotNull);
        expect(tutorialCat!.topics.length, 5);
        for (final t in tutorialCat.topics) {
          expect(t.cards.length, greaterThanOrEqualTo(6));
          final lesson = store.lessonForTopic(t.id);
          expect(lesson, isNotNull);
          expect(lesson!.dialogues.length, 8);
        }

        for (final lesson in store.schoolLessons) {
          expect(lesson.professorName, 'Profesor Memo');
          expect(lesson.title, isNot(contains('Prof.')));
        }

        final tutLesson = store.lessonForTopic('tutorial_memorix_01');
        expect(tutLesson, isNotNull);
        expect(
          tutLesson!.dialogues.first.animation,
          ProfessorAnimation.withMemiWave,
        );

        // Verificar resolución secuencial de "Continuar otra clase".
        final nextAfterTut1 = store.nextLessonAfter(tutLesson);
        expect(nextAfterTut1, isNotNull);
        expect(nextAfterTut1!.topicId, 'tutorial_memorix_02');
        final lastTutLesson = store.lessonForTopic('tutorial_memorix_05')!;
        expect(store.nextLessonAfter(lastTutLesson), isNull);

        final usedAnims = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnims.length, 50);

        // Enviar tarjeta al Baúl de revisión y comprobar persistencia.
        final astroTopic = store.categoryById('astronomia')!.topics.first;
        final firstCard = astroTopic.cards.first;
        await tester.runAsync(
          () => store.setFlashcardTag(
            topicId: astroTopic.id,
            cardId: firstCard.id,
            tag: FlashcardTag.vault,
          ),
        );
        expect(store.topicById(astroTopic.id)!.cards.first.isInVault, isTrue);

        // Progreso granular.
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

        // Verificar que displayTitle quita prefijos numéricos heredados.
        const legacyNumbered = StudyTopic(
          id: 'legacy_1',
          categoryId: 'tutorial_bienvenida',
          title: '02. Tema Independiente',
          metadata: TopicMetadata(
            course: 'Test',
            section: 'test',
            title: '02. Tema Independiente',
            description: '',
          ),
          cards: [],
        );
        expect(legacyNumbered.displayTitle, 'Tema Independiente');

        // Borrar temario 1 del Tutorial -> el antiguo temario 2 pasa a posición 1.
        await tester.runAsync(
          () => store.deleteCustomTopic('tutorial_memorix_01'),
        );
        expect(
          store.categoryById('tutorial_bienvenida')!.topics.first.id,
          'tutorial_memorix_02',
        );
        expect(
          store.categoryById('tutorial_bienvenida')!.topics.first.displayTitle,
          'Tarjetas 3D, Clasificación y Baúl',
        );

        // Borrar todas las asignaturas -> juegos bloqueados.
        for (final cat in List.of(store.categories)) {
          await tester.runAsync(() => store.deleteCategory(cat.id));
        }
        expect(store.hasPlayableTopics, isFalse);

        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text('Juegos').last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Juegos bloqueados: faltan tarjetas'), findsOneWidget);

        // Borrar cuenta de Daniel con contraseña correcta.
        final del = await tester.runAsync(
          () => store.deleteAccount(
            accountId: danielId,
            password: 'Memorix2026',
          ),
        );
        expect(del!.success, isTrue);
        expect(store.isAuthenticated, isFalse);
        expect(store.accounts.length, 1);

        store.dispose();
      },
    );

    testWidgets(
      'starts everything collapsed by default, renders animated AuthScreen with multi-users, keeps bottom menu always visible & zero overflow at 320x640',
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

        // Abrir el diálogo de Crear usuario en 320x640 y comprobar medidor de contraseña segura sin overflow.
        await tester.scrollUntilVisible(
          find.text('Crear usuario'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Crear usuario'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('Mayúscula'), findsOneWidget);
        expect(find.text('Minúscula'), findsOneWidget);
        expect(find.text('Número'), findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await tester.pump(const Duration(milliseconds: 300));

        // Registrar dos usuarios para validar la pantalla multiusuario a 320px.
        await tester.runAsync(
          () => store.registerAccount(
            username: 'Tester320',
            password: 'Memorix2026',
          ),
        );
        await tester.runAsync(() => store.logout());
        await tester.runAsync(
          () => store.registerAccount(
            username: 'SegundoPerfil',
            password: 'Estudio2026',
          ),
        );
        await tester.runAsync(() => store.logout());
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('Usuarios disponibles (2)'), findsOneWidget);
        expect(find.text('Tester320'), findsOneWidget);
        expect(find.text('SegundoPerfil'), findsOneWidget);

        // Iniciar sesión con Tester320.
        await tester.runAsync(
          () => store.loginAccount(
            accountId: store.accounts.first.id,
            password: 'Memorix2026',
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);

        // POR DEFECTO todo arranca CONTRAÍDO en Asignaturas -> aparece "Desplegar todo".
        await tester.scrollUntilVisible(
          find.text('Desplegar todo'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Desplegar todo'), findsOneWidget);
        await tester.ensureVisible(find.text('Desplegar todo'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Desplegar todo'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('Contraer todo'), findsOneWidget);

        // Volver a contraer todo para confirmar la alternancia.
        await tester.tap(find.text('Contraer todo'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Desplegar todo'), findsOneWidget);

        // Entrar en la asignatura Tutorial -> menú inferior visible.
        await tester.scrollUntilVisible(
          find.text('Tutorial de Bienvenida').first,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Tutorial de Bienvenida').first);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);

        // POR DEFECTO los temarios dentro de la asignatura también arrancan CONTRAÍDOS!
        expect(find.text('TEMA'), findsWidgets);
        expect(find.text('01'), findsWidgets);
        await tester.scrollUntilVisible(
          find.text('Desplegar todo').last,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Desplegar todo').last, findsOneWidget);
        expect(find.byTooltip('Tarjetas activas'), findsWidgets);
        expect(find.byTooltip('Juegos disponibles'), findsWidgets);
        expect(find.byTooltip('Clase del Profesor Memo activa'), findsWidgets);

        // Desplegamos todos los temarios para probar los bloques internos.
        await tester.ensureVisible(find.text('Desplegar todo').last);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Desplegar todo').last);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(find.text('Contraer todo').last, findsOneWidget);

        // Verificar los iconos creativos de gestión (tarjetas y diálogos) y alineación derecha.
        await tester.scrollUntilVisible(
          find.text('Estudiar').first,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byTooltip('Gestionar / editar tarjetas'), findsWidgets);
        expect(find.byTooltip('Gestionar / editar diálogos'), findsWidgets);
        final rightEstudiar =
            tester.getBottomRight(find.text('Estudiar').first).dx;
        final rightJugar = tester.getBottomRight(find.text('Jugar').first).dx;
        expect((rightEstudiar - rightJugar).abs(), lessThan(20.0));

        // Abrir las tarjetas -> el menú inferior SIGUE visible, sin texto repetitivo de voltear,
        // con icono discreto de dedo y botón directo para volver a los temarios.
        await tester.ensureVisible(find.text('Estudiar').first);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('Estudiar').first);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(
          find.text('Toca para girar y ver la definición (Espacio)'),
          findsNothing,
        );
        expect(find.byIcon(Icons.touch_app_rounded), findsOneWidget);

        // Verificar que los 4 botones (Difícil, Repasar, Dominada, Baúl) están en LA MISMA FILA.
        await tester.scrollUntilVisible(
          find.text('Baúl'),
          240,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pump(const Duration(milliseconds: 200));
        final yHard = tester.getCenter(find.text('Difícil').first).dy;
        final yReview = tester.getCenter(find.text('Repasar').first).dy;
        final yEasy = tester.getCenter(find.text('Dominada').first).dy;
        final yVault = tester.getCenter(find.text('Baúl').first).dy;
        expect((yHard - yReview).abs(), lessThan(2.0));
        expect((yHard - yEasy).abs(), lessThan(2.0));
        expect((yHard - yVault).abs(), lessThan(2.0));

        // Enviar la tarjeta al Baúl de revisión.
        await tester.tap(find.text('Baúl').first);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull);
        expect(
          store.topicById('tutorial_memorix_01')!.cards.first.isInVault,
          isTrue,
        );

        // Volver a la asignatura usando el botón directo (sin usar BackButton arriba).
        await tester.scrollUntilVisible(
          find.text('Volver a temarios · Tutorial de Bienvenida'),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.text('Volver a temarios · Tutorial de Bienvenida'),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(
          find.text('Volver a temarios · Tutorial de Bienvenida'),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(
          find.text('Baúl de revisión · 1 tarjeta en cuarentena'),
          findsOneWidget,
        );

        // Entrar al Baúl desde el bloque de Tarjetas de estudio -> menú inferior SIGUE visible.
        await tester.ensureVisible(
          find.text('Baúl de revisión · 1 tarjeta en cuarentena'),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(
          find.text('Baúl de revisión · 1 tarjeta en cuarentena'),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Borrar todas'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Sacar del baúl'),
          240,
          scrollable: find.descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          ).first,
        );
        expect(find.text('Sacar del baúl'), findsOneWidget);

        // Volver del Baúl a la asignatura y abrir el gestor profesional de diálogos.
        await tester.tap(find.byType(BackButton).last);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.ensureVisible(
          find.byTooltip('Gestionar / editar diálogos').first,
        );
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.byTooltip('Gestionar / editar diálogos').first);
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.text('Añadir diálogo'), findsOneWidget);
        expect(find.text('Probar en el aula'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('#1'),
          240,
          scrollable: find.descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          ).first,
        );
        expect(find.text('#1'), findsOneWidget);
        await tester.tap(find.byType(BackButton).last);
        await tester.pump(const Duration(milliseconds: 400));

        // Añadir un tema vacío sin tarjetas ni clase y desplegar todo para verificar
        // los 3 bloques desactivados y el mensaje "Necesitas agregar tarjetas para poder jugar".
        await tester.runAsync(
          () => store.saveCustomTopic(
            const StudyTopic(
              id: 'empty_draft_topic',
              categoryId: 'tutorial_bienvenida',
              title: '06. Borrador Vacío',
              metadata: TopicMetadata(
                course: 'Tutorial',
                section: 'borrador',
                title: '06. Borrador Vacío',
                description: 'Tema vacío para verificar bloques desactivados.',
              ),
              cards: [],
              isCustom: true,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        // Como el nuevo tema nace contraído por defecto, desplegamos todo para inspeccionar sus bloques.
        final expandMatches = find.text('Desplegar todo');
        if (expandMatches.evaluate().isNotEmpty) {
          await tester.ensureVisible(expandMatches.last);
          await tester.tap(expandMatches.last);
          await tester.pump(const Duration(milliseconds: 300));
        }
        await tester.scrollUntilVisible(
          find.text('Necesitas agregar tarjetas para poder jugar'),
          300,
          scrollable: find.descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          ).first,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Tarjetas de estudio · Sin tarjetas'), findsOneWidget);
        expect(
          find.text('Necesitas agregar tarjetas para poder jugar'),
          findsOneWidget,
        );
        expect(
          find.text('Clase del Profesor Memo · Sin diálogos'),
          findsOneWidget,
        );

        // Probar Juegos, Perfil y Crear (Modo Avanzado + guía de Memi) a 320px.
        for (final tabLabel in ['Juegos', 'Perfil', 'Crear']) {
          await tester.tap(find.text(tabLabel).last);
          await tester.pump(const Duration(milliseconds: 300));
          final err = tester.takeException();
          expect(err, isNull, reason: 'Overflow en $tabLabel a 320px: $err');
        }

        await tester.tap(find.text('Modo Avanzado'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(seconds: 3));
        expect(find.text('¿Qué es esto? Pregúntale a Memi'), findsOneWidget);
        await tester.ensureVisible(find.text('¿Qué es esto? Pregúntale a Memi'));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(find.text('¿Qué es esto? Pregúntale a Memi'));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Memi te explica el Modo Avanzado'), findsOneWidget);
        expect(tester.takeException(), isNull);

        store.dispose();
      },
    );
  });
}
