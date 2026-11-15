import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../services/amount_format.dart';
import '../services/transaction_service.dart';
import 'edit_transaction_screen.dart';
import 'exchange_screen.dart';

/// Opens the right editor: the Exchange form (editing both sides) for a side
/// whose partner exists, the ordinary edit form otherwise. Returns true when saved.
Future<bool?> openTransactionEditor(
    BuildContext context, Transaction transaction, LocaleLookup localeLookup) async {
  final partner = await TransactionService().getExchangePartner(transaction);
  if (!context.mounted) return null;
  return Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) => partner != null
          ? ExchangeScreen(existing: transaction, localeLookup: localeLookup)
          : EditTransactionScreen(
              transaction: transaction, localeLookup: localeLookup),
    ),
  );
}
