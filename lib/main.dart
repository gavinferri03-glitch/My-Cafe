
import 'package:flutter/material.dart';

void main() {
  runApp(const YasodhaCafeApp());
}

const Color backgroundColor = Color(0xFF10100F);
const Color panelColor = Color(0xFF1B1917);
const Color secondaryPanelColor = Color(0xFF26211D);
const Color coffeeColor = Color(0xFFB98252);
const Color creamColor = Color(0xFFE0B88E);
const Color mutedColor = Color(0xFFAAA19A);

class YasodhaCafeApp extends StatelessWidget {
  const YasodhaCafeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yasodha Cafe',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: backgroundColor,
        colorScheme: const ColorScheme.dark(
          primary: coffeeColor,
          secondary: creamColor,
          surface: panelColor,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: backgroundColor,
          foregroundColor: creamColor,
          elevation: 0,
        ),
      ),
      home: const CafeHomePage(),
    );
  }
}

class CafeHomePage extends StatefulWidget {
  const CafeHomePage({super.key});

  @override
  State<CafeHomePage> createState() => _CafeHomePageState();
}

class _CafeHomePageState extends State<CafeHomePage> {
  int selectedIndex = 0;

  final List<String> sections = [
    'Dashboard',
    'Sales',
    'Expenses',
    'Menu Management',
    'Stock',
    'Reports',
    'Settings',
  ];

  final List<IconData> sectionIcons = [
    Icons.dashboard_outlined,
    Icons.point_of_sale_outlined,
    Icons.receipt_long_outlined,
    Icons.restaurant_menu,
    Icons.inventory_2_outlined,
    Icons.bar_chart_outlined,
    Icons.settings_outlined,
  ];

  String get today {
    final now = DateTime.now();
    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December'
    ];
    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  void navigateTo(int index) {
    setState(() {
      selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          sections[selectedIndex],
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: creamColor,
          ),
        ),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.notifications_none),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: buildDrawer(),
      body: selectedIndex == 0
          ? buildDashboard()
          : buildSectionPage(),
      bottomNavigationBar: NavigationBar(
        backgroundColor: panelColor,
        indicatorColor: coffeeColor.withValues(alpha: 0.25),
        selectedIndex: selectedIndex <= 2 ? selectedIndex : 0,
        onDestinationSelected: navigateTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.point_of_sale_outlined),
            label: 'Sales',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            label: 'Expenses',
          ),
        ],
      ),
    );
  }

  Widget buildDrawer() {
    return Drawer(
      backgroundColor: panelColor,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: secondaryPanelColor,
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.local_cafe,
                    color: creamColor,
                    size: 42,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'YASODHA CAFE',
                    style: TextStyle(
                      color: creamColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Cafe Management',
                    style: TextStyle(color: mutedColor),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: sections.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    leading: Icon(
                      sectionIcons[index],
                      color: selectedIndex == index
                          ? creamColor
                          : mutedColor,
                    ),
                    title: Text(
                      sections[index],
                      style: TextStyle(
                        color: selectedIndex == index
                            ? creamColor
                            : Colors.white70,
                        fontWeight: selectedIndex == index
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    selected: selectedIndex == index,
                    selectedTileColor:
                        coffeeColor.withValues(alpha: 0.15),
                    onTap: () {
                      navigateTo(index);
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Yasodha Cafe • Personal Edition',
                style: TextStyle(
                  color: mutedColor,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            today,
            style: const TextStyle(
              color: mutedColor,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Welcome to Yasodha Cafe',
            style: TextStyle(
              color: creamColor,
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 22),

          // Today's sales card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF49301F),
                  Color(0xFF292019),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: coffeeColor.withValues(alpha: 0.35),
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.trending_up, color: creamColor),
                    SizedBox(width: 8),
                    Text(
                      "TODAY'S SALES",
                      style: TextStyle(
                        color: creamColor,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Text(
                  'Rs. 0.00',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your sales will appear here',
                  style: TextStyle(color: mutedColor),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),
          const Text(
            'Business Overview',
            style: TextStyle(
              color: creamColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.35,
            children: [
              summaryCard(
                'Expenses Today',
                'Rs. 0.00',
                Icons.payments_outlined,
              ),
              summaryCard(
                'Net Today',
                'Rs. 0.00',
                Icons.account_balance_wallet_outlined,
              ),
              summaryCard(
                'Orders Today',
                '0',
                Icons.receipt_long_outlined,
              ),
              summaryCard(
                'Low Stock Items',
                '0',
                Icons.inventory_2_outlined,
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text(
            'Quick Actions',
            style: TextStyle(
              color: creamColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              quickAction(
                'Add Sale',
                Icons.add_shopping_cart,
                1,
              ),
              const SizedBox(width: 10),
              quickAction(
                'Add Expense',
                Icons.add_card,
                2,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              quickAction(
                'Menu Items',
                Icons.restaurant_menu,
                3,
              ),
              const SizedBox(width: 10),
              quickAction(
                'Reports',
                Icons.bar_chart,
                5,
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text(
            'Recent Activity',
            style: TextStyle(
              color: creamColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: panelColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.history,
                  color: mutedColor,
                  size: 32,
                ),
                SizedBox(height: 10),
                Text(
                  'No activity yet',
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Your recent sales and expenses will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: mutedColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget summaryCard(
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: coffeeColor, size: 23),
          Text(
            value,
            style: const TextStyle(
              color: creamColor,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget quickAction(
    String title,
    IconData icon,
    int index,
  ) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => navigateTo(index),
        child: Container(
          padding: const EdgeInsets.symmetric(
            vertical: 17,
            horizontal: 12,
          ),
          decoration: BoxDecoration(
            color: panelColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: coffeeColor.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: coffeeColor, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: creamColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildSectionPage() {
    final descriptions = [
      '',
      'Record and manage cafe sales.',
      'Track daily business expenses.',
      'Manage your cafe menu and prices.',
      'Monitor ingredients and stock levels.',
      'Review sales, expenses and business performance.',
      'Customize your cafe application.',
    ];

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              sectionIcons[selectedIndex],
              color: coffeeColor,
              size: 58,
            ),
            const SizedBox(height: 18),
            Text(
              sections[selectedIndex],
              style: const TextStyle(
                color: creamColor,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              descriptions[selectedIndex],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: mutedColor,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'This section will be developed in an upcoming step.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: mutedColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
