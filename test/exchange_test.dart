import 'dart:convert';

import 'package:expense_tracker/models/account.dart';
import 'package:expense_tracker/models/category.dart';
import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/models/transaction.dart';
import 'package:expense_tracker/screens/exchange_screen.dart';
import 'package:expense_tracker/screens/transaction_detail_screen.dart';
import 'package:expense_tracker/screens/transaction_editor.dart';
import 'package:expense_tracker/services/cash_statistics.dart';
import 'package:expense_tracker/services/category_service.dart';
import 'package:expense_tracker/services/exchange.dart';
import 'package:expense_tracker/services/ledger_totals.dart';
import 'package:expense_tracker/services/transaction_service.dart';
import 'package:flutter/material.dart';
import 'package:expense_tracker/widgets/transaction_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _try = Currency(code: 'TRY', symbol: '₺', name: 'Turkish Lira', isCustom: true);
final _eurAcc = Account(id: 'eur', name: 'Euro cash', currency: Currency.eur, isDefault: true);
final _tryAcc = Account(id: 'try', name: 'Lira cash', currency: _try);
final _eurAcc2 = Account(id: 'eur2', name: 'More euro', currency: Currency.eur);
Locale _de() => const Locale('de', 'DE');

Future<void> _seedAccounts() async {
  SharedPreferences.setMockInitialValues({
    'accounts': [for (final a in [_eurAcc, _tryAcc, _eurAcc2]) jsonEncode(a.toJson())],
    'selected_account_id': 'eur',
  });
}

({Transaction source, Transaction target}) _pair() => buildExchange(
    exchangeId: 'x1', sourceId: '1', targetId: '2', from: _eurAcc, to: _tryAcc,
    given: 200, received: 6800, date: DateTime(2026, 11, 4));

