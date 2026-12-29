import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:memorix/data/memorix_repository.dart';
import 'package:memorix/main.dart';
import 'package:memorix/state/memorix_store.dart';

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

  group('MemorixRepository School Lesson JSON parser', () {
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

  group('MemorixApp v0.2.0 Navigation, School & Visual-first Editor', () {
    testWidgets('loads 5 categories, 5 school lessons, and navigates all tabs', (
      WidgetTester tester,
    ) async {
      final store = MemorixStore();
      await store.initialize();

      expect(store.categories.length, 5);
      expect(store.totalTopicsCount, 19);
      expect(store.totalCardsCount, greaterThan(900));
      expect(store.schoolLessons.length, 5);

      await tester.pumpWidget(MemorixApp(store: store));
      await tester.pumpAndSettle();

      // Home (Tarjetas)
      expect(find.text('English in Use'), findsOneWidget);
      expect(find.text('Flutter & Dart'), findsOneWidget);

      // Navigate to Escuela tab
      await tester.tap(find.text('Escuela'));
      await tester.pumpAndSettle();
      expect(find.text('Aprende con el Prof. Memo'), findsOneWidget);
      expect(find.text('Crear clase de Escuela'), findsOneWidget);

      // Navigate to Juegos tab
      await tester.tap(find.text('Juegos'));
      await tester.pumpAndSettle();
      expect(find.text('Conectar Conceptos'), findsOneWidget);
      expect(find.text('Cartas Boca Abajo'), findsOneWidget);

      // Navigate to Crear tab -> defaults to Visual Cards (NOT JSON)
      await tester.tap(find.text('Crear'));
      await tester.pumpAndSettle();
      expect(find.text('Creador Visual (Sin JSON)'), findsOneWidget);
      expect(find.text('Información del temario'), findsOneWidget);

      // Switch Crear domain to Escuela (Diálogos del Profesor)
      await tester.tap(find.text('Escuela (Diálogos del Profesor)'));
      await tester.pumpAndSettle();
      expect(find.text('Creador Visual de Diálogos'), findsOneWidget);
      expect(find.text('Datos de la clase del Profesor'), findsOneWidget);

      // Navigate to Perfil tab
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Estudiante Memorix'), findsOneWidget);

      store.dispose();
    });
  });
}
