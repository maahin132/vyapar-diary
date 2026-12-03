
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class AccountDetailsScreen extends StatefulWidget {
  final int accountId;

  const AccountDetailsScreen({
    super.key,
    required this.accountId,
  });

  @override
  State<AccountDetailsScreen> createState() =>
      _AccountDetailsScreenState();
}

class _AccountDetailsScreenState
    extends State<AccountDetailsScreen> {
  Map<String, dynamic>? account;
  List<Map<String, dynamic>> transactions = [];

  bool isLoading = true;

  final amountController = TextEditingController();
  final noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDetails();
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> loadDetails() async {
    try {
      final accountData = await DatabaseHelper.instance
          .getAccountById(widget.accountId);

      final transactionData = await DatabaseHelper.instance
          .getAccountTransactions(widget.accountId);

      if (!mounted) return;

      setState(() {
        account = accountData;
        transactions = transactionData;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load details: $e')),
      );
    }
  }

  double get totalReceived {
    return transactions
        .where((t) => t['type'] == 'received')
        .fold(0.0, (sum, t) => sum + (t['amount'] as num).toDouble());
  }

  double get totalPaid {
    return transactions
        .where((t) => t['type'] == 'paid')
        .fold(0.0, (sum, t) => sum + (t['amount'] as num).toDouble());
  }

  String money(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  String formatDate(String value) {
    final date = DateTime.tryParse(value)?.toLocal();

    if (date == null) return value;

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> addTransaction(String type) async {
    amountController.clear();
    noteController.clear();

    final formKey = GlobalKey<FormState>();

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            type == 'received' ? 'Paisa Aaya' : 'Paisa Diya',
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Amount *',
                    prefixText: '₹ ',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final amount = double.tryParse(
                      value?.trim() ?? '',
                    );

                    if (amount == null || amount <= 0) {
                      return 'Enter a valid amount';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: noteController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Note (Optional)',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (shouldSave != true) return;

    try {
      await DatabaseHelper.instance.insertTransaction(
        accountId: widget.accountId,
        type: type,
        amount: double.parse(amountController.text.trim()),
        note: noteController.text.trim().isEmpty
            ? null
            : noteController.text.trim(),
      );

      await loadDetails();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction saved successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save transaction: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF176B55);

    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Account Details')),
        body: const Center(child: Text('Account not found')),
      );
    }

    final name = account!['name'] as String;
    final type = account!['type'] as String;
    final phone = account!['phone']?.toString() ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Account Details',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: loadDetails,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: green.withValues(alpha: 0.12),
                      child: const Icon(
                        Icons.person_outline,
                        color: green,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(type.toUpperCase()),
                    if (phone.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(phone),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            const Text(
              'Transaction Summary',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _summaryCard(
                    'Paisa Aaya',
                    money(totalReceived),
                    Colors.green,
                    Icons.arrow_downward,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _summaryCard(
                    'Paisa Diya',
                    money(totalPaid),
                    Colors.red,
                    Icons.arrow_upward,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => addTransaction('received'),
                    icon: const Icon(Icons.add),
                    label: const Text('Paisa Aaya'),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => addTransaction('paid'),
                    icon: const Icon(Icons.remove),
                    label: const Text('Paisa Diya'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            const Text(
              'Transaction History',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            if (transactions.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 45,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No Transactions Yet',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Your transactions will appear here.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              ...transactions.map((transaction) {
                final received = transaction['type'] == 'received';
                final amount =
                    (transaction['amount'] as num).toDouble();

                return Card(
                  margin: const EdgeInsets.only(bottom: 9),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: received
                          ? Colors.green.withValues(alpha: 0.12)
                          : Colors.red.withValues(alpha: 0.12),
                      child: Icon(
                        received
                            ? Icons.arrow_downward
                            : Icons.arrow_upward,
                        color: received ? Colors.green : Colors.red,
                      ),
                    ),
                    title: Text(
                      received ? 'Paisa Aaya' : 'Paisa Diya',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      [
                        formatDate(transaction['date'].toString()),
                        if (transaction['note'] != null &&
                            transaction['note'].toString().isNotEmpty)
                          transaction['note'].toString(),
                      ].join(' • '),
                    ),
                    trailing: Text(
                      '${received ? '+' : '-'}${money(amount)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: received ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String amount,
    Color color,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(height: 10),
            Text(title),
            const SizedBox(height: 5),
            FittedBox(
              child: Text(
                amount,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
