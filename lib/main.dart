
import 'package:flutter/material.dart';
import 'sales_screen.dart';
import 'menu_management_screen.dart';
import 'sales_database.dart';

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
    'Menu Management',
    'Reports',
    'Settings',
  ];

  final List<IconData> sectionIcons = [
    Icons.dashboard_outlined,
    Icons.point_of_sale_outlined,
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
}
