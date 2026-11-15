import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/account.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../services/account_service.dart';
import '../services/amount_format.dart';
import '../services/category_service.dart';
import '../services/exchange.dart';
import '../services/transaction_service.dart';
import '../widgets/amount_field.dart';

/// Records a cash exchange as two linked transactions (ADR-0013): the amount
/// handed over leaves the *from* account, the amount received enters the *to*
/// account. Only both amounts are stored; the implied rate is display only.
/// Pass [existing] (either side) to edit the pair.
class ExchangeScreen extends StatefulWidget {
  final Transaction? existing;
  final LocaleLookup localeLookup;

  const ExchangeScreen({
    super.key,
    this.existing,
    this.localeLookup = deviceLocale,
  });

  @override
  State<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends State<ExchangeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _givenController = TextEditingController();
  final _receivedController = TextEditingController();
  final _noteController = TextEditingController();
  final _transactionService = TransactionService();

  List<Account> _accounts = [];
  Account? _from;
  Account? _to;
  DateTime _date = DateTime.now();
  Transaction? _source;
  Transaction? _target;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _givenController.dispose();
    _receivedController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final accountService = AccountService();
    final accounts = await accountService.getAccounts();
    final existing = widget.existing;
    Account? from;
    Account? to;
    if (existing != null) {
      final partner = await _transactionService.getExchangePartner(existing);
      if (partner != null) {
        _source = existing.isExpense ? existing : partner;
        _target = existing.isExpense ? partner : existing;
        from = accounts.where((a) => a.id == _source!.accountId).firstOrNull;
        to = accounts.where((a) => a.id == _target!.accountId).firstOrNull;
        final locale = widget.localeLookup();
        _givenController.text =
            formatAmount(_source!.amount, _source!.currency, locale);
        _receivedController.text =
            formatAmount(_target!.amount, _target!.currency, locale);
        _noteController.text = _source!.description;
        _date = _source!.date;
      }
    }
    if (from == null) {
      final selected = await accountService.getSelectedAccount();
      from = accounts.where((a) => a.id == selected?.id).firstOrNull ??
          accounts.firstOrNull;
      to = accounts
              .where((a) => a.id != from!.id && a.currency.code != from.currency.code)
              .firstOrNull ??
          accounts.where((a) => a.id != from!.id).firstOrNull;
    }
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      _from = from;
      _to = to;
      _loaded = true;
    });
  }

  double? _parse(String text, Account? account) => account == null
      ? null
      : parseAmount(text, account.currency, widget.localeLookup());

  String? get _rateText {
    final from = _from, to = _to;
    if (from == null || to == null) return null;
    final given = _parse(_givenController.text, from);
    final received = _parse(_receivedController.text, to);
    if (given == null || received == null) return null;
    return formatImpliedRate(
        given, received, from.currency, to.currency, widget.localeLookup());
  }

  String? _validateTo(Account? to) {
    if (to == null) return 'Please select an account';
    if (_from != null && to.id == _from!.id) {
      return 'From and To must be different accounts';
    }
    if (_from != null && to.currency.code == _from!.currency.code) {
      return 'Accounts must have different currencies';
    }
    return null;
  }

  String? _validatePositive(double amount) =>
      amount > 0 ? null : 'Amount must be greater than zero';

  String _label(Account a) => '${a.icon} ${a.name} (${a.currency.code})';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day,
          _date.hour, _date.minute));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final from = _from!, to = _to!;
    final given = _parse(_givenController.text, from)!;
    final received = _parse(_receivedController.text, to)!;
    final categories = await CategoryService().getCategories();
    final category = categories.firstWhere((c) => c.id == Category.exchangeId,
        orElse: () => Category.exchange);
    final now = DateTime.now().millisecondsSinceEpoch;
    final pair = buildExchange(
      exchangeId: _source?.exchangeId ?? 'x$now',
      sourceId: _source?.id ?? '$now',
      targetId: _target?.id ?? '${now + 1}',
      from: from,
      to: to,
      given: given,
      received: received,
      date: _date,
      note: _noteController.text,
      category: category,
    );
    if (_source != null && _target != null) {
      await _transactionService.updateExchange(pair.source, pair.target);
    } else {
      await _transactionService.saveExchange(pair.source, pair.target);
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final locale = widget.localeLookup();
    final rate = _rateText;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Exchange' : 'Edit exchange',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<Account>(
                    key: const Key('exchange-from'),
                    initialValue: _from,
                    decoration: const InputDecoration(
                        labelText: 'From account', border: OutlineInputBorder()),
                    items: [
                      for (final a in _accounts)
                        DropdownMenuItem(value: a, child: Text(_label(a)))
                    ],
                    onChanged: (a) => setState(() => _from = a),
                  ),
                  const SizedBox(height: 16),
                  if (_from != null)
                    AmountField(
                      key: const Key('exchange-given'),
                      controller: _givenController,
                      currency: _from!.currency,
                      locale: locale,
                      decoration: InputDecoration(
                          labelText: 'Amount given',
                          prefixText: _from!.currency.symbol,
                          border: const OutlineInputBorder()),
                      validateAmount: _validatePositive,
                      onChanged: (_) => setState(() {}),
                    ),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<Account>(
                    key: const Key('exchange-to'),
                    initialValue: _to,
                    decoration: const InputDecoration(
                        labelText: 'To account', border: OutlineInputBorder()),
                    items: [
                      for (final a in _accounts)
                        DropdownMenuItem(value: a, child: Text(_label(a)))
                    ],
                    validator: _validateTo,
                    onChanged: (a) => setState(() => _to = a),
                  ),
                  const SizedBox(height: 16),
                  if (_to != null)
                    AmountField(
                      key: const Key('exchange-received'),
                      controller: _receivedController,
                      currency: _to!.currency,
                      locale: locale,
                      decoration: InputDecoration(
                          labelText: 'Amount received',
                          prefixText: _to!.currency.symbol,
                          border: const OutlineInputBorder()),
                      validateAmount: _validatePositive,
                      onChanged: (_) => setState(() {}),
                    ),
                  const SizedBox(height: 16),
                  Text(rate ?? 'Rate: enter both amounts',
                      key: const Key('exchange-rate'),
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today),
                    title: Text(DateFormat('EEEE, MMMM d, yyyy').format(_date)),
                    onTap: _pickDate,
                  ),
                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _save,
                    child: const Text('Save exchange'),
                  ),
                ],
              ),
            ),
    );
  }
}
