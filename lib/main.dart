import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:cryptography_flutter/cryptography_flutter.dart';

import 'data/app_database.dart';
import 'screens/attendance_screen.dart';
import 'screens/admin_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/employees_screen.dart';
import 'screens/payroll_screen.dart';
import 'screens/reports_screen.dart';
import 'widgets.dart';
import 'services/auth_session.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterCryptography.enable();
  await AppDatabase.instance.database;
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: deepTeal,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const CoastalPearlApp());
}

class CoastalPearlApp extends StatelessWidget {
  const CoastalPearlApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Coastal Pearl Staff',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          scaffoldBackgroundColor: ink,
          colorScheme: ColorScheme.fromSeed(
            seedColor: seaTeal,
            brightness: Brightness.dark,
            primary: champagne,
            secondary: aqua,
            surface: deepTeal,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: deepTeal,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: false,
            titleTextStyle: TextStyle(fontSize: 17, color: Colors.white, fontWeight: FontWeight.w800),
          ),
          textTheme: ThemeData.dark().textTheme.apply(
            bodyColor: Colors.white,
            displayColor: Colors.white,
          ),
          snackBarTheme: SnackBarThemeData(
            backgroundColor: const Color(0xFF174D54),
            contentTextStyle: const TextStyle(color: Colors.white, fontSize: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            behavior: SnackBarBehavior.floating,
          ),
          dialogTheme: DialogThemeData(
            backgroundColor: deepTeal,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          ),
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: deepTeal,
            indicatorColor: champagne.withValues(alpha: 0.17),
            labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
                  color: states.contains(WidgetState.selected) ? champagne : Colors.white54,
                  fontSize: 9,
                  fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
                )),
            iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
                  color: states.contains(WidgetState.selected) ? champagne : Colors.white54,
                  size: 21,
                )),
          ),
        ),
        home: const AuthGate(authenticatedChild: _HomeShell()),
      );
}

void _noOpNavigate(int _) {}

class _HomeShell extends StatefulWidget {
  const _HomeShell();

  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  int _index = 0;

  Widget _currentPage() {
    switch (_index) {
      case 0:
        return DashboardScreen(onNavigate: (index) => setState(() => _index = index));
      case 1:
        return const EmployeesScreen();
      case 2:
        return const AttendanceScreen();
      case 3:
        return const PayrollScreen();
      case 4:
        return const ReportsScreen();
      case 5:
        return AuthSession.instance.isAdmin ? const AdminScreen() : const ReportsScreen();
      default:
        return const DashboardScreen(onNavigate: _noOpNavigate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthSession.instance.currentUser!;
    final destinations = <NavigationDestination>[
      const NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Home'),
      const NavigationDestination(icon: Icon(Icons.groups_2_outlined), label: 'Staff'),
      const NavigationDestination(icon: Icon(Icons.how_to_reg_outlined), label: 'Attendance'),
      const NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Payroll'),
      const NavigationDestination(icon: Icon(Icons.folder_copy_outlined), label: 'Reports'),
      if (user.isAdmin)
        const NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), label: 'Admin'),
    ];
    if (_index >= destinations.length) _index = 0;
    return Scaffold(
      backgroundColor: ink,
      appBar: AppBar(
        backgroundColor: deepTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        titleSpacing: 18,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('COASTAL PEARL', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, letterSpacing: 1.3)),
            Text('${user.displayName}  •  ${user.isAdmin ? 'ADMIN' : 'USER'}', style: TextStyle(color: user.isAdmin ? champagne : aqua, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => AuthSession.instance.signOut(),
            icon: const Icon(Icons.logout_rounded, color: Colors.white70),
          ),
        ],
      ),
      body: ScreenBackground(child: _currentPage()),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: destinations,
      ),
    );
  }
}
