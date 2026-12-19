import 'package:expense_tracker/models/category.dart';
import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/models/transaction.dart';
import 'package:expense_tracker/models/transaction_type.dart';
import 'package:expense_tracker/services/title_suggestions.dart';
import 'package:flutter_test/flutter_test.dart';

final Category _food = Category.defaultCategories.first;
final Category _other = Category.defaultCategories.last;

Transaction _t(String title, DateTime date,
        {String account = 'a1', Category? category}) =>
    Transaction(
      id: '${title}_${date.microsecondsSinceEpoch}_$account',
      title: title,
      amount: 5,
      currency: Currency.usd,
      category: category ?? _food,
      date: date,
      type: TransactionType.expense,
      accountId: account,
    );

List<String> _titles(List<TitleSuggestion> s) => s.map((e) => e.title).toList();

void main() {
  final day1 = DateTime(2026, 12, 1, 9);
  final day2 = DateTime(2026, 12, 2, 9);
  final day3 = DateTime(2026, 12, 3, 9);

  test('matches any part of the title, case-insensitively', () {
    final history = [
      _t('Morning Coffee', day1),
      _t('Bus ticket', day2),
      _t('Cafe lunch', day3),
    ];
    final result = suggestTitles(
      history: history,
      accountId: 'a1',
      query: 'COFFEE',
    );
    expect(_titles(result), ['Morning Coffee']);

    final cafe = suggestTitles(history: history, accountId: 'a1', query: 'caf');
    expect(_titles(cafe), ['Cafe lunch']);
  });

  test('an empty query offers every title', () {
    final history = [_t('A', day1), _t('B', day2)];
    final result =
        suggestTitles(history: history, accountId: 'a1', query: '   ');
    expect(_titles(result), ['B', 'A']);
  });

  test('a query with no matching history offers nothing', () {
    final result = suggestTitles(
      history: [_t('Coffee', day1)],
      accountId: 'a1',
      query: 'zzz',
    );
    expect(result, isEmpty);
  });

  test('only transactions of the given account are suggested', () {
    final history = [
      _t('Coffee', day1, account: 'a1'),
      _t('Espresso', day2, account: 'a2'),
    ];
    expect(_titles(suggestTitles(history: history, accountId: 'a1', query: '')),
        ['Coffee']);
    expect(_titles(suggestTitles(history: history, accountId: 'a2', query: '')),
        ['Espresso']);
    expect(_titles(suggestTitles(history: history, accountId: '', query: '')),
        isEmpty);
  });

  test('ledger categories never contribute suggestions', () {
    final history = [
      _t('Top up cash', day3, category: Category.topUp),
      _t('Counted cash', day2, category: Category.correction),
      _t('Swap', day2, category: Category.exchange),
      _t('Groceries', day1),
    ];
    final result = suggestTitles(
      history: history,
      accountId: 'a1',
      query: '',
      excludedCategoryIds: {
        for (final c in Category.ledgerCategories) c.id,
      },
    );
    expect(_titles(result), ['Groceries']);
  });

  test('each title appears once, in its latest spelling and category', () {
    final history = [
      _t('coffee', day1, category: _other),
      _t('Coffee', day3, category: _food),
      _t('COFFEE ', day2, category: _other),
    ];
    final result = suggestTitles(history: history, accountId: 'a1', query: '');
    expect(result, hasLength(1));
    expect(result.single.title, 'Coffee');
    expect(result.single.category, _food);
  });

  test('most recently used comes first, even when used less often', () {
    final history = [
      _t('Old but often', day1),
      _t('Old but often', day1.add(const Duration(hours: 1))),
      _t('Old but often', day1.add(const Duration(hours: 2))),
      _t('Recent once', day3),
    ];
    final result = suggestTitles(history: history, accountId: 'a1', query: '');
    expect(_titles(result), ['Recent once', 'Old but often']);
  });

  test('frequency breaks a tie in recency', () {
    final sameTime = DateTime(2026, 12, 5, 12);
    final history = [
      _t('Rare', sameTime),
      _t('Common', sameTime),
      _t('Common', sameTime.subtract(const Duration(hours: 1))),
    ];
    final result = suggestTitles(history: history, accountId: 'a1', query: '');
    expect(_titles(result), ['Common', 'Rare']);
  });
}
