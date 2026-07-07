import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:wargency_app/core/theme/theme.dart';
import 'package:wargency_app/core/utils/logger.dart';
import 'package:wargency_app/firebase_options.dart';
import 'package:wargency_app/services/auth_service.dart';
import 'package:wargency_app/services/cloudinary_service.dart';
import 'package:wargency_app/services/fcm_service.dart';
import 'package:wargency_app/services/local_notification_service.dart';
import 'package:wargency_app/ui/screens/auth/login_screen.dart';
import 'package:wargency_app/ui/screens/auth/signup_screen.dart';
import 'package:wargency_app/ui/screens/auth/forgot_password_screen.dart';
import 'package:wargency_app/ui/screens/auth/password_reset_screen.dart';
import 'package:wargency_app/ui/screens/auth/email_verification_screen.dart';
import 'package:wargency_app/ui/screens/home_screen.dart';
import 'package:wargency_app/ui/screens/splash_screen.dart';

import 'blocs/index.dart';
import 'config/app_config.dart';
import 'config/firebase_config.dart';
import 'config/hive_config.dart';
import 'services/cache_service.dart';
import 'services/firebase_service.dart' as custom_firebase;
import 'services/offline_sync_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Set up background message handler (must be before app runs)
  await FCMService.setupBackgroundMessageHandler();

  try {
    // Load environment variables
    await dotenv.load(fileName: '.env');

    // Set app environment (defaults to development)
    AppConfig.setEnvironment(AppEnvironment.development);

    AppLogger.info('MAIN', 'Initializing app...');

    // Initialize Hive database for local caching
    await HiveConfig.initialize();

    final cloudinaryService = CloudinaryService();
    await cloudinaryService.initialize();

    // Initialize Firebase
    final firebaseService = custom_firebase.FirebaseService();
    await firebaseService.initialize();

    await AuthService().initializeGoogleSignIn();

    // Initialize local notifications (before FCM to ensure UI ready)
    final localNotificationService = LocalNotificationService();
    await localNotificationService.initialize();

    // Initialize Firebase Cloud Messaging
    final fcmService = FCMService();
    await fcmService.initialize();

    // Initialize offline sync service for offline support
    final cacheService = CacheService();
    final offlineSyncService = OfflineSyncService(cacheService: cacheService);
    offlineSyncService.startSyncListener();

    AppLogger.info('MAIN', 'App initialization complete');
  } catch (e, stackTrace) {
    AppLogger.critical(
      'MAIN',
      'Failed to initialize app',
      exception: e,
      stackTrace: stackTrace,
    );
    rethrow;
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (context) => AuthBloc()..add(const AuthCheckStatusRequested()),
        ),
        BlocProvider<UserBloc>(
          create: (context) => UserBloc(),
        ),
        BlocProvider<ConnectivityBloc>(
          create: (context) => ConnectivityBloc(),
        ),
      ],
      child: MaterialApp(
        title: 'Wargency',
        theme: AppTheme.light,  
        home: const _AppRoot(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignupScreen(),
          '/home': (context) => const HomeScreen(),
          '/forgot-password': (context) => const ForgotPasswordScreen(),
          '/email-verification': (context) {
            final email = ModalRoute.of(context)?.settings.arguments as String?;
            return EmailVerificationScreen(
              email: email ?? 'your email',
            );
          },
          '/password-reset': (context) {
            final resetCode = ModalRoute.of(context)?.settings.arguments as String?;
            return PasswordResetScreen(
              resetCode: resetCode ?? '',
            );
          },
        },
      ),
    );
  }
}

/// Root widget that displays the appropriate screen based on auth state
class _AppRoot extends StatefulWidget {
  const _AppRoot();

  @override
  State<_AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<_AppRoot> {
  bool _showSplashMinimumDuration = true;

  @override
  void initState() {
    super.initState();
    // Hold splash screen for 3 seconds minimum
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() => _showSplashMinimumDuration = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        // Always show splash for minimum 3 seconds
        if (_showSplashMinimumDuration) {
          return const SplashScreen();
        }

        // After 3 seconds, show appropriate screen based on auth state
        if (state is AuthInitial || state is AuthLoading) {
          return const SplashScreen();
        } else if (state is AuthAuthenticated) {
          return const HomeScreen();
        } else if (state is AuthEmailVerificationRequired) {
          return EmailVerificationScreen(email: state.email);
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}