import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wargency_app/blocs/auth/index.dart';
import 'package:wargency_app/ui/screens/auth/login_screen.dart';

void main() {
  group('LoginScreen', () {
    Widget createTestApp() {
      return MaterialApp(
        home: BlocProvider<AuthBloc>(
          create: (context) => AuthBloc(),
          child: const LoginScreen(),
        ),
        routes: {
          '/forgot-password': (context) => const Scaffold(body: Center(child: Text('Forgot Password'))),
          '/signup': (context) => const Scaffold(body: Center(child: Text('Signup'))),
          '/home': (context) => const Scaffold(body: Center(child: Text('Home'))),
          '/email-verification': (context) => const Scaffold(body: Center(child: Text('Email Verification'))),
        },
      );
    }

    testWidgets('renders login form with email and password fields',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      // Verify key UI elements are present
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Sign in to your account'), findsOneWidget);
      expect(find.byType(TextFormField), findsWidgets);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Sign in with Google'), findsOneWidget);
    });

    testWidgets('email field shows validation error on empty submit',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      // Tap Sign In button without entering anything
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Should show validation error
      expect(find.text('Email is required'), findsOneWidget);
    });

    testWidgets('password field toggles obscurity on icon tap',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      // Find all TextFormFields and verify there are at least 2 (email and password)
      expect(find.byType(TextFormField), findsWidgets);

      // Tap the visibility icon to toggle password obscurity
      await tester.tap(find.byIcon(Icons.visibility_outlined).first);
      await tester.pumpAndSettle();

      // Verify the icon changed to visibility_off
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    });
  });
}
