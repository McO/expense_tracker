import 'package:expense_tracker/models/category.dart';
import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/models/transaction.dart';
import 'package:expense_tracker/models/transaction_type.dart';
import 'package:expense_tracker/screens/add_transaction_screen.dart';
import 'package:expense_tracker/services/account_service.dart';
import 'package:expense_tracker/services/transaction_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Transaction _tx(String title, Category category, String accountId,
        {DateTime? date}) =>
    Transaction(
      id: '${title.replaceAll(' ', '_')}_${category.id}_$accountId',
      title: title,
      amount: 4,
      currency: Currency.usd,
      category: category,
      date: date ?? DateTime(2026, 12, 1, 9),
      type: TransactionType.expense,
      accountId: accountId,
    );

void _bigSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('typing offers earlier titles of this account, never ledger ones',
      (tester) async {
    _bigSurface(tester);
    final account = await AccountService().getSelectedAccount();
    final food = Category.defaultCategories.first;
    final service = TransactionService();
    await service.saveTransaction(_tx('Morning coffee', food, account!.id));
    await service.saveTransaction(_tx('Coffee beans', food, account.id,
        date: DateTime(2026, 12, 2, 9)));
    await service.saveTransaction(_tx('Coffee elsewhere', food, 'other-account'));
    await service.saveTransaction(_tx('Coffee top-up', Category.topUp, account.id));

    await tester.pumpWidget(const MaterialApp(home: AddTransactionScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'coffee');
    await tester.pumpAndSettle();

    expect(find.text('Coffee beans'), findsOneWidget);
    expect(find.text('Morning coffee'), findsOneWidget);
    expect(find.text('Coffee elsewhere'), findsNothing);
    expect(find.text('Coffee top-up'), findsNothing);
  });

  testWidgets('choosing a suggestion fills the title and its last category; amount untouched',
      (tester) async {
    _bigSurface(tester);
    final account = await AccountService().getSelectedAccount();
    final food = Category.defaultCategories.first;
    final other = Category.defaultCategories.last;
    expect(food.id, isNot(other.id));
    await TransactionService()
        .saveTransaction(_tx('Weekly shop', other, account!.id));

    await tester.pumpWidget(const MaterialApp(home: AddTransactionScreen()));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'week');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Weekly shop'));
    await tester.pumpAndSettle();

    final titleField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Title'));
    expect(titleField.controller!.text, 'Weekly shop');

    final dropdown = tester.widget<DropdownButton<Category>>(
        find.byType(DropdownButton<Category>));
    expect(dropdown.value?.id, other.id);

    final amountField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Amount'));
    expect(amountField.controller!.text, isEmpty);
  });
}
