
import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'screens/accounts_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DatabaseHelper.instance.database;

  runApp(const VyaparDiaryApp());
}

class VyaparDiaryApp extends StatelessWidget {
  const VyaparDiaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Vyapar Diary',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF176B55),
        brightness: Brightness.light,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

// MAIN NAVIGATION

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState
    extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  final GlobalKey<HomeScreenState> _homeKey =
      GlobalKey<HomeScreenState>();

  late final List<Widget> _screens = [
    HomeScreen(
      key: _homeKey,
      onOpenAccounts: () => _onTabSelected(1),
    ),
    const AccountsScreen(),
    const HistoryScreen(),
    const SettingsScreen(),
  ];

  void _onTabSelected(int index) {
    setState(() {
      _selectedIndex = index;
    });

    if (index == 0) {
      _homeKey.currentState?.loadDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Accounts',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

// HOME DASHBOARD

class HomeScreen extends StatefulWidget {
  final VoidCallback onOpenAccounts;

  const HomeScreen({
    super.key,
    required this.onOpenAccounts,
  });

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  static const Color green = Color(0xFF176B55);

  bool isLoading = true;
  String? errorMessage;

  double totalReceived = 0;
  double totalPaid = 0;
  double totalReceivable = 0;
  double totalPayable = 0;

  int totalAccounts = 0;
  int totalCustomers = 0;
  int totalContractors = 0;
  int totalWorkers = 0;

  @override
  void initState() {
    super.initState();
    loadDashboard();
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> loadDashboard() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final accounts =
          await DatabaseHelper.instance.getAccounts();

      double received = 0;
      double paid = 0;
      double receivable = 0;
      double payable = 0;

      int customers = 0;
      int contractors = 0;
      int workers = 0;

      for (final account in accounts) {
        final accountId = account['id'] as int;

        final accountType =
            account['type']?.toString().toLowerCase() ?? '';

        if (accountType == 'customer') {
          customers++;
        } else if (accountType == 'contractor') {
          contractors++;
        } else if (accountType == 'worker') {
          workers++;
        }

        // Account-wise outstanding balance.

        final accountBalance =
            await DatabaseHelper.instance.getAccountBalance(
          accountId,
        );

        receivable +=
            _toDouble(accountBalance['receivable']);

        payable +=
            _toDouble(accountBalance['payable']);

        // Actual money received and paid.

        final transactions =
            await DatabaseHelper.instance.getAccountTransactions(
          accountId,
        );

        for (final transaction in transactions) {
          final amount = _toDouble(transaction['amount']);
          final type = transaction['type']?.toString();

          if (type == 'received') {
            received += amount;
          } else if (type == 'paid') {
            paid += amount;
          }
        }
      }

      if (!mounted) return;

      setState(() {
        totalReceived = received;
        totalPaid = paid;
        totalReceivable = receivable;
        totalPayable = payable;

        totalAccounts = accounts.length;
        totalCustomers = customers;
        totalContractors = contractors;
        totalWorkers = workers;

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  String formatMoney(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  double get netCashFlow => totalReceived - totalPaid;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Vyapar Diary',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Dashboard',
            onPressed: loadDashboard,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadDashboard,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Namaste! 👋',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Aaj ka hisaab',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 15,
              ),
            ),

            const SizedBox(height: 20),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (errorMessage != null)
              _errorCard()
            else ...[
              // NET CASH FLOW

              Card(
                color: green,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Colors.white,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Net Cash Flow',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FittedBox(
                        child: Text(
                          formatMoney(netCashFlow),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Total received minus total paid',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // CASH SUMMARY

              const Text(
                'Paison ka hisaab',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      'Paisa Aaya',
                      formatMoney(totalReceived),
                      Icons.arrow_downward,
                      Colors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryCard(
                      'Paisa Diya',
                      formatMoney(totalPaid),
                      Icons.arrow_upward,
                      Colors.red,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // OUTSTANDING BALANCE

              const Text(
                'Baaki Hisaab',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      'Lena Baaki',
                      formatMoney(totalReceivable),
                      Icons.call_received,
                      Colors.orange,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _summaryCard(
                      'Dena Baaki',
                      formatMoney(totalPayable),
                      Icons.call_made,
                      Colors.blue,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              // ACCOUNT OVERVIEW

              const Text(
                'Account Overview',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.people_outline,
                            color: green,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              'Total Accounts',
                              style: TextStyle(fontSize: 15),
                            ),
                          ),
                          Text(
                            '$totalAccounts',
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _accountCountRow(
                        'Customers',
                        totalCustomers,
                        Icons.person_outline,
                      ),
                      const SizedBox(height: 14),
                      _accountCountRow(
                        'Contractors',
                        totalContractors,
                        Icons.business_outlined,
                      ),
                      const SizedBox(height: 14),
                      _accountCountRow(
                        'Workers',
                        totalWorkers,
                        Icons.engineering_outlined,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 22),

              // QUICK ACTIONS

              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Manage your business accounts',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: widget.onOpenAccounts,
                          icon: const Icon(Icons.people_outline),
                          label: const Text('Open Accounts'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 35,
            ),
            const SizedBox(height: 10),
            const Text(
              'Dashboard could not load',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage ?? 'Unknown error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: loadDashboard,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(
    String title,
    String amount,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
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

  Widget _accountCountRow(
    String title,
    int count,
    IconData icon,
  ) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.grey.shade600,
          size: 21,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title)),
        Text(
          '$count',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

// HISTORY SCREEN

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const Color green = Color(0xFF176B55);

  bool isLoading = true;
  String? errorMessage;

  List<Map<String, dynamic>> allTransactions = [];

  String selectedAccountType = 'All';
  String selectedTransactionType = 'All';
  DateTime? selectedDate;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final accounts = await DatabaseHelper.instance.getAccounts();
      final List<Map<String, dynamic>> loadedTransactions = [];

      for (final account in accounts) {
        final accountId = account['id'] as int;
        final transactions = await DatabaseHelper.instance
            .getAccountTransactions(accountId);

        for (final transaction in transactions) {
          loadedTransactions.add({
            ...transaction,
            'account_name': account['name'],
            'account_type': account['type'],
          });
        }
      }

      loadedTransactions.sort((a, b) {
        final dateA = DateTime.tryParse(a['date']?.toString() ?? '') ??
            DateTime(2000);
        final dateB = DateTime.tryParse(b['date']?.toString() ?? '') ??
            DateTime(2000);
        return dateB.compareTo(dateA);
      });

      if (!mounted) return;

      setState(() {
        allTransactions = loadedTransactions;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get filteredTransactions {
    return allTransactions.where((transaction) {
      final accountType =
          transaction['account_type']?.toString().toLowerCase();
      final transactionType =
          transaction['type']?.toString().toLowerCase();

      if (selectedAccountType != 'All' &&
          accountType != selectedAccountType.toLowerCase()) {
        return false;
      }

      if (selectedTransactionType != 'All' &&
          transactionType != selectedTransactionType.toLowerCase()) {
        return false;
      }

      if (selectedDate != null) {
        final date =
            DateTime.tryParse(transaction['date']?.toString() ?? '');

        if (date == null ||
            date.year != selectedDate!.year ||
            date.month != selectedDate!.month ||
            date.day != selectedDate!.day) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  String transactionLabel(String type) {
    switch (type) {
      case 'received':
        return 'Paisa Aaya';
      case 'paid':
        return 'Paisa Diya';
      case 'majdoori':
        return 'Majdoori Jodi';
      default:
        return type;
    }
  }

  IconData transactionIcon(String type) {
    switch (type) {
      case 'received':
        return Icons.arrow_downward;
      case 'paid':
        return Icons.arrow_upward;
      case 'majdoori':
        return Icons.engineering_outlined;
      default:
        return Icons.receipt_long;
    }
  }

  Color transactionColor(String type) {
    switch (type) {
      case 'received':
        return Colors.green;
      case 'paid':
        return Colors.red;
      case 'majdoori':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  String formatDate(String? value) {
    final date = DateTime.tryParse(value ?? '');
    if (date == null) return '-';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  String formatAmount(dynamic value) {
    final amount = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '') ?? 0;
    return '₹${amount.toStringAsFixed(0)}';
  }

  Future<void> chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Widget filterChip(
    String label,
    String selected,
    ValueChanged<String> onSelected,
  ) {
    final isSelected = selected == label;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: green.withOpacity(0.15),
      onSelected: (_) => onSelected(label),
      labelStyle: TextStyle(
        color: isSelected ? green : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget buildTransactionCard(Map<String, dynamic> transaction) {
    final type = transaction['type']?.toString() ?? '';
    final color = transactionColor(type);
    final accountType =
        transaction['account_type']?.toString() ?? '';
    final accountTypeLabel = accountType.isEmpty
        ? 'Account'
        : '${accountType[0].toUpperCase()}${accountType.substring(1)}';

    final note = transaction['note']?.toString().trim() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.12),
              child: Icon(transactionIcon(type), color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction['account_name']?.toString() ??
                        'Unknown Account',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${transactionLabel(type)} • $accountTypeLabel',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      note,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    formatDate(transaction['date']?.toString()),
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatAmount(transaction['amount']),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactions = filteredTransactions;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Transaction History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadHistory,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh History',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadHistory,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'All Transactions',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              '${transactions.length} transactions found',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 18),

            const Text(
              'Account Type',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final type in [
                  'All',
                  'Customer',
                  'Contractor',
                  'Worker',
                ])
                  filterChip(type, selectedAccountType, (value) {
                    setState(() {
                      selectedAccountType = value;
                    });
                  }),
              ],
            ),

            const SizedBox(height: 16),

            const Text(
              'Transaction Type',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final type in [
                  'All',
                  'Received',
                  'Paid',
                  'Majdoori',
                ])
                  filterChip(type, selectedTransactionType, (value) {
                    setState(() {
                      selectedTransactionType = value;
                    });
                  }),
              ],
            ),

            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: chooseDate,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      selectedDate == null
                          ? 'Filter by Date'
                          : formatDate(
                              selectedDate!.toIso8601String(),
                            ),
                    ),
                  ),
                ),
                if (selectedDate != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        selectedDate = null;
                      });
                    },
                    icon: const Icon(Icons.clear),
                    tooltip: 'Clear Date',
                  ),
                ],
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),

            if (isLoading)
              const Padding(
                padding: EdgeInsets.all(35),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 40,
                    ),
                    const SizedBox(height: 10),
                    const Text('Could not load history'),
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: loadHistory,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              )
            else if (transactions.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 45),
                child: Column(
                  children: [
                    Icon(
                      Icons.receipt_long,
                      size: 55,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No Transactions Found',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Transactions will appear here.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
            else
              ...transactions.map(buildTransactionCard),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// SETTINGS SCREEN - PLACEHOLDER

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: const Center(
        child: Text(
          'App settings will appear here.',
        ),
      ),
    );
  }
}
