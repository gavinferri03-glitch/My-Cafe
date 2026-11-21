
import 'package:flutter/material.dart';
import 'sales_screen.dart';
import 'menu_management_screen.dart';
import 'sales_database.dart';
import 'expenses_screen.dart';
import 'reports_screen.dart';

void main() {
  runApp(const YasodharaCafeApp());
}

const Color backgroundColor = Color(0xFF10100F);
const Color panelColor = Color(0xFF1B1917);
const Color secondaryPanelColor = Color(0xFF26211D);
const Color coffeeColor = Color(0xFFB98252);
const Color creamColor = Color(0xFFE0B88E);
const Color mutedColor = Color(0xFFAAA19A);

class YasodharaCafeApp extends StatelessWidget {
  const YasodharaCafeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Yasodhara Cafe',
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

  bool dashboardLoading = true;
  double todaySales = 0;
  List<Map<String, dynamic>> recentBills = [];

  final List<String> sections = [
    'Dashboard',
    'Sales',
    'Expenses',
    'Menu Management',
    'Reports',
    'Settings',
  ];

  final List<IconData> sectionIcons = [
    Icons.dashboard_outlined,
    Icons.point_of_sale_outlined,
    Icons.receipt_long_outlined,
    Icons.restaurant_menu,
    Icons.bar_chart_outlined,
    Icons.settings_outlined,
  ];

  @override
  void initState() {
    super.initState();
    loadDashboardData();
  }

  String get today {
    final now = DateTime.now();

    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  Future<void> loadDashboardData() async {
    if (mounted) {
      setState(() {
        dashboardLoading = true;
      });
    }

    try {
      final bills = await SalesDatabase.instance.getAllBills();
      final now = DateTime.now();

      final todayBills = bills.where((bill) {
        final date = DateTime.tryParse(
          bill['created_at']?.toString() ?? '',
        );

        return date != null &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }).toList();

      final total = todayBills.fold<double>(
        0,
        (sum, bill) =>
            sum + (bill['total'] as num).toDouble(),
      );

      if (!mounted) return;

      setState(() {
        todaySales = total;
        recentBills = bills.take(5).toList();
        dashboardLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        dashboardLoading = false;
      });
    }
  }

  void navigateTo(int index) {
    setState(() {
      selectedIndex = index;
    });

    if (index == 0) {
      loadDashboardData();
    }
  }

  void openDashboardSection(int index) {
    navigateTo(index);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && selectedIndex != 0) {
          setState(() {
            selectedIndex = 0;
          });
          loadDashboardData();
        }
      },
      child: Scaffold(
        appBar: selectedIndex == 2 || selectedIndex == 4
            ? null
            : AppBar(
                title: Text(
                  sections[selectedIndex],
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: creamColor,
                  ),
                ),
                actions: [
                  if (selectedIndex == 0)
                    IconButton(
                      onPressed: loadDashboardData,
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Refresh dashboard',
                    ),
                  const SizedBox(width: 8),
                ],
              ),
        drawer: buildDrawer(),
        body: selectedIndex == 0
            ? buildDashboard()
            : selectedIndex == 1
                ? const SalesScreen()
                : selectedIndex == 2
                    ? const ExpensesScreen()
                    : selectedIndex == 3
                        ? const MenuManagementScreen()
                        : selectedIndex == 4
                            ? const ReportsScreen()
                            : buildSectionPage(),
        bottomNavigationBar: NavigationBar(
          backgroundColor: panelColor,
          indicatorColor: coffeeColor.withValues(alpha: 0.25),
          selectedIndex: selectedIndex == 0
              ? 0
              : selectedIndex == 1
                  ? 1
                  : selectedIndex == 4
                      ? 2
                      : 0,
          onDestinationSelected: (index) {
            if (index == 0) {
              navigateTo(0);
            } else if (index == 1) {
              navigateTo(1);
            } else {
              navigateTo(4);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.point_of_sale_outlined),
              selectedIcon: Icon(Icons.point_of_sale),
              label: 'Sales',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Reports',
            ),
          ],
        ),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Image.asset(
                    'assets/yasodha_logo.png',
                    width: 65,
                    height: 65,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'YASODHARA CAFE',
                    style: TextStyle(
                      color: creamColor,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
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
                'Yasodhara Cafe • Personal Edition',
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
    return RefreshIndicator(
      color: coffeeColor,
      onRefresh: loadDashboardData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
              'Welcome to Yasodhara Cafe',
              style: TextStyle(
                color: creamColor,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 22),

            // TODAY'S SALES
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.trending_up,
                        color: creamColor,
                      ),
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
                  const SizedBox(height: 14),
                  if (dashboardLoading)
                    const SizedBox(
                      height: 38,
                      width: 38,
                      child: CircularProgressIndicator(
                        color: creamColor,
                        strokeWidth: 2,
                      ),
                    )
                  else
                    Text(
                      'Rs. ${todaySales.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  const SizedBox(height: 5),
                  const Text(
                    'Total value of bills created today',
                    style: TextStyle(color: mutedColor),
                  ),
                ],
              ),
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
                  'Reports',
                  Icons.bar_chart,
                  4,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                quickAction(
                  'Expenses',
                  Icons.receipt_long_outlined,
                  2,
                ),
                const SizedBox(width: 10),
                quickAction(
                  'Menu Items',
                  Icons.restaurant_menu,
                  3,
                ),
              ],
            ),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Activity',
                  style: TextStyle(
                    color: creamColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                TextButton(
                  onPressed: () => navigateTo(1),
                  child: const Text(
                    'View All',
                    style: TextStyle(color: coffeeColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            if (dashboardLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(
                    color: coffeeColor,
                  ),
                ),
              )
            else if (recentBills.isEmpty)
              emptyRecentActivity()
            else
              ...recentBills.map(buildActivityCard),

            const SizedBox(height: 24),
          ],
        ),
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
        onTap: () => openDashboardSection(index),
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

  Widget emptyRecentActivity() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 30,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.history,
            color: mutedColor,
            size: 34,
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
            'Your recent sales bills will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: mutedColor,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildActivityCard(Map<String, dynamic> bill) {
    final status = bill['payment_status']?.toString();
    final amount = (bill['total'] as num).toDouble();

    final statusColor = status == 'PAID'
        ? const Color(0xFF4CAF75)
        : status == 'CREDIT'
            ? const Color(0xFFE0A15C)
            : coffeeColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: coffeeColor.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: coffeeColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: coffeeColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill['bill_number'].toString(),
                  style: const TextStyle(
                    color: creamColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  bill['customer_name'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatActivityDate(bill['created_at']),
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rs. ${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: creamColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status ?? 'PENDING',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String formatActivityDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return '';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year} • $hour:$minute';
  }

  Widget buildSectionPage() {
    final descriptions = {
      5: 'Customize your cafe application.',
    };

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
              descriptions[selectedIndex] ?? '',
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