void _big(WidgetTester t) {
  t.view.physicalSize = const Size(1200, 3000);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('exchangeId round-trips and is absent from legacy JSON', () {
    final cats = [...Category.defaultCategories, ...Category.ledgerCategories];
    final t = _pair().source;
    final json = jsonDecode(jsonEncode(t.toJson()));
    expect(json['exchangeId'], 'x1');
    expect(Transaction.fromJson(json, cats).exchangeId, 'x1');
    json.remove('exchangeId');
    expect(Transaction.fromJson(json, cats).exchangeId, isNull);
    expect(t.copyWith(title: 'n').exchangeId, 'x1');
    final plain = Transaction(id: '9', title: 'p', amount: 1, currency: Currency.eur,
        category: cats.first, date: DateTime(2026), accountId: 'a');
    expect(plain.toJson().containsKey('exchangeId'), isFalse);
  });

  test('Exchange category exists on a fresh install and an existing one', () async {
    var cats = await CategoryService().getCategories();
    final ex = cats.firstWhere((c) => c.id == Category.exchangeId);
    expect(ex.countsInStatistics, isFalse);

    final old = Category.defaultCategories.first.copyWith(name: 'Renamed');
    SharedPreferences.setMockInitialValues({
      'categories_defaults_initialized_v2': true,
      'categories_ledger_ensured_v1': true,
      'categories': [
        jsonEncode(old.toJson()),
        jsonEncode(Category.topUp.toJson()),
        jsonEncode(Category.correction.toJson()),
      ],
    });
    cats = await CategoryService().getCategories();
    expect(cats.where((c) => c.id == Category.exchangeId).length, 1);
    expect(cats.firstWhere((c) => c.id == old.id).name, 'Renamed');
    expect(cats.length, 4);
    cats = await CategoryService().getCategories();
    expect(cats.length, 4);
  });

  test('implied rate formatting', () {
    expect(formatImpliedRate(200, 6800, Currency.eur, _try, _de()), '1 € = 34,00 ₺');
    expect(formatImpliedRate(3, 10, Currency.eur, _try, _de()), '1 € = 3,3333 ₺');
    expect(formatImpliedRate(0, 10, Currency.eur, _try, _de()), isNull);
  });

  test('exchange moves balances but not statistics', () {
    final p = _pair();
    expect(LedgerTotals.balance([p.source]), -200);
    expect(LedgerTotals.balance([p.target]), 6800);
    final s = LedgerTotals.statistics([p.source, p.target]);
    expect(s.totalIncome, 0);
    expect(s.totalExpenses, 0);
    expect(s.savingsRate, 0);
    final stats = CashStatistics.compute(
        transactions: [p.source], accountId: 'eur', today: DateTime(2026, 11, 5),
        period: StatsPeriod.thisMonth);
    expect(stats.balance, -200);
    expect(stats.spending, 0);
    expect(stats.spendingMix, isEmpty);
  });

  test('deleting one side deletes both; CSV exports each own side', () async {
    await _seedAccounts();
    final svc = TransactionService();
    final p = _pair();
    await svc.saveExchange(p.source, p.target);
    final eurCsv = await svc.buildCSV(accountId: 'eur');
    final tryCsv = await svc.buildCSV(accountId: 'try');
    expect(eurCsv, contains(',Exchange,-200.00,EUR,'));
    expect(tryCsv, contains(',Exchange,6800.00,TRY,'));
    expect((await svc.getExchangePartner(p.source))!.id, '2');
    await svc.deleteTransaction('2');
    expect(await svc.getTransactions(), isEmpty);
  });

  test('delete confirm mentions the other side only when a partner exists', () async {
    await _seedAccounts();
    final p = _pair();
    expect(deleteConfirmText(p.source, hasPartner: true), contains('other side'));
    expect(deleteConfirmText(p.source), isNot(contains('other side')));
    await TransactionService().saveExchange(p.source, p.target);
    expect(await deleteConfirmMessage(p.source), contains('other side'));
    await TransactionService().deleteTransaction('1');
    final orphan = p.source.copyWith(id: '7');
    await TransactionService().saveTransaction(orphan);
    expect(await deleteConfirmMessage(orphan), isNot(contains('other side')));
  });

  testWidgets('form: implied rate, saves two linked transactions', (tester) async {
    _big(tester);
    await _seedAccounts();
    await tester.pumpWidget(MaterialApp(home: ExchangeScreen(localeLookup: _de)));
    await tester.pumpAndSettle();
    // defaults: from EUR, to TRY (first different-currency account)
    await tester.enterText(find.byKey(const Key('exchange-given')), '200');
    await tester.enterText(find.byKey(const Key('exchange-received')), '6800');
    await tester.pump();
    expect(find.text('1 € = 34,00 ₺'), findsOneWidget);
    await tester.tap(find.text('Save exchange'));
    await tester.pumpAndSettle();
    final all = await TransactionService().getTransactions();
    expect(all.length, 2);
    final out = all.firstWhere((t) => t.accountId == 'eur');
    final inn = all.firstWhere((t) => t.accountId == 'try');
    expect(out.signedAmount, -200);
    expect(inn.signedAmount, 6800);
    expect(out.category.id, Category.exchangeId);
    expect(inn.category.id, Category.exchangeId);
    expect(out.exchangeId, isNotNull);
    expect(out.exchangeId, inn.exchangeId);
  });

  Future<void> pickTo(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('exchange-to')));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(name).last);
    await tester.pumpAndSettle();
  }

  testWidgets('validation: same account, same currency, empty/zero amounts',
      (tester) async {
    _big(tester);
    await _seedAccounts();
    await tester.pumpWidget(MaterialApp(home: ExchangeScreen(localeLookup: _de)));
    await tester.pumpAndSettle();
    final svc = TransactionService();

    await tester.enterText(find.byKey(const Key('exchange-given')), '200');
    await tester.enterText(find.byKey(const Key('exchange-received')), '6800');
    await pickTo(tester, 'Euro cash'); // same account
    await tester.tap(find.text('Save exchange'));
    await tester.pumpAndSettle();
    expect(find.text('From and To must be different accounts'), findsOneWidget);
    expect(await svc.getTransactions(), isEmpty);

    await pickTo(tester, 'More euro'); // same currency
    await tester.enterText(find.byKey(const Key('exchange-received')), '100');
    await tester.tap(find.text('Save exchange'));
    await tester.pumpAndSettle();
    expect(find.text('Accounts must have different currencies'), findsOneWidget);
    expect(await svc.getTransactions(), isEmpty);

    await pickTo(tester, 'Lira cash');
    await tester.enterText(find.byKey(const Key('exchange-received')), '0');
    await tester.tap(find.text('Save exchange'));
    await tester.pumpAndSettle();
    expect(find.text('Amount must be greater than zero'), findsOneWidget);
    expect(await svc.getTransactions(), isEmpty);

    await tester.enterText(find.byKey(const Key('exchange-received')), '');
    await tester.tap(find.text('Save exchange'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter an amount'), findsOneWidget);
    expect(await svc.getTransactions(), isEmpty);
  });

  testWidgets('editing either side opens the form pre-filled and updates both',
      (tester) async {
    _big(tester);
    await _seedAccounts();
    final p = _pair();
    await TransactionService().saveExchange(p.source, p.target);
    await tester.pumpWidget(MaterialApp(
        home: Builder(
            builder: (c) => TextButton(
                onPressed: () => openTransactionEditor(c, p.target, _de),
                child: const Text('go')))));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Edit exchange'), findsOneWidget);
    expect(tester.widget<TextFormField>(find.descendant(
            of: find.byKey(const Key('exchange-given')),
            matching: find.byType(TextFormField))).controller!.text, '200,00');
    expect(tester.widget<TextFormField>(find.descendant(
            of: find.byKey(const Key('exchange-received')),
            matching: find.byType(TextFormField))).controller!.text, '6800,00');
    await tester.enterText(find.byKey(const Key('exchange-given')), '210');
    await tester.enterText(find.byKey(const Key('exchange-received')), '7000');
    await tester.enterText(find.widgetWithText(TextFormField, 'Note (optional)'), 'Bureau');
    await tester.tap(find.text('Save exchange'));
    await tester.pumpAndSettle();
    final all = await TransactionService().getTransactions();
    expect(all.length, 2);
    final inn = all.firstWhere((t) => t.id == '2');
    expect(inn.amount, 7000);
    final out = all.firstWhere((t) => t.id == '1');
    expect(out.amount, 210);
    expect(out.description, 'Bureau');
    expect(inn.description, 'Bureau');
    expect(inn.exchangeId, 'x1');
    expect(all.firstWhere((t) => t.id == '1').exchangeId, 'x1');
  });

  testWidgets('detail shows the exchange summary', (tester) async {
    _big(tester);
    await _seedAccounts();
    final p = _pair();
    await TransactionService().saveExchange(p.source, p.target);
    await tester.pumpWidget(MaterialApp(
        home: TransactionDetailScreen(transaction: p.target, localeLookup: _de)));
    await tester.pumpAndSettle();
    expect(find.text('Exchanged 200,00 € → 6.800,00 ₺ (1 € = 34,00 ₺)'),
        findsOneWidget);
  });
}
