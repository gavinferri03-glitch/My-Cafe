
import 'package:flutter/material.dart';
import 'sales_database.dart';

const Color pickerBackground = Color(0xFF10100F);
const Color pickerPanel = Color(0xFF1B1917);
const Color pickerSecondary = Color(0xFF26211D);
const Color pickerCoffee = Color(0xFFB98252);
const Color pickerCream = Color(0xFFE0B88E);
const Color pickerMuted = Color(0xFFAAA19A');

Future<Map<String, dynamic>?> showMenuItemPicker(
  BuildContext context,
) async {
  final categories = await SalesDatabase.instance.getCategories();
  final items = await SalesDatabase.instance.getMenuItems();

  if (!context.mounted) return null;

  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (_) => _MenuItemPickerDialog(
      categories: categories,
      items: items,
    ),
  );
}

class _MenuItemPickerDialog extends StatefulWidget {
  const _MenuItemPickerDialog({
    required this.categories,
    required this.items,
  });

  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> items;

  @override
  State<_MenuItemPickerDialog> createState() =>
      _MenuItemPickerDialogState();
}

class _MenuItemPickerDialogState
    extends State<_MenuItemPickerDialog> {
  int? selectedCategoryId;
  String searchText = '';

  @override
  Widget build(BuildContext context) {
    final searching = searchText.trim().isNotEmpty;

    final visibleItems = widget.items.where((item) {
      final name = item['item_name'].toString().toLowerCase();
      final category =
          (item['category_name'] ?? '').toString().toLowerCase();

      if (searching) {
        final query = searchText.trim().toLowerCase();
        return name.contains(query) || category.contains(query);
      }

      return selectedCategoryId != null &&
          item['category_id'] == selectedCategoryId;
    }).toList();

    final selectedCategory = widget.categories.where(
      (category) => category['id'] == selectedCategoryId,
    );

    final categoryName = selectedCategory.isEmpty
        ? ''
        : selectedCategory.first['category_name'].toString();

    return Dialog(
      backgroundColor: pickerSecondary,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.76,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              child: Row(
                children: [
                  if (selectedCategoryId != null && !searching)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          selectedCategoryId = null;
                        });
                      },
                      icon: const Icon(
                        Icons.arrow_back,
                        color: pickerCream,
                      ),
                    ),
                  Expanded(
                    child: Text(
                      searching
                          ? 'SEARCH RESULTS'
                          : selectedCategoryId == null
                              ? 'SELECT CATEGORY'
                              : categoryName,
                      style: const TextStyle(
                        color: pickerCream,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close,
                      color: pickerMuted,
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search menu items...',
                  hintStyle: const TextStyle(color: pickerMuted),
                  prefixIcon: const Icon(
                    Icons.search,
                    color: pickerCoffee,
                  ),
                  suffixIcon: searchText.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            setState(() {
                              searchText = '';
                            });
                          },
                          icon: const Icon(
                            Icons.clear,
                            color: pickerMuted,
                          ),
                        )
                      : null,
                  filled: true,
                  fillColor: pickerPanel,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(11),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  setState(() {
                    searchText = value;
                  });
                },
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: searching
                  ? _buildItems(visibleItems, true)
                  : selectedCategoryId == null
                      ? _buildCategories()
                      : _buildItems(visibleItems, false),
            ),

            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                searching
                    ? '${visibleItems.length} matching items'
                    : selectedCategoryId == null
                        ? '${widget.categories.length} categories'
                        : '${visibleItems.length} items',
                style: const TextStyle(
                  color: pickerMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    if (widget.categories.isEmpty) {
      return const Center(
        child: Text(
          'No categories available.',
          style: TextStyle(color: pickerMuted),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: widget.categories.length,
      itemBuilder: (context, index) {
        final category = widget.categories[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: pickerPanel,
            borderRadius: BorderRadius.circular(11),
          ),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: pickerSecondary,
              child: Icon(
                Icons.restaurant_menu,
                color: pickerCoffee,
              ),
            ),
            title: Text(
              category['category_name'].toString(),
              style: const TextStyle(
                color: pickerCream,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: pickerMuted,
            ),
            onTap: () {
              setState(() {
                selectedCategoryId = category['id'] as int;
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildItems(
    List<Map<String, dynamic>> items,
    bool showCategory,
  ) {
    if (items.isEmpty) {
      return const Center(
        child: Text(
          'No matching menu items found.',
          style: TextStyle(color: pickerMuted),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: pickerPanel,
            borderRadius: BorderRadius.circular(11),
          ),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: pickerSecondary,
              child: Icon(
                Icons.fastfood_outlined,
                color: pickerCoffee,
              ),
            ),
            title: Text(
              item['item_name'].toString(),
              style: const TextStyle(
                color: pickerCream,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              showCategory
                  ? '${item['category_name'] ?? 'Uncategorized'} • Rs. ${item['selling_price']}'
                  : 'Rs. ${item['selling_price']}',
              style: const TextStyle(color: pickerMuted),
            ),
            trailing: const Icon(
              Icons.add_circle_outline,
              color: pickerCoffee,
            ),
            onTap: () {
              Navigator.pop(
                context,
                Map<String, dynamic>.from(item),
              );
            },
          ),
        );
      },
    );
  }
}
