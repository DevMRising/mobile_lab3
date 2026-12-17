import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:todo/main.dart';

void main() {
  testWidgets('Список задач на узком экране', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> tap(Finder item) async {
      await tester.ensureVisible(item);
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    Future<void> press(String label) => tap(find.text(label));
    Future<void> title(String value) async {
      await tester.enterText(find.byType(TextFormField), value);
      await press('Сохранить');
    }

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TodoApp());
    await tester.pumpAndSettle();
    await press('Добавить');
    await title('   ');
    expect(find.text('Введите название'), findsOneWidget);
    await tap(find.text('Обычный').last);
    await tap(find.text('Высокий').last);
    await title('Купить хлеб');
    expect(find.text('Высокий'), findsOneWidget);
    await press('Купить хлеб');
    await title('Купить молоко');
    expect(find.text('Купить хлеб'), findsNothing);
    await tap(find.byType(Checkbox));
    expect(
      tester.widget<Text>(find.text('Купить молоко')).style!.decoration,
      TextDecoration.lineThrough,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    await tester.pumpWidget(const TodoApp());
    await tester.pumpAndSettle();
    expect(find.text('Высокий'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    await press('Добавить');
    await title('Сдать работу');
    await press('Активные');
    expect(find.text('Купить молоко'), findsNothing);
    expect(find.text('Сдать работу'), findsOneWidget);
    await press('Выполненные');
    expect(find.text('Сдать работу'), findsNothing);
    expect(find.text('Купить молоко'), findsOneWidget);
    await press('Все');
    await tester.enterText(find.byType(TextField), 'МОЛ');
    await tester.pumpAndSettle();
    expect(find.text('Сдать работу'), findsNothing);
    expect(find.text('Купить молоко'), findsOneWidget);
    await tap(find.byTooltip('Удалить задачу'));
    await press('Удалить');
    expect(find.text('Нет подходящих задач'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    SharedPreferences.resetStatic();
    await tester.pumpWidget(const TodoApp());
    await tester.pumpAndSettle();
    expect(find.text('Купить молоко'), findsNothing);
    expect(find.text('Сдать работу'), findsOneWidget);
  });
}
