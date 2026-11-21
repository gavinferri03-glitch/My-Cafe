
import 'package:flutter/material.dart';
import 'sales_database.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() =>
      _MenuManagementScreenState();
}

class _MenuManagementScreenState
    extends State<MenuManagementScreen> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadItems();
  }

  Future<void> loadItems() async {
    final result = await SalesDatabase.instance.getMenuItems(
      activeOnly: false,
    );

    if (!mounted) return;

    setState(() {
      items = result;
      loading = false;
    });
  }

  Future<void> showItemDialog({
    Map<String, dynamic>? item,
  }) async {
    final nameController = TextEditingController(
      text: item?['item_name']?.toString() ?? '',
    );

    final priceController = TextEditingController(
      text: item?['selling_price']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF26211D),
        title: Text(
          item == null ? 'Add Menu Item' : 'Edit Menu Item',
          style: const TextStyle(color: Color(0xFFE0B88E)),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Item Name',
                  hintText: 'Enter item name',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Item name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Selling Price (Rs.)',
                  hintText: 'Enter selling price',
                ),
                validator: (value) {
                  final price = double.tryParse(value ?? '');
                  if (price == null || price <= 0) {
                    return 'Enter a valid price';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;

              final name = nameController.text.trim();
              final price = double.parse(priceController.text);

              if (item == null) {
                await SalesDatabase.instance.addMenuItem(
                  itemName: name,
                  sellingPrice: price,
                );
              } else {
                await SalesDatabase.instance.updateMenuItem(
                  itemId: item['id'] as int,
                  itemName: name,
                  sellingPrice: price,
                );
              }

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );

    nameController.dispose();
    priceController.dispose();

    if (saved == true) {
      await loadItems();
    }
  }

  Future<void> toggleItem(Map<String, dynamic> item) async {
    final active = item['is_active'] == 1;

    await SalesDatabase.instance.setMenuItemActive(
      itemId: item['id'] as int,
      active: !active,
    );

    await loadItems();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (items.isEmpty)
          const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.restaurant_menu,
                  size: 55,
                  color: Color(0xFFB98252),
                ),
                SizedBox(height: 14),
                Text(
                  'No menu items yet',
                  style: TextStyle(
                    color: Color(0xFFE0B88E),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Add your first menu item.',
                  style: TextStyle(color: Color(0xFFAAA19A)),
                ),
              ],
            ),
          )
        else
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final active = item['is_active'] == 1;

              return Container(
                margin: const EdgeInsets.only(bottom: 11),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B1917),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: const Color(0xFFB98252).withValues(
                      alpha: 0.2,
                    ),
                  ),
                ),
                child: ListTile(
                  title: Text(
                    item['item_name'].toString(),
                    style: TextStyle(
                      color: active
                          ? const Color(0xFFE0B88E)
                          : const Color(0xFFAAA19A),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Rs. ${item['selling_price']}',
                    style: const TextStyle(
                      color: Color(0xFFAAA19A),
                    ),
                  ),
                  trailing: PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      color: Color(0xFFB98252),
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        showItemDialog(item: item);
                      } else if (value == 'toggle') {
                        toggleItem(item);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          active ? 'Deactivate' : 'Activate',
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        Positioned(
          right: 18,
          bottom: 18,
          child: FloatingActionButton.extended(
            backgroundColor: const Color(0xFFB98252),
            foregroundColor: Colors.white,
            onPressed: () => showItemDialog(),
            icon: const Icon(Icons.add),
            label: const Text('ADD ITEM'),
          ),
        ),
      ],
    );
  }
}
