import 'package:flutter/material.dart';
import 'sales_database.dart';
import 'expenses_database.dart';

const Color reportBackground = Color(0xFF10100F);
const Color reportPanel = Color(0xFF1B1917);
const Color reportSecondary = Color(0xFF26211D);
const Color reportCoffee = Color(0xFFB98252);
const Color reportCream = Color(0xFFE0B88E);
const Color reportMuted = Color(0xFFAAA19A);

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String selectedPeriod = 'Daily';
  String selectedReport = 'Profit & Loss';

  bool loading = true;

  List<Map<String, dynamic>> bills = [];
  List<Map<String, dynamic>> expenses = [];

  @override
  void initState() {
    super.initState();
    loadReportData();
  }

  Future<void> loadReportData() async {
    setState(() => loading = true);

    try {
      final billData = await SalesDatabase.instance.getAllBills();
      final expenseData =
          await ExpenseDatabase.instance.getExpenses();

      if (!mounted) return;

      setState(() {
        bills = billData;
        expenses = expenseData;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  DateTime? readDate(dynamic value) {
    return DateTime.tryParse(value?.toString() ?? '');
  }

  DateTime get periodStart {
    final now = DateTime.now();

    if (selectedPeriod == 'Daily') {
      return DateTime(now.year, now.month, now.day);
    }

    if (selectedPeriod == 'Weekly') {
      final today = DateTime(now.year, now.month, now.day);
      return today.subtract(
        Duration(days: today.weekday - 1),
      );
    }

    if (selectedPeriod == 'Monthly') {
      return DateTime(now.year, now.month, 1);
    }

    return DateTime(now.year, 1, 1);
  }

  DateTime get periodEnd {
    final now = DateTime.now();

    if (selectedPeriod == 'Daily') {
      return DateTime(now.year, now.month, now.day + 1);
    }

    if (selectedPeriod == 'Weekly') {
      return periodStart.add(const Duration(days: 7));
    }

    if (selectedPeriod == 'Monthly') {
      return DateTime(now.year, now.month + 1, 1);
    }

    return DateTime(now.year + 1, 1, 1);
  }

  bool isInSelectedPeriod(dynamic value) {
    final date = readDate(value);
    if (date == null) return false;

    return !date.isBefore(periodStart) &&
        date.isBefore(periodEnd);
  }

  List<Map<String, dynamic>> get periodBills {
    return bills.where((bill) {
      return isInSelectedPeriod(bill['created_at']);
    }).toList();
  }

  List<Map<String, dynamic>> get periodExpenses {
    return expenses.where((expense) {
      return isInSelectedPeriod(expense['expense_date']);
    }).toList();
  }

  List<Map<String, dynamic>> get finalizedBills {
    return periodBills.where((bill) {
      final status = bill['payment_status'];
      return status == 'PAID' || status == 'CREDIT';
    }).toList();
  }

  List<Map<String, dynamic>> get creditBills {
    return periodBills.where((bill) {
      return bill['payment_status'] == 'CREDIT';
    }).toList();
  }

  double get totalSales {
    return finalizedBills.fold<double>(
      0,
      (sum, bill) =>
          sum + (bill['total'] as num).toDouble(),
    );
  }

  double get totalExpenses {
    return periodExpenses.fold<double>(
      0,
      (sum, expense) =>
          sum + (expense['amount'] as num).toDouble(),
    );
  }

  double get netResult => totalSales - totalExpenses;

  double get totalCredits {
    return creditBills.fold<double>(
      0,
      (sum, bill) =>
          sum + (bill['total'] as num).toDouble(),
    );
  }

  double get paidSales {
    return finalizedBills
        .where((bill) => bill['payment_status'] == 'PAID')
        .fold<double>(
          0,
          (sum, bill) =>
              sum + (bill['total'] as num).toDouble(),
        );
  }

  String money(double value) {
    return 'Rs. ${value.toStringAsFixed(2)}';
  }

  String dateLabel(dynamic value) {
    final date = readDate(value);
    if (date == null) return '';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
  Widget reportSelector() {
    const reports = [
      'Profit & Loss',
      'Credit Pending',
      'Total Sales',
      'Total Expenses',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: reports.map((report) {
        final selected = selectedReport == report;

        return ChoiceChip(
          label: Text(report),
          selected: selected,
          selectedColor: reportCoffee,
          backgroundColor: reportSecondary,
          labelStyle: TextStyle(
            color: selected ? Colors.black : reportCream,
            fontWeight: FontWeight.w600,
          ),
          onSelected: (_) {
            setState(() => selectedReport = report);
          },
        );
      }).toList(),
    );
  }

  Widget periodSelector() {
    const periods = ['Daily', 'Weekly', 'Monthly', 'Yearly'];

    return Row(
      children: periods.map((period) {
        final selected = selectedPeriod == period;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () {
                setState(() => selectedPeriod = period);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 11),
                decoration: BoxDecoration(
                  color: selected ? reportCoffee : reportSecondary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  period,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? Colors.black : reportCream,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget summaryCard(
    String title,
    String amount, {
    String? subtitle,
    Color? amountColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: reportPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: reportSecondary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: reportMuted,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            amount,
            style: TextStyle(
              color: amountColor ?? reportCream,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                color: reportMuted,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          color: reportCream,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget recordCard({
    required String title,
    required String subtitle,
    required String amount,
    required Color amountColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: reportPanel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: reportCream,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: reportMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: TextStyle(
              color: amountColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget emptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: reportPanel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: reportMuted),
      ),
    );
  }

  Widget buildProfitLossReport() {
    final result = netResult;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        summaryCard(
          'Total Sales',
          money(totalSales),
          subtitle: 'Paid and credit bills combined',
        ),
        const SizedBox(height: 10),
        summaryCard(
          'Total Expenses',
          money(totalExpenses),
          subtitle: '${periodExpenses.length} recorded expenses',
        ),
        const SizedBox(height: 10),
        summaryCard(
          result >= 0 ? 'Operating Surplus' : 'Operating Deficit',
          money(result.abs()),
          subtitle: 'Sales minus recorded expenses',
          amountColor: result >= 0
              ? Colors.greenAccent
              : Colors.redAccent,
        ),
        sectionTitle('Report details'),
        recordCard(
          title: 'Paid Sales',
          subtitle: 'Bills marked as paid',
          amount: money(paidSales),
          amountColor: Colors.greenAccent,
        ),
        recordCard(
          title: 'Credit Sales',
          subtitle: 'Bills marked as credit',
          amount: money(totalCredits),
          amountColor: Colors.orangeAccent,
        ),
      ],
    );
  }

  Widget buildCreditReport() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        summaryCard(
          'Pending Credit',
          money(totalCredits),
          subtitle: '${creditBills.length} credit bills in this period',
          amountColor: Colors.orangeAccent,
        ),
        sectionTitle('Credit bill records'),
        if (creditBills.isEmpty)
          emptyMessage('No credit bills found for this period.')
        else
          ...creditBills.map((bill) {
            final customer =
                (bill['customer_name'] ?? '').toString().trim();
            final billNumber =
                (bill['bill_number'] ?? bill['id']).toString();

            return recordCard(
              title: customer.isEmpty ? 'Customer not specified' : customer,
              subtitle:
                  'Bill #$billNumber  •  ${dateLabel(bill['created_at'])}',
              amount: money((bill['total'] as num).toDouble()),
              amountColor: Colors.orangeAccent,
            );
          }),
      ],
    );
  }

  Widget buildSalesReport() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        summaryCard(
          'Total Sales',
          money(totalSales),
          subtitle: '${finalizedBills.length} finalized bills',
          amountColor: Colors.greenAccent,
        ),
        const SizedBox(height: 10),
        summaryCard(
          'Paid Sales',
          money(paidSales),
          amountColor: Colors.greenAccent,
        ),
        const SizedBox(height: 10),
        summaryCard(
          'Credit Sales',
          money(totalCredits),
          amountColor: Colors.orangeAccent,
        ),
        sectionTitle('Sales records'),
        if (finalizedBills.isEmpty)
          emptyMessage('No finalized sales found for this period.')
        else
          ...finalizedBills.map((bill) {
            final customer =
                (bill['customer_name'] ?? '').toString().trim();
            final billNumber =
                (bill['bill_number'] ?? bill['id']).toString();
            final isPaid = bill['payment_status'] == 'PAID';

            return recordCard(
              title: customer.isEmpty ? 'Customer not specified' : customer,
              subtitle:
                  'Bill #$billNumber  •  ${isPaid ? 'PAID' : 'CREDIT'}  •  ${dateLabel(bill['created_at'])}',
              amount: money((bill['total'] as num).toDouble()),
              amountColor:
                  isPaid ? Colors.greenAccent : Colors.orangeAccent,
            );
          }),
      ],
    );
  }

  Widget buildExpensesReport() {
    final Map<String, double> categoryTotals = {};

    for (final expense in periodExpenses) {
      final category =
          (expense['category'] ?? 'Other').toString();

      categoryTotals[category] =
          (categoryTotals[category] ?? 0) +
          (expense['amount'] as num).toDouble();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        summaryCard(
          'Total Expenses',
          money(totalExpenses),
          subtitle: '${periodExpenses.length} expense records',
          amountColor: Colors.orangeAccent,
        ),
        sectionTitle('Expenses by category'),
        if (categoryTotals.isEmpty)
          emptyMessage('No expenses recorded for this period.')
        else
          ...categoryTotals.entries.map((entry) {
            return recordCard(
              title: entry.key,
              subtitle: 'Category total',
              amount: money(entry.value),
              amountColor: Colors.orangeAccent,
            );
          }),
        sectionTitle('Expense records'),
        if (periodExpenses.isEmpty)
          emptyMessage('No expense records found for this period.')
        else
          ...periodExpenses.map((expense) {
            final title =
                (expense['title'] ?? 'Expense').toString();
            final category =
                (expense['category'] ?? 'Other').toString();
            final note = (expense['note'] ?? '').toString();
            final date = dateLabel(expense['expense_date']);

            return recordCard(
              title: title,
              subtitle: '$category  •  $date${note.isEmpty ? '' : '  •  $note'}',
              amount: money((expense['amount'] as num).toDouble()),
              amountColor: Colors.orangeAccent,
            );
          }),
      ],
    );
  }

  Widget buildSelectedReport() {
    switch (selectedReport) {
      case 'Credit Pending':
        return buildCreditReport();
      case 'Total Sales':
        return buildSalesReport();
      case 'Total Expenses':
        return buildExpensesReport();
      default:
        return buildProfitLossReport();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: reportBackground,
      appBar: AppBar(
        backgroundColor: reportBackground,
        foregroundColor: reportCream,
        elevation: 0,
        title: const Text(
          'Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadReportData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh reports',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadReportData,
        color: reportCoffee,
        backgroundColor: reportPanel,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'REPORT PERIOD',
              style: TextStyle(
                color: reportMuted,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            periodSelector(),
            const SizedBox(height: 22),
            const Text(
              'REPORT TYPE',
              style: TextStyle(
                color: reportMuted,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            reportSelector(),
            const SizedBox(height: 20),
            Text(
              '$selectedPeriod ${selectedReport.toLowerCase()}',
              style: const TextStyle(
                color: reportCream,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            if (loading)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: CircularProgressIndicator(
                    color: reportCoffee,
                  ),
                ),
              )
            else
              buildSelectedReport(),
            const SizedBox(height: 30),
            const Text(
              'Note: Sales include finalized PAID and CREDIT bills. Draft bills are excluded. Profit & Loss here means sales minus recorded expenses; item costs and stock costs are not included.',
              style: TextStyle(
                color: reportMuted,
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
