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