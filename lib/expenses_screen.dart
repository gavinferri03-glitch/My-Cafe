import 'package:flutter/material.dart';
import 'expenses_database.dart';

const Color expenseBackground = Color(0xFF10100F);
const Color expensePanel = Color(0xFF1B1917);
const Color expenseSecondary = Color(0xFF26211D);
const Color expenseCoffee = Color(0xFFB98252);
const Color expenseCream = Color(0xFFE0B88E);
const Color expenseMuted = Color(0xFFAAA19A);

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  List<Map<String, dynamic>> expenses = [];
  bool loading = true;

  final List<String> categories = [
    'Ingredients',
    'Staff Salary',
    'Rent',
    'Electricity',
    'Water',
    'Gas',
    'Maintenance',
    'Packaging',
    'Transportation',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    try {
      final data = await ExpenseDatabase.instance.getExpenses();
      if (!mounted) return;

      setState(() {
        expenses = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  DateTime dateOf(Map<String, dynamic> expense) {
    return DateTime.tryParse(
          expense['expense_date']?.toString() ?? '',
        ) ??
        DateTime.now();
  }

  double get todayTotal {
    final now = DateTime.now();

    return expenses.where((expense) {
      final date = dateOf(expense);
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).fold<double>(
      0,
      (sum, expense) =>
          sum + (expense['amount'] as num).toDouble(),
    );
  }

  double get monthTotal {
    final now = DateTime.now();

    return expenses.where((expense) {
      final date = dateOf(expense);
      return date.year == now.year && date.month == now.month;
    }).fold<double>(
      0,
      (sum, expense) =>
          sum + (expense['amount'] as num).toDouble(),
    );
  }

  String formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> openExpenseForm({
    Map<String, dynamic>? existing,
  }) async {
    final titleController = TextEditingController(
      text: existing?['title']?.toString() ?? '',
    );
    final amountController = TextEditingController(
      text: existing?['amount']?.toString() ?? '',
    );
    final noteController = TextEditingController(
      text: existing?['note']?.toString() ?? '',
    );

    String selectedCategory =
        existing?['category']?.toString() ?? categories.first;

    if (!categories.contains(selectedCategory)) {
      selectedCategory = 'Other';
    }

    DateTime selectedDate = existing == null
        ? DateTime.now()
        : dateOf(existing);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: expensePanel,
              title: Text(
                existing == null ? 'Add Expense' : 'Edit Expense',
                style: const TextStyle(color: expenseCream),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Expense title',
                        hintText: 'e.g. Milk purchase',
                      ),
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      value: selectedCategory,
                      dropdownColor: expensePanel,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                      ),
                      items: categories.map((category) {
                        return DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          updateDialog(() {
                            selectedCategory = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Amount (Rs.)',
                        hintText: '0.00',
                      ),
                    ),
                    const SizedBox(height: 14),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Expense date',
                        style: TextStyle(color: expenseMuted),
                      ),
                      subtitle: Text(
                        formatDate(selectedDate.toIso8601String()),
                        style: const TextStyle(color: expenseCream),
                      ),
                      trailing: const Icon(
                        Icons.calendar_month,
                        color: expenseCoffee,
                      ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                          builder: (context, child) {
                            return Theme(
                              data: ThemeData.dark().copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: expenseCoffee,
                                  surface: expensePanel,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );

                        if (picked != null) {
                          updateDialog(() {
                            selectedDate = picked;
                          });
                        }
                      },
                    ),
                    TextField(
                      controller: noteController,
                      maxLines: 2,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: 'Additional details',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: expenseMuted),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: expenseCoffee,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final amount = double.tryParse(
                      amountController.text.trim(),
                    );

                    if (title.isEmpty || amount == null || amount <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Enter a title and a valid amount.',
                          ),
                        ),
                      );
                      return;
                    }

                    final date =
                        '${selectedDate.year}-'
                        '${selectedDate.month.toString().padLeft(2, '0')}-'
                        '${selectedDate.day.toString().padLeft(2, '0')}';

                    try {
                      if (existing == null) {
                        await ExpenseDatabase.instance.addExpense(
                          title: title,
                          category: selectedCategory,
                          amount: amount,
                          expenseDate: date,
                          note: noteController.text,
                        );
                      } else {
                        await ExpenseDatabase.instance.updateExpense(
                          id: existing['id'] as int,
                          title: title,
                          category: selectedCategory,
                          amount: amount,
                          expenseDate: date,
                          note: noteController.text,
                        );
                      }

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                      await loadExpenses();
                    } catch (e) {
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Could not save expense: $e')),
                      );
                    }
                  },
                  child: const Text('Save Expense'),
                ),
              ],
            );
          },
        );
      },
    );

    titleController.dispose();
    amountController.dispose();
    noteController.dispose();
  }  Future<void> deleteExpense(Map<String, dynamic> expense) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: expensePanel,
        title: const Text(
          'Delete Expense?',
          style: TextStyle(color: expenseCream),
        ),
        content: Text(
          'Delete "${expense['title']}"? This cannot be undone.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: expenseMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ExpenseDatabase.instance.deleteExpense(
        expense['id'] as int,
      );
      await loadExpenses();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: expenseBackground,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openExpenseForm(),
        backgroundColor: expenseCoffee,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: RefreshIndicator(
        color: expenseCoffee,
        onRefresh: loadExpenses,
        child: loading
            ? const Center(
                child: CircularProgressIndicator(
                  color: expenseCoffee,
                ),
              )
            : expenses.isEmpty
                ? buildEmptyState()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      16, 12, 16, 100,
                    ),
                    children: [
                      const Text(
                        'EXPENSE OVERVIEW',
                        style: TextStyle(
                          color: expenseMuted,
                          fontSize: 12,
                          letterSpacing: 1.4,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: summaryCard(
                              'TODAY',
                              todayTotal,
                              Icons.today_outlined,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: summaryCard(
                              'THIS MONTH',
                              monthTotal,
                              Icons.calendar_month_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 26),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'All Expenses',
                            style: TextStyle(
                              color: expenseCream,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${expenses.length} records',
                            style: const TextStyle(
                              color: expenseMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ...expenses.map(buildExpenseCard),
                    ],
                  ),
      ),
    );
  }

  Widget summaryCard(
    String label,
    double amount,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: expensePanel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expenseCoffee.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: expenseCoffee, size: 21),
          const SizedBox(height: 12),
          Text(
            label,
            style: const TextStyle(
              color: expenseMuted,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: expenseCream,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildExpenseCard(Map<String, dynamic> expense) {
    final amount = (expense['amount'] as num).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: expensePanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: expenseCoffee.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: expenseCoffee.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: expenseCoffee,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense['title'].toString(),
                  style: const TextStyle(
                    color: expenseCream,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${expense['category']} • '
                  '${formatDate(expense['expense_date'].toString())}',
                  style: const TextStyle(
                    color: expenseMuted,
                    fontSize: 11,
                  ),
                ),
                if ((expense['note'] ?? '').toString().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    expense['note'].toString(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Rs. ${amount.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            color: expenseSecondary,
            icon: const Icon(
              Icons.more_vert,
              color: expenseMuted,
            ),
            onSelected: (value) {
              if (value == 'edit') {
                openExpenseForm(existing: expense);
              } else if (value == 'delete') {
                deleteExpense(expense);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'edit',
                child: Text('Edit'),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(
                  'Delete',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 100),
        const Icon(
          Icons.account_balance_wallet_outlined,
          color: expenseCoffee,
          size: 65,
        ),
        const SizedBox(height: 18),
        const Text(
          'No expenses recorded',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: expenseCream,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Start recording your cafe expenses '
          'to keep track of your spending.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: expenseMuted,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => openExpenseForm(),
            icon: const Icon(Icons.add),
            label: const Text('Add First Expense'),
            style: ElevatedButton.styleFrom(
              backgroundColor: expenseCoffee,
              foregroundColor: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}