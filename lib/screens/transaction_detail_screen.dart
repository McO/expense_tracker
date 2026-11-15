import '../services/amount_format.dart';
import 'package:flutter/material.dart';
import '../widgets/transaction_style.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import 'transaction_editor.dart';
import '../services/exchange.dart';
import '../services/transaction_service.dart';

class TransactionDetailScreen extends StatelessWidget {
  final Transaction transaction;
  final LocaleLookup localeLookup;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
    this.localeLookup = deviceLocale,
  });

  Future<void> _navigateToEdit(BuildContext context) async {
    final result = await openTransactionEditor(context, transaction, localeLookup);

    if (result == true && context.mounted) {
      // Navigate back to previous screen after successful edit
      Navigator.pop(context, true);
    }
  }

  Widget _exchangeSummary() {
    return FutureBuilder<Transaction?>(
      future: TransactionService().getExchangePartner(transaction),
      builder: (context, snapshot) {
        final partner = snapshot.data;
        if (partner == null) return const SizedBox.shrink();
        final source = transaction.isExpense ? transaction : partner;
        final target = transaction.isExpense ? partner : transaction;
        return Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Card(
            child: ListTile(
              key: const Key('exchange-summary'),
              leading: const Icon(Icons.currency_exchange),
              title: Text(exchangeSummary(source, target, localeLookup())),
            ),
          ),
        );
      },
    );
  }

  Color get _transactionTypeColor {
    return transactionColor(transaction);
  }

  IconData get _transactionTypeIcon {
    return transaction.increasesBalance ? Icons.trending_up : Icons.trending_down;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Transaction details',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => _navigateToEdit(context),
            tooltip: 'Edit transaction',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amount Card
            Card(
              color: _transactionTypeColor.withValues(alpha: 0.1),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: _transactionTypeColor,
                      child: Text(
                        transaction.category.icon,
                        style: const TextStyle(fontSize: 28),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                _transactionTypeIcon,
                                color: _transactionTypeColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                transaction.type.name,
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: _transactionTypeColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            transaction.formattedAmountWithSign(localeLookup()),
                            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: _transactionTypeColor,
                            ),
                          ),
                          Text(
                            transaction.category.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                          ),
                          if (!transaction.countsInStatistics) ...[
                            const SizedBox(height: 8),
                            const NotCountedMarker(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (transaction.exchangeId != null) _exchangeSummary(),
            const SizedBox(height: 24),

            // Title Section
            _buildDetailCard(
              context,
              icon: Icons.title,
              title: 'Title',
              content: transaction.title,
            ),
            const SizedBox(height: 16),

            // Date and Time Section
            _buildDetailCard(
              context,
              icon: Icons.calendar_today,
              title: 'Date & Time',
              content: DateFormat('EEEE, MMMM d, yyyy • h:mm a').format(transaction.date),
            ),
            const SizedBox(height: 16),

            // Description Section
            if (transaction.description.isNotEmpty) ...[
              _buildDetailCard(
                context,
                icon: Icons.description,
                title: 'Description',
                content: transaction.description,
                isMultiline: true,
              ),
              const SizedBox(height: 16),
            ],

            // Additional Info Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Additional Information',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildInfoRow(
                      context,
                      'Transaction ID',
                      transaction.id,
                      Icons.fingerprint,
                    ),
                    const Divider(),
                    _buildInfoRow(
                      context,
                      'Transaction Type',
                      transaction.type.name,
                      _transactionTypeIcon,
                      color: _transactionTypeColor,
                    ),
                    const Divider(),
                    _buildInfoRow(
                      context,
                      'Day of Week',
                      DateFormat('EEEE').format(transaction.date),
                      Icons.today,
                    ),
                    const Divider(),
                    _buildInfoRow(
                      context,
                      'Time Added',
                      DateFormat('h:mm a').format(
                        DateTime.fromMillisecondsSinceEpoch(
                          int.parse(transaction.id),
                        ),
                      ),
                      Icons.access_time,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String content,
    bool isMultiline = false,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: color ?? Colors.grey[600],
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Colors.grey[600],
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
} 