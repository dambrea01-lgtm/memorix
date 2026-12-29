import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:memorix/data/memorix_repository.dart';
import 'package:memorix/main.dart';
import 'package:memorix/state/memorix_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MemorixRepository JSON parser', () {
    test('parses valid sample template JSON correctly', () {
      final result = MemorixRepository.parsePortableTopicJson(
        MemorixRepository.sampleJsonTemplate(),
        categoryId: 'flutter',
      );

      expect(result.isValid, isTrue);
      expect(result.topic, isNotNull);
      expect(result.topic!.cards.length, 4);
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

  group('MemorixApp & Bundled Local JSON Decks', () {
    testWidgets('loads all 5 bundled categories and navigates tabs', (
      WidgetTester tester,
    ) async {
      final store = MemorixStore();
      await store.initialize();

      expect(store.categories.length, 5);
      expect(store.totalTopicsCount, 19);
      expect(store.totalCardsCount, greaterThan(900));

      await tester.pumpWidget(MemorixApp(store: store));
      await tester.pumpAndSettle();

      // Home screen shows bundled categories
      expect(find.text('English in Use'), findsOneWidget);
      expect(find.text('Flutter & Dart'), findsOneWidget);

      // Navigate to Juegos tab
      await tester.tap(find.text('Juegos'));
      await tester.pumpAndSettle();
      expect(find.text('Conectar Conceptos'), findsOneWidget);
      expect(find.text('Cartas Boca Abajo'), findsOneWidget);

      // Navigate to Editor JSON tab
      await tester.tap(find.text('Editor JSON'));
      await tester.pumpAndSettle();
      expect(find.text('Importar / Código JSON'), findsOneWidget);
      expect(find.text('Creador Visual de JSON'), findsOneWidget);

      // Navigate to Perfil tab
      await tester.tap(find.text('Perfil'));
      await tester.pumpAndSettle();
      expect(find.text('Estudiante Memorix'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Hoja de ruta · Memorix'),
        300,
      );
      expect(find.text('Hoja de ruta · Memorix'), findsOneWidget);

      store.dispose();
    });
  });
}
