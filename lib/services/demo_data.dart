import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'account_service.dart';
import 'csv_import.dart';
import 'transaction_service.dart';
import 'transactions_store.dart';

/// Bundled only into debug APKs: the file lives in
/// `android/app/src/debug/assets/flutter_assets/`, not in `pubspec.yaml`.
const String demoTransactionsAsset = 'demo/demo_transactions.csv';

/// Loads the demo transactions at startup, only in a debug build running in
/// the Android emulator. Never stops the app from starting.
Future<void> loadDemoDataInEmulator() async {
  if (!kDebugMode || !Platform.isAndroid) return;
  try {
    final qemu = await Process.run('getprop', ['ro.boot.qemu']);
    if ((qemu.stdout as String).trim() != '1') return;
    final csv = await rootBundle.loadString(demoTransactionsAsset);
    final count = await seedDemoTransactions(csv, today: DateTime.now());
    if (count > 0) debugPrint('Demo data: loaded $count transactions.');
  } catch (e) {
    debugPrint('Demo data not loaded: $e');
  }
}

/// Imports [csv] into the selected account and returns the number of
/// transactions written. Does nothing when any transaction is stored already.
/// All dates move by the same number of days so the newest falls on [today].
Future<int> seedDemoTransactions(String csv, {required DateTime today}) async {
  if ((await TransactionsStore.read()).isNotEmpty) return 0;
  final account = await AccountService().getSelectedAccount();
  if (account == null) return 0;

  final preview = await TransactionService().previewImport(csv, account);
  if (preview.fileError != null) throw FormatException(preview.fileError!);
  if (preview.toImport.isEmpty) return 0;

  final newest = preview.toImport
      .map((t) => t.date)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  // UTC, so a daylight saving change cannot shorten a day.
  final shift = DateTime.utc(today.year, today.month, today.day)
      .difference(DateTime.utc(newest.year, newest.month, newest.day))
      .inDays;
  await commitImportPreview(ImportPreview(toImport: [
    for (final t in preview.toImport)
      t.copyWith(
          date: DateTime(
              t.date.year, t.date.month, t.date.day + shift, t.date.hour)),
  ]));
  return preview.toImport.length;
}
