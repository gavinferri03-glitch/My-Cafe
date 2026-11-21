
import 'package:flutter/material.dart';
import 'sales_database.dart';
import 'create_sale_screen.dart';

const Color salesBackground = Color(0xFF10100F);
const Color salesPanel = Color(0xFF1B1917);
const Color salesSecondary = Color(0xFF26211D);
const Color salesCoffee = Color(0xFFB98252);
const Color salesCream = Color(0xFFE0B88E);
const Color salesMuted = Color(0xFFAAA19A);

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Map<String, dynamic>> bills = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadBills();
  }

  Future<void> loadBills() async {
    final result = await SalesDatabase.instance.getAllBills();

    if (!mounted) return;

    setState(() {
      bills = result;
      loading = false;
    });
  }

  double get paidTotal {
    return bills
        .where((bill) => bill['payment_status'] == 'PAID')
        .fold<double>(
          0,
          (sum, bill) => sum + (bill['total'] as num).toDouble(),
        );
  }

  double get creditTotal {
    return bills
        .where((bill) => bill['payment_status'] == 'CREDIT')
        .fold<double>(
          0,
          (sum, bill) => sum + (bill['total'] as num).toDouble(),
        );
  }

  double get pendingTotal {
    return bills
        .where((bill) => bill['payment_status'] == null)
        .fold<double>(
          0,
          (sum, bill) => sum + (bill['total'] as num).toDouble(),
        );
  }

  Future<void> createNewSale() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateSaleScreen(),
      ),
    );

    if (result == true) {
      await loadBills();
    }
  }

  Future<void> editSale(Map<String, dynamic> bill) async {
    if (bill['payment_status'] != null) {
      showMessage('This bill is locked and cannot be edited.');
      return;
    }

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateSaleScreen(
          bill: bill,
        ),
      ),
    );

    if (result == true) {
      await loadBills();
    }
  }

  Future<void> choosePaymentStatus(
    Map<String, dynamic> bill,
  ) async {
    if (bill['payment_status'] != null) {
      showMessage('This bill has already been finalized.');
      return;
    }

    final selectedStatus = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: salesSecondary,
        title: const Text(
          'Finalize Bill',
          style: TextStyle(color: salesCream),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bill['bill_number'].toString(),
              style: const TextStyle(
                color: salesMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Rs. ${(bill['total'] as num).toStringAsFixed(2)}',
              style: const TextStyle(
                color: salesCream,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Select the payment status. This action cannot be undone, and the bill will become locked.',
              style: TextStyle(color: salesMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('CANCEL'),
          ),
          OutlinedButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              'CREDIT',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: salesCream,
              side: const BorderSide(color: salesCoffee),
            ),
            child: const Text('CREDIT'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              'PAID',
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF286344),
              foregroundColor: Colors.white,
            ),
            child: const Text('PAID'),
          ),
        ],
      ),
    );

    if (selectedStatus == null) return;

    try {
      await SalesDatabase.instance.finalizeBill(
        billId: bill['id'] as int,
        status: selectedStatus,
      );

      await loadBills();

      if (!mounted) return;

      showMessage(
        'Bill finalized as $selectedStatus. It is now locked.',
      );
    } catch (e) {
      if (!mounted) return;
      showMessage('Unable to finalize this bill.');
      await loadBills();
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: salesSecondary,
      ),
    );
  }

  String formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return '';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/$year • $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: salesCoffee,
      onRefresh: loadBills,
      child: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: salesCoffee,
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: createNewSale,
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'CREATE NEW SALE',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: salesCoffee,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                const Text(
                  'SALES SUMMARY',
                  style: TextStyle(
                    color: salesCream,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: summaryCard(
                        'TOTAL PAID',
                        paidTotal,
                        const Color(0xFF286344),
                        Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: summaryCard(
                        'TOTAL CREDIT',
                        creditTotal,
                        const Color(0xFF5B4028),
                        Icons.account_balance_wallet_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                summaryCard(
                  'PENDING BILLS',
                  pendingTotal,
                  salesSecondary,
                  Icons.pending_actions,
                ),

                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SALES LIST',
                      style: TextStyle(
                        color: salesCream,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      '${bills.length} bills',
                      style: const TextStyle(color: salesMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                if (bills.isEmpty)
                  emptySales()
                else
                  ...bills.map(buildBillCard),

                const SizedBox(height: 30),
              ],
            ),
    );
  }

  Widget summaryCard(
    String title,
    double amount,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70, size: 21),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget emptySales() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 38,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: salesPanel,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: salesCoffee,
            size: 45,
          ),
          SizedBox(height: 13),
          Text(
            'No sales recorded yet',
            style: TextStyle(
              color: salesCream,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Create your first sale to see it here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: salesMuted),
          ),
        ],
      ),
    );
  }

  Widget buildBillCard(Map<String, dynamic> bill) {
    final status = bill['payment_status']?.toString();
    final locked = status != null;

    final items = bill['items'] as List<dynamic>? ?? [];

    final Color statusColor = status == 'PAID'
        ? const Color(0xFF4CAF75)
        : status == 'CREDIT'
            ? const Color(0xFFE0A15C)
            : salesCoffee;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: salesPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: salesCoffee.withValues(alpha: 0.22),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (locked) {
            showBillDetails(bill);
          } else {
            editSale(bill);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bill['bill_number'].toString(),
                      style: const TextStyle(
                        color: salesCream,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status ?? 'PENDING',
                      style: TextStyle(
                        color: status == null
                            ? salesCream
                            : statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                bill['customer_name'].toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${items.length} item rows • ${formatDate(bill['created_at'])}',
                style: const TextStyle(
                  color: salesMuted,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Rs. ${(bill['total'] as num).toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: salesCream,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (!locked)
                    OutlinedButton(
                      onPressed: () => choosePaymentStatus(bill),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: salesCream,
                        side: const BorderSide(color: salesCoffee),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'SET PAYMENT',
                        style: TextStyle(fontSize: 10),
                      ),
                    )
                  else
                    const Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          color: salesMuted,
                          size: 15,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'LOCKED',
                          style: TextStyle(
                            color: salesMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              if (!locked)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Tap bill to edit • Set payment to lock',
                    style: TextStyle(
                      color: salesMuted,
                      fontSize: 10,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> showBillDetails(
    Map<String, dynamic> bill,
  ) async {
    final items = bill['items'] as List<dynamic>? ?? [];

    await showModalBottomSheet(
      context: context,
      backgroundColor: salesSecondary,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'BILL DETAILS',
                      style: TextStyle(
                        color: salesCream,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close,
                        color: salesMuted,
                      ),
                    ),
                  ],
                ),
                const Divider(color: salesMuted),
                detailLine(
                  'Bill Number',
                  bill['bill_number'].toString(),
                ),
                detailLine(
                  'Customer',
                  bill['customer_name'].toString(),
                ),
                detailLine(
                  'Date',
                  formatDate(bill['created_at']),
                ),
                detailLine(
                  'Payment Status',
                  bill['payment_status'].toString(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'ITEMS',
                  style: TextStyle(
                    color: salesCream,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...items.map((item) {
                  final quantity =
                      (item['quantity'] as num).toDouble();

                  final price =
                      (item['unit_price'] as num).toDouble();

                  final lineTotal =
                      (item['line_total'] as num).toDouble();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['item_name'].toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                '${quantity.toStringAsFixed(2)} × Rs. ${price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: salesMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                          ),
                        const SizedBox(width: 12),
                        Text(
                          'Rs. ${lineTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: salesCream,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(color: salesMuted),
                const SizedBox(height: 10),
                detailLine(
                  'TOTAL',
                  'Rs. ${(bill['total'] as num).toStringAsFixed(2)}',
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget detailLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: salesMuted),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: salesCream,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}