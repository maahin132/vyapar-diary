
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'account_details_screen.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<Map<String, dynamic>> accounts = [];
  bool isLoading = true;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();

  String selectedType = 'customer';

  static const Color primaryColor = Color(0xFF176B55);

  @override
  void initState() {
    super.initState();
    loadAccounts();
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  Future<void> loadAccounts() async {
    try {
      final data = await DatabaseHelper.instance.getAccounts();

      if (!mounted) return;

      setState(() {
        accounts = data;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load accounts: $e')),
      );
    }
  }

  Future<void> addAccount() async {
    nameController.clear();
    phoneController.clear();
    selectedType = 'customer';

    final formKey = GlobalKey<FormState>();

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Add New Account'),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Name *',
                          hintText: 'Enter name',
                          prefixIcon: Icon(Icons.person_outline),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        value: selectedType,
                        decoration: const InputDecoration(
                          labelText: 'Account Type',
                          prefixIcon: Icon(Icons.category_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'customer',
                            child: Text('Customer'),
                          ),
                          DropdownMenuItem(
                            value: 'contractor',
                            child: Text('Contractor'),
                          ),
                          DropdownMenuItem(
                            value: 'worker',
                            child: Text('Worker'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setDialogState(() {
                              selectedType = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number (Optional)',
                          prefixIcon: Icon(Icons.phone_outlined),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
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
                  child: const Text('Save Account'),
                ),
              ],
            );
          },
        );
      },
    );

    if (shouldSave != true) return;

    try {
      await DatabaseHelper.instance.insertAccount(
        name: nameController.text.trim(),
        type: selectedType,
        phone: phoneController.text.trim().isEmpty
            ? null
            : phoneController.text.trim(),
      );

      await loadAccounts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Account saved successfully!'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save account: $e')),
      );
    }
  }

  IconData getAccountIcon(String type) {
    switch (type) {
      case 'worker':
        return Icons.engineering_outlined;
      case 'contractor':
        return Icons.business_outlined;
      default:
        return Icons.person_outline;
    }
  }

  String formatType(String type) {
    if (type.isEmpty) return 'Account';
    return type[0].toUpperCase() + type.substring(1);
  }

  void openAccountDetails(Map<String, dynamic> account) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AccountDetailsScreen(
          accountId: account['id'] as int,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Accounts',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : accounts.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 70,
                        color: primaryColor,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'No Accounts Yet',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Add your first customer or worker account.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: accounts.length,
                  itemBuilder: (context, index) {
                    final account = accounts[index];
                    final type = account['type'] as String;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        onTap: () => openAccountDetails(account),

                        leading: CircleAvatar(
                          backgroundColor:
                              primaryColor.withValues(alpha: 0.12),
                          child: Icon(
                            getAccountIcon(type),
                            color: primaryColor,
                          ),
                        ),

                        title: Text(
                          account['name'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        subtitle: Text(
                          account['phone']?.toString().isNotEmpty == true
                              ? '${formatType(type)} • ${account['phone']}'
                              : formatType(type),
                        ),

                        trailing: const Icon(
                          Icons.chevron_right,
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addAccount,
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Account'),
      ),
    );
  }
}
