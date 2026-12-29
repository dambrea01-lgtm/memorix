/// Pruebas unitarias y de integración de interfaz para **Memorix v0.2.0**.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:memorix/data/memorix_repository.dart';
import 'package:memorix/main.dart';
import 'package:memorix/models/school_lesson.dart';
import 'package:memorix/state/memorix_store.dart';

/// Suite de pruebas unitarias y de widgets de **Memorix v0.2.0**.
///
/// Verifica:
/// - Validación de JSON de tarjetas y de clases de Escuela.
/// - Catálogo completo de 20 animaciones del Prof. Memo.
/// - Carga íntegra de las 5 temáticas, 19 temarios (>900 tarjetas) y 19 clases.
/// - Navegación entre Tarjetas, Escuela, 4 Juegos, Creador Visual por defecto y Perfil.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MemorixRepository Topic JSON parser', () {
    test('parses valid sample template JSON correctly', () {
      final result = MemorixRepository.parsePortableTopicJson(
        MemorixRepository.sampleJsonTemplate(),
        categoryId: 'flutter',
      );

      expect(result.isValid, isTrue);
      expect(result.topic, isNotNull);
      expect(result.topic!.cards.length, 3);
      expect(result.topic!.metadata.course, 'Mi Curso');
    });

    test('rejects invalid JSON syntax', () {
      final result = MemorixRepository.parsePortableTopicJson(
        '{ invalid json',
        categoryId: 'flutter',
      );

      expect(result.isValid, isFalse);
      expect(result.error, contains('JSON inválido'));
    });

    test('rejects JSON without cards array', () {
      final result = MemorixRepository.parsePortableTopicJson(
        '{"metadata": {"title": "Vacío"}, "cards": []}',
        categoryId: 'flutter',
      );

      expect(result.isValid, isFalse);
      expect(result.error, contains('cards'));
    });

    test('deduplicates repeated card IDs safely', () {
      const duplicateJson = '''
      {
        "metadata": { "title": "Duplicados" },
        "cards": [
          { "id": 1, "concept": "A", "definition": "Def A" },
          { "id": 1, "concept": "B", "definition": "Def B" }
        ]
      }
      ''';
      final result = MemorixRepository.parsePortableTopicJson(
        duplicateJson,
        categoryId: 'flutter',
      );

      expect(result.isValid, isTrue);
      final ids = result.topic!.cards.map((c) => c.id).toSet();
      expect(ids.length, 2);
    });
  });

  group('ProfessorAnimation & School Lesson JSON parser', () {
    test('exposes exactly 20 distinct professor animations', () {
      expect(ProfessorAnimation.values.length, 20);
      for (final anim in ProfessorAnimation.values) {
        expect(ProfessorAnimation.fromKey(anim.key), anim);
        expect(anim.label.isNotEmpty, isTrue);
        expect(anim.shortHint.isNotEmpty, isTrue);
      }
    });

    test('parses valid sample school lesson JSON correctly', () {
      final result = MemorixRepository.parsePortableSchoolLessonJson(
        MemorixRepository.sampleSchoolLessonJsonTemplate(),
        categoryId: 'flutter',
      );

      expect(result.isValid, isTrue);
      expect(result.lesson, isNotNull);
      expect(result.lesson!.dialogues.length, 4);
      expect(result.lesson!.professorName, 'Prof. Memo');
    });

    test('rejects school JSON without dialogues', () {
      final result = MemorixRepository.parsePortableSchoolLessonJson(
        '{"metadata": {"title": "Sin diálogos"}, "dialogues": []}',
        categoryId: 'flutter',
      );

      expect(result.isValid, isFalse);
      expect(result.error, contains('dialogues'));
    });
  });

  group('MemorixApp v0.2.0 Navigation, 19 School Lessons & 4 Games', () {
    testWidgets(
      'loads 5 categories, 19 topics, 19 school lessons, and renders all tabs',
      (WidgetTester tester) async {
        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        expect(store.categories.length, 5);
        expect(store.totalTopicsCount, 19);
        expect(store.totalCardsCount, greaterThan(900));
        expect(store.schoolLessons.length, 19);

        // Verificar que las 20 animaciones están representadas entre las 19 clases.
        final usedAnimations = store.schoolLessons
            .expand((l) => l.dialogues.map((d) => d.animation))
            .toSet();
        expect(usedAnimations.length, 20);

        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pumpAndSettle();

        // Inicio (Tarjetas)
        expect(find.text('English in Use'), findsOneWidget);
        expect(find.text('Flutter & Dart'), findsOneWidget);

        // Pestaña Escuela
        await tester.tap(find.text('Escuela'));
        await tester.pumpAndSettle();
        expect(find.text('Aprende con el Prof. Memo'), findsOneWidget);
        expect(find.text('19 clases disponibles'), findsOneWidget);

        // Pestaña Juegos -> 4 minijuegos visibles
        await tester.tap(find.text('Juegos'));
        await tester.pumpAndSettle();
        expect(find.text('Conectar Conceptos'), findsOneWidget);
        expect(find.text('Cartas Boca Abajo'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Quiz Contrarreloj'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Quiz Contrarreloj'), findsOneWidget);
        expect(find.text('Verdadero o Falso Express'), findsOneWidget);

        // Pestaña Crear -> abre por defecto en Creador Visual (sin JSON)
        await tester.tap(find.text('Crear'));
        await tester.pumpAndSettle();
        expect(find.text('Creador Visual (Sin JSON)'), findsOneWidget);
        expect(find.text('Información del temario'), findsOneWidget);

        // Cambio a Escuela en Crear -> abre en Creador Visual de Diálogos
        await tester.tap(find.text('Escuela (Profesor)'));
        await tester.pumpAndSettle();
        expect(find.text('Creador Visual de Diálogos'), findsOneWidget);
        expect(find.text('Datos de la clase del Profesor'), findsOneWidget);

        // Pestaña Perfil
        await tester.tap(find.text('Perfil'));
        await tester.pumpAndSettle();
        expect(find.text('Estudiante Memorix'), findsOneWidget);

        store.dispose();
      },
    );

    testWidgets(
      'renders all 5 tabs cleanly at narrow 320px width with zero RenderFlex overflow',
      (WidgetTester tester) async {
        // Simulamos un móvil muy estrecho (320x640) para garantizar cero desbordamientos.
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final store = MemorixStore();
        await tester.runAsync(() => store.initialize());

        await tester.pumpWidget(MemorixApp(store: store));
        await tester.pumpAndSettle();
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

        // Comprobar también el cambio a Escuela dentro de la pestaña Crear a 320px.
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
