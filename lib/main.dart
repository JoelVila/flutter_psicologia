import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:psicologia_app/providers/auth_provider.dart';
import 'package:psicologia_app/providers/theme_provider.dart';
import 'package:psicologia_app/screens/welcome_screen.dart';
import 'package:psicologia_app/screens/account_type_screen.dart';
import 'package:psicologia_app/screens/login_screen.dart';
import 'package:psicologia_app/screens/register_screen.dart';
import 'package:psicologia_app/screens/patient_home_screen.dart';
import 'package:psicologia_app/screens/psychologist_home_screen.dart';
import 'package:psicologia_app/screens/appointment_details_screen.dart';
import 'package:psicologia_app/screens/payment_success_screen.dart';
import 'package:psicologia_app/screens/forgot_password_screen.dart';
import 'package:psicologia_app/screens/reset_password_screen.dart';
import 'package:psicologia_app/models/cita.dart';

import 'package:psicologia_app/screens/psychologist_rates_screen.dart';
import 'package:psicologia_app/screens/psychologist_payment_screen.dart';
import 'package:psicologia_app/screens/biometric_verification_screen.dart';
import 'package:psicologia_app/screens/ocr_verification_screen.dart';
import 'package:psicologia_app/screens/psychologist_onboarding_screen.dart';
import 'package:psicologia_app/screens/support_tickets_screen.dart';
import 'package:psicologia_app/screens/matching_quiz_screen.dart';
import 'package:psicologia_app/screens/notifications_inbox_screen.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:psicologia_app/services/notification_service.dart';
import 'dart:async';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar localización para fechas
  await initializeDateFormatting('es_ES', null);

  // Inicializar Notificaciones
  await NotificationService.initialize();

  // Configurar Stripe con la llave pública
  Stripe.publishableKey =
      'pk_test_51SwVvnLfIPr6ez4jS8UqOQ6vC9W2B00O9qM9QGf'; // Llave estimada del backend

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription? _linkSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _handleIncomingLinks();

    // Sync FCM token on startup for users already logged in (e.g. after app restart)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAuthenticated) {
        authProvider.syncFcmToken();
      }
    });
  }

  void _handleIncomingLinks() {
    // Handle deep links when app is already running
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    debugPrint('AppLifecycleState changed to: $state');

    if (state == AppLifecycleState.paused) {
      debugPrint('App is in background');
    } else if (state == AppLifecycleState.resumed) {
      debugPrint('App is in foreground - Refreshing connection');
      // Refresh auth profile to verify connection survives background
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.isAuthenticated) {
        authProvider.obtenerPerfil();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          navigatorKey: navigatorKey,
          title: 'MindConnect',
          debugShowCheckedModeBanner: false,
          themeMode: themeProvider.themeMode,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E5EFF),
              brightness: Brightness.light,
              primary: const Color(0xFF1E5EFF),
              secondary: const Color(0xFF3B82F6),
              tertiary: const Color(0xFF8B5CF6),
              surface: Colors.white,
              onSurface: const Color(0xFF1E293B),
            ).copyWith(
              surface: const Color(0xFFF5F7FA),
              onSurface: const Color(0xFF1E293B),
            ),
            scaffoldBackgroundColor: const Color(0xFFF5F7FA),
            cardTheme: const CardThemeData(
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              foregroundColor: Color(0xFF1E293B),
              elevation: 0,
              centerTitle: true,
              iconTheme: IconThemeData(color: Color(0xFF1E293B)),
            ),
            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Color(0xFF1E293B)),
              bodyMedium: TextStyle(color: Color(0xFF1E293B)),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              hintStyle: TextStyle(color: Colors.grey[500]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E5EFF),
              brightness: Brightness.dark,
              primary: const Color(0xFF1E5EFF),
              surface: const Color(0xFF1E293B),
              onSurface: const Color(0xFFE2E8F0), // Más suave que blanco puro
            ).copyWith(
              surface: const Color(0xFF0F172A),
              onSurface: const Color(0xFFE2E8F0),
            ),
            scaffoldBackgroundColor: const Color(0xFF0F172A),
            cardTheme: const CardThemeData(
              color: Color(0xFF1E293B),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.transparent,
              foregroundColor: Color(0xFFE2E8F0),
              elevation: 0,
              centerTitle: true,
              iconTheme: IconThemeData(color: Color(0xFFE2E8F0)),
            ),
            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Color(0xFFE2E8F0)),
              bodyMedium: TextStyle(color: Color(0xFFE2E8F0)),
              titleLarge: TextStyle(color: Color(0xFFE2E8F0)),
              titleMedium: TextStyle(color: Color(0xFFE2E8F0)),
              headlineSmall: TextStyle(color: Color(0xFFE2E8F0)),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF1E293B),
              hintStyle: TextStyle(color: Colors.grey[500]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          initialRoute: '/',
          onGenerateRoute: (settings) {
            if (settings.name?.startsWith('psicologiaapp://payment/success') ??
                false) {
              final uri = Uri.parse(settings.name!);
              final sessionId = uri.queryParameters['session_id'];
              if (sessionId != null) {
                return MaterialPageRoute(
                  builder: (_) => PaymentSuccessScreen(sessionId: sessionId),
                );
              }
            }
            return null;
          },
          routes: {
            '/': (context) => const WelcomeScreen(),
            '/account-type': (context) => const AccountTypeScreen(),
            '/login': (context) => const LoginScreen(),
            '/register': (context) => const RegisterScreen(),
            '/patient_home': (context) => const PatientHomeScreen(),
            '/psychologist-home': (context) => const PsychologistHomeScreen(),
            '/psychologist-onboarding': (context) =>
                const PsychologistOnboardingScreen(),
            '/psychologist-rates': (context) {
              final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>;
              return PsychologistRatesScreen(registrationData: args);
            },
            '/psychologist-payment': (context) {
              final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>;
              return PsychologistPaymentScreen(registrationData: args);
            },
            '/biometric-verification': (context) {
              final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>;
              return BiometricVerificationScreen(registrationData: args);
            },
            '/ocr-verification': (context) {
              final args = ModalRoute.of(context)!.settings.arguments
                  as Map<String, dynamic>;
              return OcrVerificationScreen(arguments: args);
            },
            '/appointment-details': (context) {
              final cita = ModalRoute.of(context)!.settings.arguments as Cita;
              return AppointmentDetailsScreen(cita: cita);
            },
            '/forgot-password': (context) {
              return const ForgotPasswordScreen();
            },
            '/reset-password': (context) {
              return const ResetPasswordScreen();
            },
            '/support-tickets': (context) => const SupportTicketsScreen(),
            '/matching-quiz': (context) => const MatchingQuizScreen(),
            '/notifications-inbox': (context) =>
                const NotificationsInboxScreen(),
          },
        );
      },
    );
  }
}
