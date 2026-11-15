import 'dart:ui';

import '../models/account.dart';
import '../models/category.dart';
import '../models/currency.dart';
import '../models/transaction.dart';
import '../models/transaction_type.dart';
import 'amount_format.dart';

/// Implied rate (received per 1 given), display only; null for a non-positive
/// amount. Never used to convert a balance (vision non-goal 5).
double? impliedRate(double given, double received) =>
    given > 0 && received > 0 ? received / given : null;

/// Rate in [locale]'s decimal separator: at least 2, at most 4 decimals.
String formatRate(double rate, Locale locale) {
  var s = rate.toStringAsFixed(4);
  final dot = s.indexOf('.');
  var end = s.length;
  while (end - dot - 1 > 2 && s[end - 1] == '0') {
    end--;
  }
  s = s.substring(0, end);
  var whole = s.substring(0, dot);
  final frac = s.substring(dot + 1);
  final sep = groupSeparator(locale);
  final buf = StringBuffer();
  for (var i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) buf.write(sep);
    buf.write(whole[i]);
  }
  return '$buf${decimalSeparator(locale)}$frac';
}

/// `1 € = 34,00 ₺`, or null when there is no valid rate.
String? formatImpliedRate(double given, double received, Currency from,
    Currency to, Locale locale) {
  final rate = impliedRate(given, received);
  if (rate == null) return null;
  return '1 ${from.symbol} = ${formatRate(rate, locale)} ${to.symbol}';
}

/// `Exchanged 200,00 € → 6.800,00 ₺ (1 € = 34,00 ₺)`.
String exchangeSummary(Transaction source, Transaction target, Locale locale) {
  final given = formatAmount(source.amount, source.currency, locale, grouping: true);
  final received = formatAmount(target.amount, target.currency, locale, grouping: true);
  final rate = formatImpliedRate(
      source.amount, target.amount, source.currency, target.currency, locale);
  return 'Exchanged $given ${source.currency.symbol} → $received ${target.currency.symbol}'
      '${rate == null ? '' : ' ($rate)'}';
}

/// Builds the two linked sides: money out of [from], money in to [to].
/// Amounts are rounded to each account's currency decimals.
({Transaction source, Transaction target}) buildExchange({
  required String exchangeId,
  required String sourceId,
  required String targetId,
  required Account from,
  required Account to,
  required double given,
  required double received,
  required DateTime date,
  String note = '',
  Category category = Category.exchange,
}) {
  final title = note.trim().isEmpty ? 'Exchange' : note.trim();
  Transaction side(String id, Account a, double amount, TransactionType type) =>
      Transaction(
        id: id,
        title: title,
        amount: a.currency.roundAmount(amount),
        currency: a.currency,
        category: category,
        date: date,
        description: note.trim(),
        type: type,
        accountId: a.id,
        exchangeId: exchangeId,
      );
  return (
    source: side(sourceId, from, given, TransactionType.expense),
    target: side(targetId, to, received, TransactionType.income),
  );
}
