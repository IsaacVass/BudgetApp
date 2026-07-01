import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'state/budget_state.dart';
import 'ui/dashboard_screen.dart';
import 'ui/auth_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase failed to initialize: $e");
  }
  final budgetState = BudgetState();
  runApp(MyApp(state: budgetState));
}

class MyApp extends StatelessWidget {
  final BudgetState state;

  const MyApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Budget_App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4361EE),
          primary: const Color(0xFF4361EE),
          secondary: const Color(0xFF2D6A4F),
          surface: const Color(0xFFF9FAFB),
        ),
        useMaterial3: true,
        textTheme: GoogleFonts.outfitTextTheme(
          Theme.of(context).textTheme,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final isUserLoggedIn = state.firebaseService.currentUser != null;
          if (isUserLoggedIn || state.isGuestMode) {
            return DashboardScreen(state: state);
          } else {
            return AuthScreen(state: state);
          }
        },
      ),
    );
  }
}
