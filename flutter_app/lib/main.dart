import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import 'providers.dart';
import 'screens/home.dart';
import 'screens/scan.dart';
import 'screens/history.dart';
import 'screens/profile.dart';
import 'screens/login.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final profileProvider = HealthProfileProvider();
  final historyProvider = ScanHistoryProvider();
  final navController = BottomNavController();

  try {
    await profileProvider.load();
  } catch (e, s) {
    debugPrint("Profile load() failed: $e");
    debugPrintStack(stackTrace: s);
  }

  try {
    await historyProvider.load();
  } catch (e, s) {
    debugPrint("History load() failed: $e");
    debugPrintStack(stackTrace: s);
  }

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint("GLOBAL ERROR: ${details.exception}");
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => profileProvider),
        ChangeNotifierProvider(create: (_) => historyProvider),
        ChangeNotifierProvider(create: (_) => navController),
      ],
      child: const ConsumeWiseApp(),
    ),
  );
}

class ConsumeWiseApp extends StatelessWidget {
  const ConsumeWiseApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Premium Health-Tech Palette
    const primaryTeal = Color(0xFF14B8A6);
    const secondaryIndigo = Color(0xFF6366F1);
    const backgroundLight = Color(0xFFF8FAFC); // Very light grayish-blue

    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: MaterialApp(
        title: "ConsumeWise",
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          // 1. TYPOGRAPHY: Outfit provides a modern, readable geometric feel
          textTheme: GoogleFonts.outfitTextTheme(
            Theme.of(context).textTheme,
          ),
          
          // 2. COLORS: Clean, tech-forward palette
          colorScheme: ColorScheme.fromSeed(
            seedColor: primaryTeal,
            primary: primaryTeal,
            secondary: secondaryIndigo,
            background: backgroundLight,
            surface: Colors.white,
          ),
          
          scaffoldBackgroundColor: backgroundLight,
          
          // 3. UI COMPONENTS: Standardized Material 3 styling
          appBarTheme: AppBarTheme(
            backgroundColor: primaryTeal,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
            titleTextStyle: GoogleFonts.outfit(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          
          cardTheme: CardThemeData(
            elevation: 2,
            shadowColor: Colors.black12,
            surfaceTintColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryTeal,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
              elevation: 0, // Flat premium look
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: GoogleFonts.outfit(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
          ),
          
          navigationBarTheme: NavigationBarThemeData(
            height: 70,
            backgroundColor: Colors.white,
            indicatorColor: primaryTeal.withOpacity(0.1),
            labelTextStyle: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.selected)) {
                return GoogleFonts.outfit(
                  fontSize: 12, 
                  fontWeight: FontWeight.w700,
                  color: primaryTeal,
                );
              }
              return GoogleFonts.outfit(
                fontSize: 12, 
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade500,
              );
            }),
            iconTheme: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.selected)) {
                return const IconThemeData(color: primaryTeal, size: 26);
              }
              return IconThemeData(color: Colors.grey.shade400, size: 24);
            }),
          ),
        ),
        home: const AppBootstrap(),
      ),
    );
  }
}

class AppBootstrap extends StatelessWidget {
  const AppBootstrap({super.key});

  @override
  Widget build(BuildContext context) {
    return const LoginScreen();
  }
}

class BottomNavShell extends StatelessWidget {
  const BottomNavShell({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<BottomNavController>();
    const primaryTeal = Color(0xFF14B8A6);

    final pages = [
      const HomeScreen(),
      const ScanScreen(),
      const HistoryScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        switchInCurve: Curves.easeInOut,
        switchOutCurve: Curves.easeInOut,
        // Shell transition pattern for premium feel
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        child: KeyedSubtree(
          key: ValueKey(nav.index),
          child: pages[nav.index],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: nav.index,
          onDestinationSelected: (i) =>
              context.read<BottomNavController>().setIndex(i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home, color: primaryTeal),
              label: "Home",
            ),
            NavigationDestination(
              icon: Icon(Icons.qr_code_scanner_outlined),
              selectedIcon: Icon(Icons.qr_code_scanner, color: primaryTeal),
              label: "Scan",
            ),
            NavigationDestination(
              icon: Icon(Icons.history_outlined),
              selectedIcon: Icon(Icons.history, color: primaryTeal),
              label: "History",
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person, color: primaryTeal),
              label: "Profile",
            ),
          ],
        ),
      ),
    );
  }
}