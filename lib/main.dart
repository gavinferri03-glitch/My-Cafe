
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:crypto/crypto.dart';

import 'sales_screen.dart';
import 'menu_management_screen.dart';
import 'sales_database.dart';
import 'expenses_screen.dart';
import 'reports_screen.dart';
import 'excel_backup_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YasodharaCafeApp());
}

const Color backgroundColor = Color(0xFF10100F);
const Color panelColor = Color(0xFF1B1917);
const Color secondaryPanelColor = Color(0xFF26211D);
const Color coffeeColor = Color(0xFFB98252);
const Color creamColor = Color(0xFFE0B88E);
const Color mutedColor = Color(0xFFAAA19A);

const FlutterSecureStorage secureStorage =
    FlutterSecureStorage();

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

class _CafeHomePageState extends State<CafeHomePage>
    with WidgetsBindingObserver {

  final LocalAuthentication localAuth = LocalAuthentication();

  final TextEditingController pinController =
      TextEditingController();

  int selectedIndex = 0;

  bool securityLoading = true;
  bool pinConfigured = false;
  bool pinSetupMode = false;
  bool isLocked = true;
  bool biometricAvailable = false;
  bool pinVisible = false;
bool dataOperationInProgress = false;

  bool dashboardLoading = true;
  bool dataOperationInProgress = false;

  String? pinError;
  String? pendingPin;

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

    WidgetsBinding.instance.addObserver(this);

    initializeSecurity();
    loadDashboardData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    pinController.dispose();
    super.dispose();
  }

  // AUTOMATIC APP LOCK

  @override
  void didChangeAppLifecycleState(
    AppLifecycleState state,
  ) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {

      if (pinConfigured && !securityLoading && mounted) {
        setState(() {
          isLocked = true;
          pinController.clear();
          pinError = null;
        });
      }
    }
  }

  // INITIAL SECURITY CHECK

  Future<void> initializeSecurity() async {
    try {
      final savedPin =
          await secureStorage.read(key: 'cafe_pin_hash');

      final savedSalt =
          await secureStorage.read(key: 'cafe_pin_salt');

      final configured =
          savedPin != null && savedSalt != null;

      bool biometric = false;

      try {
        final supported =
            await localAuth.isDeviceSupported();

        final canCheck =
            await localAuth.canCheckBiometrics;

        biometric = supported && canCheck;
      } catch (_) {
        biometric = false;
      }

      if (!mounted) return;

      setState(() {
        pinConfigured = configured;
        biometricAvailable = biometric;
        securityLoading = false;
        pinSetupMode = !configured;
        isLocked = configured;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        securityLoading = false;
        pinConfigured = false;
        pinSetupMode = true;
        isLocked = true;
      });
    }
  }

  // PIN SECURITY

  String createPinHash(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');

    return sha256.convert(bytes).toString();
  }

  String createSalt() {
    final random = Random.secure();

    final values = List<int>.generate(
      32,
      (_) => random.nextInt(256),
    );

    return base64UrlEncode(values);
  }

  Future<void> saveNewPin(String pin) async {
    final salt = createSalt();
    final hash = createPinHash(pin, salt);

    await secureStorage.write(
      key: 'cafe_pin_salt',
      value: salt,
    );

    await secureStorage.write(
      key: 'cafe_pin_hash',
      value: hash,
    );

    if (!mounted) return;

    setState(() {
      pinConfigured = true;
      pinSetupMode = false;
      isLocked = false;
      pendingPin = null;
      pinController.clear();
      pinError = null;
    });
  }

  Future<void> verifyPin() async {
    final pin = pinController.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() {
        pinError = 'Enter a valid six-digit PIN.';
      });
      return;
    }

    // FIRST-TIME PIN SETUP

    if (pinSetupMode) {
      if (pendingPin == null) {
        setState(() {
          pendingPin = pin;
          pinController.clear();
          pinError = 'Enter the same PIN again to confirm.';
        });
        return;
      }

      if (pendingPin != pin) {
        setState(() {
          pendingPin = null;
          pinController.clear();
          pinError = 'PINs do not match. Please start again.';
        });
        return;
      }

      try {
        await saveNewPin(pin);
      } catch (_) {
        setState(() {
          pendingPin = null;
          pinController.clear();
          pinError = 'Could not save PIN. Please try again.';
        });
      }

      return;
    }

    // NORMAL PIN VERIFICATION

    final salt =
        await secureStorage.read(key: 'cafe_pin_salt');

    final savedHash =
        await secureStorage.read(key: 'cafe_pin_hash');

    if (salt == null || savedHash == null) {
      setState(() {
        pinSetupMode = true;
        pinError = 'Please set up your PIN again.';
      });
      return;
    }

    final enteredHash = createPinHash(pin, salt);

    if (enteredHash != savedHash) {
      setState(() {
        pinError = 'Incorrect PIN. Try again.';
        pinController.clear();
      });
      return;
    }

    if (!mounted) return;

    setState(() {
      isLocked = false;
      pinController.clear();
      pinError = null;
    });
  }

  // FINGERPRINT UNLOCK

  Future<void> unlockWithBiometrics() async {
    try {
      final authenticated = await localAuth.authenticate(
        localizedReason: 'Unlock Yasodhara Cafe',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (!authenticated || !mounted) return;

      setState(() {
        isLocked = false;
        pinController.clear();
        pinError = null;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        pinError =
            'Fingerprint unavailable. Please use your PIN.';
      });
    }
  }

  // DATE DISPLAY

  String get today {
    final now = DateTime.now();

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[now.month - 1]} ${now.day}, ${now.year}';
  }

  // LOAD DASHBOARD DATA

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
    } catch (_) {
      if (!mounted) return;

      setState(() {
        dashboardLoading = false;
      });
    }
  }

  // NAVIGATION

  void navigateTo(int index) {
    setState(() {
      selectedIndex = index;
    });

    if (index == 0) {
      loadDashboardData();
    }
  }

  // MAIN BUILD

  @override
  Widget build(BuildContext context) {
    if (securityLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: coffeeColor,
          ),
        ),
      );
    }

    if (!pinConfigured || pinSetupMode) {
      return buildSecurityScreen(isSetup: true);
    }

    if (isLocked) {
      return buildSecurityScreen(isSetup: false);
    }

    return buildMainApplication();
  }

  // SECURITY SCREEN

  Widget buildSecurityScreen({
    required bool isSetup,
  }) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 420,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/yasodha_logo.png',
                    width: 110,
                    height: 110,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'YASODHARA CAFE',
                    style: TextStyle(
                      color: creamColor,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isSetup
                        ? pendingPin == null
                            ? 'Create your six-digit security PIN'
                            : 'Confirm your six-digit security PIN'
                        : 'Unlock your cafe application',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: mutedColor,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 36),
                  TextField(
                    controller: pinController,
                    keyboardType: TextInputType.number,
                    obscureText: !pinVisible,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: creamColor,
                      fontSize: 25,
                      letterSpacing: 12,
                      fontWeight: FontWeight.bold,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '••••••',
                      hintStyle: const TextStyle(
                        color: mutedColor,
                        letterSpacing: 12,
                      ),
                      filled: true,
                      fillColor: panelColor,
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            pinVisible = !pinVisible;
                          });
                        },
                        icon: Icon(
                          pinVisible
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: mutedColor,
                        ),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => verifyPin(),
                  ),
                  if (pinError != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      pinError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: verifyPin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: coffeeColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        isSetup
                            ? pendingPin == null
                                ? 'Continue'
                                : 'Confirm PIN'
                            : 'Unlock with PIN',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  if (!isSetup && biometricAvailable) ...[
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: unlockWithBiometrics,
                      icon: const Icon(
                        Icons.fingerprint,
                        size: 28,
                      ),
                      label: const Text('Unlock with Fingerprint'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: creamColor,
                        side: const BorderSide(
                          color: coffeeColor,
                        ),
                        minimumSize: const Size(
                          double.infinity,
                          50,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'Your cafe data remains stored locally on this device.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // MAIN APPLICATION LAYOUT

  Widget buildMainApplication() {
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
                    color: creamColor,
                    fontWeight: FontWeight.bold,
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
                            : buildSettingsPage(),
        bottomNavigationBar: NavigationBar(
          backgroundColor: panelColor,
          indicatorColor: coffeeColor.withValues(alpha: 0.25),
          selectedIndex: selectedIndex == 1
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

  // SIDE DRAWER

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
                    style: TextStyle(
                      color: mutedColor,
                    ),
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

  // DASHBOARD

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
                    style: TextStyle(
                      color: mutedColor,
                    ),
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
                    style: TextStyle(
                      color: coffeeColor,
                    ),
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

  // QUICK ACTION CARD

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
            horizontal: 12,
            vertical: 18,
          ),
          decoration: BoxDecoration(
            color: panelColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: coffeeColor, size: 28),
              const SizedBox(height: 9),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: creamColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // RECENT ACTIVITY EMPTY STATE

  Widget emptyRecentActivity() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            color: mutedColor,
            size: 36,
          ),
          SizedBox(height: 10),
          Text(
            'No recent sales yet',
            style: TextStyle(
              color: mutedColor,
            ),
          ),
        ],
      ),
    );
  }

  // RECENT ACTIVITY CARD

  Widget buildActivityCard(Map<String, dynamic> bill) {
    final customer =
        bill['customer_name']?.toString() ?? 'Customer';

    final billNumber =
        bill['bill_number']?.toString() ?? '';

    final amount =
        (bill['total'] as num?)?.toDouble() ?? 0;

    final status =
        bill['payment_status']?.toString() ?? 'DRAFT';

    final date = DateTime.tryParse(
      bill['created_at']?.toString() ?? '',
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(14),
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
              Icons.receipt_long,
              color: coffeeColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer,
                  style: const TextStyle(
                    color: creamColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$billNumber • ${formatActivityDate(date)}',
                  style: const TextStyle(
                    color: mutedColor,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  style: TextStyle(
                    color: status == 'PAID'
                        ? Colors.greenAccent
                        : status == 'CREDIT'
                            ? Colors.orangeAccent
                            : mutedColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: const TextStyle(
              color: creamColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  String formatActivityDate(DateTime? date) {
    if (date == null) return 'Unknown date';

    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '${date.day}/${date.month}/${date.year} $hour:$minute';
  }

  // SETTINGS PAGE

  Widget buildSettingsPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Application Settings',
          style: TextStyle(
            color: creamColor,
            fontSize: 21,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage your cafe security and data.',
          style: TextStyle(color: mutedColor),
        ),
        const SizedBox(height: 22),

        // SECURITY

        settingsSectionTitle('Security'),

        settingsTile(
          icon: Icons.lock_outline,
          title: 'Change PIN',
          subtitle: 'Update your six-digit app PIN',
          onTap: showChangePinDialog,
        ),

        settingsTile(
          icon: Icons.fingerprint,
          title: 'Fingerprint unlock',
          subtitle: biometricAvailable
              ? 'Use your device fingerprint to unlock'
              : 'Fingerprint authentication is unavailable',
          trailing: Icon(
            biometricAvailable
                ? Icons.check_circle
                : Icons.info_outline,
            color: biometricAvailable
                ? Colors.greenAccent
                : mutedColor,
          ),
          onTap: biometricAvailable
              ? showBiometricInformation
              : null,
        ),

        const SizedBox(height: 22),

        // DATA MANAGEMENT

        settingsSectionTitle('Data Management'),

        settingsTile(
          icon: Icons.file_download_outlined,
          title: 'Export Excel Backup',
          subtitle: 'Save all cafe data in an Excel file',
          trailing: dataOperationInProgress
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: coffeeColor,
                  ),
                )
              : null,
          onTap: dataOperationInProgress
              ? null
              : exportExcelBackup,
        ),

        settingsTile(
          icon: Icons.file_upload_outlined,
          title: 'Import Excel Database',
          subtitle: 'Merge an Excel backup into existing data',
          trailing: dataOperationInProgress
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: coffeeColor,
                  ),
                )
              : null,
          onTap: dataOperationInProgress
              ? null
              : importExcelBackup,
        ),

        const SizedBox(height: 22),

        settingsSectionTitle('About'),

        settingsTile(
          icon: Icons.coffee_outlined,
          title: 'Yasodhara Cafe',
          subtitle: 'Personal Cafe Management Application',
          onTap: () {
            showAboutDialog(
              context: context,
              applicationName: 'Yasodhara Cafe',
              applicationVersion: '1.0.0',
              applicationIcon: Image.asset(
                'assets/yasodha_logo.png',
                width: 48,
                height: 48,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget settingsSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: coffeeColor,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.3,
        ),
      ),
    );
  }

  Widget settingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: panelColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 6,
        ),
        leading: Icon(icon, color: coffeeColor),
        title: Text(
          title,
          style: const TextStyle(
            color: creamColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: mutedColor,
            fontSize: 12,
          ),
        ),
        trailing: trailing ??
            const Icon(
              Icons.chevron_right,
              color: mutedColor,
            ),
      ),
    );
  }

  // CHANGE PIN

  Future<void> showChangePinDialog() async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    String? error;

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: panelColor,
              title: const Text(
                'Change Security PIN',
                style: TextStyle(color: creamColor),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    pinDialogField(
                      currentController,
                      'Current PIN',
                    ),
                    const SizedBox(height: 12),
                    pinDialogField(
                      newController,
                      'New six-digit PIN',
                    ),
                    const SizedBox(height: 12),
                    pinDialogField(
                      confirmController,
                      'Confirm new PIN',
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        error!,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: coffeeColor,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    final current = currentController.text.trim();
                    final newPin = newController.text.trim();
                    final confirm = confirmController.text.trim();

                    if (!RegExp(r'^\d{6}$').hasMatch(current) ||
                        !RegExp(r'^\d{6}$').hasMatch(newPin)) {
                      updateDialog(() {
                        error = 'All PINs must contain six digits.';
                      });
                      return;
                    }

                    if (newPin != confirm) {
                      updateDialog(() {
                        error = 'New PINs do not match.';
                      });
                      return;
                    }

                    final salt = await secureStorage.read(
                      key: 'cafe_pin_salt',
                    );

                    final savedHash = await secureStorage.read(
                      key: 'cafe_pin_hash',
                    );

                    if (salt == null ||
                        savedHash == null ||
                        createPinHash(current, salt) != savedHash) {
                      updateDialog(() {
                        error = 'Current PIN is incorrect.';
                      });
                      return;
                    }

                    try {
                      await saveNewPin(newPin);

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }

                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('PIN changed successfully.'),
                          ),
                        );
                      }
                    } catch (_) {
                      updateDialog(() {
                        error = 'Could not save the new PIN.';
                      });
                    }
                  },
                  child: const Text('Save PIN'),
                ),
              ],
            );
          },
        );
      },
    );

    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
  }

  Widget pinDialogField(
    TextEditingController controller,
    String label,
  ) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      obscureText: true,
      maxLength: 6,
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        filled: true,
        fillColor: secondaryPanelColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  void showBiometricInformation() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: panelColor,
          title: const Text(
            'Fingerprint Unlock',
            style: TextStyle(color: creamColor),
          ),
          content: const Text(
            'Fingerprint authentication uses the biometrics '
            'configured on your Android device. Your six-digit '
            'PIN remains available as a fallback.',
            style: TextStyle(color: mutedColor),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  // EXPORT EXCEL BACKUP

  Future<void> exportExcelBackup() async {
    setState(() {
      dataOperationInProgress = true;
    });

    try {
      final bytes =
          await ExcelBackupService.instance.createBackup();

      if (!mounted) return;

      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Yasodhara Cafe Excel Backup',
        fileName: 'yasodhara-cafe-backup.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: bytes,
      );

      if (!mounted) return;

      if (savedPath != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Excel backup saved successfully.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup failed: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          dataOperationInProgress = false;
        });
      }
    }
  }

  // IMPORT EXCEL BACKUP

  Future<void> importExcelBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        allowMultiple: false,
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.first;
      final bytes = file.bytes;

      if (bytes == null || bytes.isEmpty) {
        throw Exception('Could not read the selected Excel file.');
      }

      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: panelColor,
            title: const Text(
              'Merge Excel Database?',
              style: TextStyle(color: creamColor),
            ),
            content: const Text(
              'The selected Excel file will be merged with your '
              'existing cafe database.\n\n'
              'Existing records will not be overwritten. '
              'Duplicate records will be skipped.\n\n'
              'Please make sure the file is a Yasodhara Cafe '
              'Excel backup.',
              style: TextStyle(color: mutedColor),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: coffeeColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Merge Data'),
              ),
            ],
          );
        },
      );

      if (confirmed != true || !mounted) return;

      setState(() {
        dataOperationInProgress = true;
      });

      final summary =
          await ExcelBackupService.instance.importBackup(bytes);

      if (!mounted) return;

      await loadDashboardData();

      if (!mounted) return;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: panelColor,
            title: const Text(
              'Import Completed',
              style: TextStyle(color: creamColor),
            ),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Your Excel data has been merged.',
                    style: TextStyle(color: mutedColor),
                  ),
                  const SizedBox(height: 18),
                  importResultRow(
                    'Categories added',
                    summary.categoriesAdded,
                  ),
                  importResultRow(
                    'Menu items added',
                    summary.menuItemsAdded,
                  ),
                  importResultRow(
                    'Sales bills added',
                    summary.billsAdded,
                  ),
                  importResultRow(
                    'Sale details added',
                    summary.saleItemsAdded,
                  ),
                  importResultRow(
                    'Expenses added',
                    summary.expensesAdded,
                  ),
                  const Divider(color: mutedColor),
                  importResultRow(
                    'Duplicates skipped',
                    summary.duplicatesSkipped,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total new records: ${summary.totalAdded}',
                    style: const TextStyle(
                      color: creamColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: coffeeColor,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Done'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Import failed: $e'),
          backgroundColor: Colors.red.shade800,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          dataOperationInProgress = false;
        });
      }
    }
  }

  Widget importResultRow(String label, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: mutedColor,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            count.toString(),
            style: const TextStyle(
              color: creamColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
