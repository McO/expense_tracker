import 'dart:io';

import 'package:expense_tracker/models/currency.dart';
import 'package:expense_tracker/services/account_service.dart';
import 'package:expense_tracker/services/csv_import.dart';
import 'package:expense_tracker/services/demo_data.dart';
import 'package:expense_tracker/services/ledger_totals.dart';
import 'package:expense_tracker/services/transaction_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final csv = File('android/app/src/debug/assets/flutter_assets/'
          '$demoTransactionsAsset')
      .readAsStringSync();
  final today = DateTime(2027, 4, 2);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the demo file imports completely, with known categories', () async {
    final account = (await AccountService().getSelectedAccount())!;
    final preview = await TransactionService().previewImport(csv, account);
    expect(preview.fileError, isNull);
    expect(preview.invalid, isEmpty);
    expect(preview.mappedToOther, 0);
    expect(preview.toImport.length, parseCsvRecords(csv).length - 1);
  });

  test('seeds an empty app, newest transaction today, balance positive',
      () async {
    final count = await seedDemoTransactions(csv, today: today);
    final stored = await TransactionService().getTransactions();
    expect(stored, hasLength(count));
    expect(count, greaterThan(0));

    final dates = stored.map((t) => t.date).toList()..sort();
    expect(dates.last, DateTime(2027, 4, 2, 12));
    // First and last rows of the file are 79 days apart.
    expect(dates.first, DateTime(2027, 1, 13, 12));
    expect(LedgerTotals.balance(stored), greaterThan(0));
  });

  test('does nothing when transactions exist', () async {
    await seedDemoTransactions(csv, today: today);
    final before = (await TransactionService().getTransactions()).length;
    expect(await seedDemoTransactions(csv, today: today), 0);
    expect((await TransactionService().getTransactions()).length, before);
  });

  test('writes nothing when the account uses another currency', () async {
    final accounts = AccountService();
    final account = (await accounts.getSelectedAccount())!;
    await accounts.updateAccount(account.copyWith(currency: Currency.eur));
    await expectLater(
        seedDemoTransactions(csv, today: today), throwsFormatException);
    expect(await TransactionService().getTransactions(), isEmpty);
  });
}
