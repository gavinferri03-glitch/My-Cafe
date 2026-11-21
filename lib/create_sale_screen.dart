
import 'package:flutter/material.dart';
import 'sales_database.dart';
import 'menu_item_picker.dart';

const Color saleBackground = Color(0xFF10100F);
const Color salePanel = Color(0xFF1B1917);
const Color saleSecondary = Color(0xFF26211D);
const Color saleCoffee = Color(0xFFB98252);
const Color saleCream = Color(0xFFE0B88E);
const Color saleMuted = Color(0xFFAAA19A);

class CreateSaleScreen extends StatefulWidget {
  const CreateSaleScreen({
    super.key,
    this.bill,
  });

  final Map<String, dynamic>? bill;

  @override
  State<CreateSaleScreen> createState() => _CreateSaleScreenState();
}

class _CreateSaleScreenState extends State<CreateSaleScreen> {
  final customerController = TextEditingController();

  List<Map<String, dynamic>> menuItems = [];
  final List<_SaleLine> lines = [];

  bool loading = true;
  bool saving = false;

  bool get isEditing => widget.bill != null;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      customerController.text =
          widget.bill!['customer_name']?.toString() ?? '';
    }

    loadMenuItems();
  }

  Future<void> loadMenuItems() async {
    final result = await SalesDatabase.instance.getMenuItems();

    if (!mounted) return;

    menuItems = List<Map<String, dynamic>>.from(result);

    if (isEditing) {
      final oldItems =
          widget.bill!['items'] as List<dynamic>? ?? [];

      for (int i = 0; i < oldItems.length; i++) {
        final oldItem =
            Map<String, dynamic>.from(oldItems[i] as Map);

        final name = oldItem['item_name'].toString();

        final existing = menuItems.where(
          (item) => item['item_name'].toString() == name,
        );

        int? menuId;

        if (existing.isNotEmpty) {
          menuId = existing.first['id'] as int;
        } else {
          menuId = -(i + 1);

          menuItems.add({
            'id': menuId,
            'item_name': name,
            'selling_price': oldItem['unit_price'],
          });
        }

        lines.add(
          _SaleLine(
            menuId: menuId,
            quantity: oldItem['quantity'].toString(),
            price: oldItem['unit_price'].toString(),
          ),
        );
      }
    }

    if (lines.isEmpty) {
      lines.add(_SaleLine());
    }

    setState(() {
      loading = false;
    });
  }

  double get total {
    double result = 0;

    for (final line in lines) {
      final quantity =
          double.tryParse(line.quantityController.text) ?? 0;
      final price =
          double.tryParse(line.priceController.text) ?? 0;

      result += quantity * price;
    }

    return result;
  }

  void refreshTotal() {
    setState(() {});
  }

  void addLine() {
    setState(() {
      lines.add(_SaleLine());
    });
  }

  void removeLine(int index) {
    if (lines.length == 1) return;

    setState(() {
      lines[index].dispose();
      lines.removeAt(index);
    });
  }

  Future<void> selectItem(_SaleLine line) async {
    final selected = await showMenuItemPicker(context);

    if (selected == null || !mounted) return;

    setState(() {
      line.menuId = selected['id'] as int;
      line.priceController.text =
          selected['selling_price'].toString();

      final exists = menuItems.any(
        (item) => item['id'] == line.menuId,
      );

      if (!exists) {
        menuItems.add(selected);
      }
    });
  }

  Future<void> saveSale() async {
    if (saving) return;

    final customerName = customerController.text.trim();

    if (customerName.isEmpty) {
      showMessage('Please enter the customer name.');
      return;
    }

    final saleItems = <Map<String, dynamic>>[];

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      final selectedId = line.menuId;

      if (selectedId == null) {
        showMessage('Please select an item in row ${i + 1}.');
        return;
      }

      final selectedItems = menuItems.where(
        (item) => item['id'] == selectedId,
      );

      if (selectedItems.isEmpty) {
        showMessage('Please select a valid menu item.');
        return;
      }

      final quantity =
          double.tryParse(line.quantityController.text);
      final price =
          double.tryParse(line.priceController.text);

      if (quantity == null || quantity <= 0) {
        showMessage('Enter a valid quantity in row ${i + 1}.');
        return;
      }

      if (price == null || price <= 0) {
        showMessage('Enter a valid price in row ${i + 1}.');
        return;
      }

      saleItems.add({
        'itemName': selectedItems.first['item_name'].toString(),
        'quantity': quantity,
        'unitPrice': price,
      });
    }

    setState(() {
      saving = true;
    });

    try {
      if (isEditing) {
        await SalesDatabase.instance.updatePendingBill(
          billId: widget.bill!['id'] as int,
          customerName: customerName,
          items: saleItems,
        );
      } else {
        await SalesDatabase.instance.createBill(
          customerName: customerName,
          items: saleItems,
        );
      }

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      showMessage(
        e is StateError
            ? e.message
            : 'Unable to save this sale.',
      );
    } finally {
      if (mounted) {
        setState(() {
          saving = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: saleSecondary,
      ),
    );
  }

  InputDecoration decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: saleMuted),
      filled: true,
      fillColor: salePanel,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(11),
        borderSide: BorderSide(
          color: saleCoffee.withValues(alpha: 0.2),
        ),
      ),
    );
  }

  @override
  void dispose() {
    customerController.dispose();

    for (final line in lines) {
      line.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: saleBackground,
      appBar: AppBar(
        backgroundColor: saleBackground,
        title: Text(
          isEditing ? 'Edit Sale' : 'Create New Sale',
          style: const TextStyle(color: saleCream),
        ),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(
                color: saleCoffee,
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'CUSTOMER DETAILS',
                          style: TextStyle(
                            color: saleCream,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: customerController,
                          style: const TextStyle(color: Colors.white),
                          decoration: decoration('Customer Name'),
                        ),
                        const SizedBox(height: 26),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'SALE ITEMS',
                              style: TextStyle(
                                color: saleCream,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                              ),
                            ),
                            Text(
                              '${lines.length} item rows',
                              style: const TextStyle(color: saleMuted),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ...List.generate(
                          lines.length,
                          (index) => buildItemRow(index),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: addLine,
                            icon: const Icon(Icons.add),
                            label: const Text('ADD MORE ITEMS'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: saleCream,
                              side: const BorderSide(
                                color: saleCoffee,
                              ),
                              padding: const EdgeInsets.all(15),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: saleSecondary,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: saleCoffee.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'TOTAL AMOUNT',
                                style: TextStyle(
                                  color: saleCream,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1,
                                ),
                              ),
                              Text(
                                'Rs. ${total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: saleCream,
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    color: salePanel,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: saving ? null : saveSale,
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        saving
                            ? 'SAVING...'
                            : isEditing
                                ? 'UPDATE SALE'
                                : 'SAVE SALE',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: saleCoffee,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget buildItemRow(int index) {
    final line = lines[index];

    String selectedName = 'Select menu item';

    final selectedItems = menuItems.where(
      (item) => item['id'] == line.menuId,
    );

    if (selectedItems.isNotEmpty) {
      selectedName = selectedItems.first['item_name'].toString();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: salePanel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: saleCoffee.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ITEM ${index + 1}',
                style: const TextStyle(
                  color: saleCream,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (lines.length > 1)
                IconButton(
                  onPressed: () => removeLine(index),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                ),
            ],
          ),
          InkWell(
            onTap: () => selectItem(line),
            borderRadius: BorderRadius.circular(11),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 17,
              ),
              decoration: BoxDecoration(
                color: salePanel,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: saleCoffee.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.restaurant_menu,
                    color: saleCoffee,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      selectedName,
                      style: TextStyle(
                        color: line.menuId == null
                            ? saleMuted
                            : saleCream,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_drop_down,
                    color: saleCream,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: line.quantityController,
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(color: Colors.white),
                  decoration: decoration('Quantity'),
                  onChanged: (_) => refreshTotal(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: line.priceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(color: Colors.white),
                  decoration: decoration('Price (Rs.)'),
                  onChanged: (_) => refreshTotal(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Subtotal: Rs. ${lineSubtotal(line).toStringAsFixed(2)}',
              style: const TextStyle(
                color: saleCream,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double lineSubtotal(_SaleLine line) {
    final quantity =
        double.tryParse(line.quantityController.text) ?? 0;
    final price =
        double.tryParse(line.priceController.text) ?? 0;

    return quantity * price;
  }
}

class _SaleLine {
  _SaleLine({
    this.menuId,
    String quantity = '1',
    String price = '',
  })  : quantityController = TextEditingController(text: quantity),
        priceController = TextEditingController(text: price);

  int? menuId;

  final TextEditingController quantityController;
  final TextEditingController priceController;

  void dispose() {
    quantityController.dispose();
    priceController.dispose();
  }
}
