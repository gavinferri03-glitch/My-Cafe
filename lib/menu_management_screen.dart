
import 'package:flutter/material.dart';
import 'sales_database.dart';

const Color menuBackground = Color(0xFF10100F);
const Color menuPanel = Color(0xFF1B1917);
const Color menuSecondary = Color(0xFF26211D);
const Color menuCoffee = Color(0xFFB98252);
const Color menuCream = Color(0xFFE0B88E);
const Color menuMuted = Color(0xFFAAA19A);

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() =>
      _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen> {
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> items = [];
  Map<String, dynamic>? selectedCategory;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    setState(() => loading = true);
    final result = await SalesDatabase.instance.getCategories();
    if (!mounted) return;
    setState(() {
      categories = result;
      loading = false;
    });
  }

  Future<void> openCategory(Map<String, dynamic> category) async {
    setState(() {
      selectedCategory = category;
      loading = true;
    });
    final result = await SalesDatabase.instance.getMenuItems(
      activeOnly: false,
      categoryId: category['id'] as int,
    );
    if (!mounted) return;
    setState(() {
      items = result;
      loading = false;
    });
  }

  Future<void> showCategoryDialog({Map<String, dynamic>? category}) async {
    final controller = TextEditingController(
      text: category?['category_name']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: menuSecondary,
        title: Text(
          category == null ? 'Add Category' : 'Rename Category',
          style: const TextStyle(color: menuCream),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Category Name',
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty
                    ? 'Enter a category name'
                    : null,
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
              try {
                if (category == null) {
                  await SalesDatabase.instance.addCategory(
                    controller.text.trim(),
                  );
                } else {
                  await SalesDatabase.instance.updateCategory(
                    categoryId: category['id'] as int,
                    categoryName: controller.text.trim(),
                  );
                }
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              } catch (_) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('That category may already exist.'),
                    ),
                  );
                }
              }
            },
            child: const Text('SAVE'),
          ),
        ],
      ),
    );

    controller.dispose();
    if (saved == true) await loadCategories();
  }

  Future<void> deleteCategory(Map<String, dynamic> category) async {
    final name = category['category_name'].toString();

    if (name.toLowerCase() == 'uncategorized') {
      showMessage('The Uncategorized category cannot be deleted.');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: menuSecondary,
        title: const Text(
          'Delete Category?',
          style: TextStyle(color: menuCream),
        ),
        content: Text(
          'Items in "$name" will be moved to Uncategorized.',
          style: const TextStyle(color: menuMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await SalesDatabase.instance.deleteCategory(
      category['id'] as int,
    );
    await loadCategories();
    showMessage('Category deleted. Its items were preserved.');
  }

  Future<void> showItemDialog({Map<String, dynamic>? item}) async {
    final nameController = TextEditingController(
      text: item?['item_name']?.toString() ?? '',
    );
    final priceController = TextEditingController(
      text: item?['selling_price']?.toString() ?? '',
    );

    int? categoryId =
        (item?['category_id'] ?? selectedCategory?['id']) as int?;

    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          backgroundColor: menuSecondary,
          title: Text(
            item == null ? 'Add Menu Item' : 'Edit Menu Item',
            style: const TextStyle(color: menuCream),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Item Name',
                    ),
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? 'Item name is required'
                            : null,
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
                    ),
                    validator: (value) {
                      final price = double.tryParse(value ?? '');
                      if (price == null || price <= 0) {
                        return 'Enter a valid price';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<int>(
                    value: categoryId,
                    isExpanded: true,
                    dropdownColor: menuSecondary,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                    ),
                    items: categories.map((category) {
                      return DropdownMenuItem<int>(
                        value: category['id'] as int,
                        child: Text(
                          category['category_name'].toString(),
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      dialogSetState(() => categoryId = value);
                    },
                    validator: (value) =>
                        value == null ? 'Select a category' : null,
                  ),
                ],
              ),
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
                try {
                  if (item == null) {
                    await SalesDatabase.instance.addMenuItem(
                      itemName: nameController.text.trim(),
                      sellingPrice: double.parse(priceController.text),
                      categoryId: categoryId,
                    );
                  } else {
                    await SalesDatabase.instance.updateMenuItem(
                      itemId: item['id'] as int,
                      itemName: nameController.text.trim(),
                      sellingPrice: double.parse(priceController.text),
                      categoryId: categoryId,
                    );
                  }
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext, true);
                  }
                } catch (_) {
                  if (dialogContext.mounted) {
                    ScaffoldMessenger.of(dialogContext).showSnackBar(
                      const SnackBar(
                        content: Text('Unable to save. Check the details.'),
                      ),
                    );
                  }
                }
              },
              child: const Text('SAVE'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    priceController.dispose();

    if (saved == true && selectedCategory != null) {
      await openCategory(selectedCategory!);
    }
  }

  Future<void> toggleItem(Map<String, dynamic> item) async {
    await SalesDatabase.instance.setMenuItemActive(
      itemId: item['id'] as int,
      active: item['is_active'] != 1,
    );

    if (selectedCategory != null) {
      await openCategory(selectedCategory!);
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: menuSecondary,
      ),
    );
  }

  Widget categoryCard(Map<String, dynamic> category) {
    final name = category['category_name'].toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      decoration: BoxDecoration(
        color: menuPanel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: menuCoffee.withValues(alpha: 0.22),
        ),
      ),
      child: ListTile(
        onTap: () => openCategory(category),
        leading: const CircleAvatar(
          backgroundColor: menuSecondary,
          child: Icon(Icons.restaurant_menu, color: menuCoffee),
        ),
        title: Text(
          name,
          style: const TextStyle(
            color: menuCream,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: const Text(
          'Tap to view menu items',
          style: TextStyle(color: menuMuted, fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: menuCoffee),
              onSelected: (value) {
                if (value == 'rename') {
                  showCategoryDialog(category: category);
                } else if (value == 'delete') {
                  deleteCategory(category);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: Text('Rename'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete'),
                ),
              ],
            ),
            const Icon(Icons.chevron_right, color: menuCream),
          ],
        ),
      ),
    );
  }

  Widget itemCard(Map<String, dynamic> item) {
    final active = item['is_active'] == 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: menuPanel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: menuCoffee.withValues(alpha: 0.2),
        ),
      ),
      child: ListTile(
        title: Text(
          item['item_name'].toString(),
          style: TextStyle(
            color: active ? menuCream : menuMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'Rs. ${item['selling_price']}',
          style: const TextStyle(color: menuMuted),
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert, color: menuCoffee),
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
              child: Text(active ? 'Deactivate' : 'Activate'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final inCategory = selectedCategory != null;

    return Scaffold(
      backgroundColor: menuBackground,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Row(
              children: [
                if (inCategory)
                  IconButton(
                    onPressed: () {
                      setState(() {
                        selectedCategory = null;
                        items = [];
                      });
                    },
                    icon: const Icon(
                      Icons.arrow_back,
                      color: menuCream,
                    ),
                  ),
                Expanded(
                  child: Text(
                    inCategory
                        ? selectedCategory!['category_name'].toString()
                        : 'MENU CATEGORIES',
                    style: const TextStyle(
                      color: menuCream,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                if (inCategory)
                  Text(
                    '${items.length} items',
                    style: const TextStyle(color: menuMuted),
                  ),
              ],
            ),
          ),
          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: menuCoffee,
                    ),
                  )
                : inCategory
                    ? items.isEmpty
                        ? const Center(
                            child: Text(
                              'No items in this category yet.',
                              style: TextStyle(color: menuMuted),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              16, 4, 16, 90,
                            ),
                            itemCount: items.length,
                            itemBuilder: (context, index) =>
                                itemCard(items[index]),
                          )
                    : categories.isEmpty
                        ? const Center(
                            child: Text(
                              'No categories yet. Add your first category.',
                              style: TextStyle(color: menuMuted),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              16, 4, 16, 90,
                            ),
                            itemCount: categories.length,
                            itemBuilder: (context, index) =>
                                categoryCard(categories[index]),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: menuCoffee,
        foregroundColor: Colors.white,
        onPressed: inCategory
            ? () => showItemDialog()
            : () => showCategoryDialog(),
        icon: const Icon(Icons.add),
        label: Text(inCategory ? 'ADD ITEM' : 'ADD CATEGORY'),
      ),
    );
  }
}
