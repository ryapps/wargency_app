import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wargency_app/blocs/auth/index.dart';
import 'package:wargency_app/ui/screens/auth/signup_screen.dart';

void main() {
  group('SignupScreen', () {
    Widget createTestApp() {
      return MaterialApp(
        home: BlocProvider<AuthBloc>(
          create: (context) => AuthBloc(),
          child: const SignupScreen(),
        ),
        routes: {
          '/login': (context) => const Scaffold(body: Center(child: Text('Login'))),
          '/home': (context) => const Scaffold(body: Center(child: Text('Home'))),
          '/email-verification': (context) => const Scaffold(body: Center(child: Text('Email Verification'))),
        },
      );
    }

    testWidgets('renders signup form with name, email, password fields',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      // Verify key UI elements are present
      expect(find.text('Create Account'), findsOneWidget);
      expect(find.text('Join Wargency community'), findsOneWidget);
      expect(find.byType(TextFormField), findsWidgets);
      expect(find.text('I agree to the Terms and Conditions'), findsOneWidget);
      expect(find.text('Sign up with Google'), findsOneWidget);
    });

    testWidgets('password strength indicator shows on password input',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      // Find all text fields - password is typically the 3rd one (after name and email)
      final textFields = find.byType(TextFormField);
      expect(textFields, findsWidgets);

      // Enter a password in the 3rd field
      await tester.enterText(textFields.at(2), 'Test@12345');
      await tester.pumpAndSettle();

      // Password strength indicator should appear - look for the text or the widget containing it
      expect(find.text('Password strength:'), findsOneWidget);
    });

    testWidgets('requires terms acceptance before signup',
        (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      // Fill all fields
      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.at(0), 'John Doe'); // name
      await tester.enterText(textFields.at(1), 'john@example.com'); // email
      await tester.enterText(textFields.at(2), 'Test@12345'); // password
      await tester.enterText(textFields.at(3), 'Test@12345'); // confirm password

      // Tap create account without accepting terms
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      // Should show error message
      expect(
        find.text('Please agree to the Terms and Conditions'),
        findsOneWidget,
      );
    });

    testWidgets('password mismatch validation works', (WidgetTester tester) async {
      await tester.pumpWidget(createTestApp());

      final textFields = find.byType(TextFormField);
      await tester.enterText(textFields.at(0), 'John Doe'); // name
      await tester.enterText(textFields.at(1), 'john@example.com'); // email
      await tester.enterText(textFields.at(2), 'Test@12345'); // password
      await tester.enterText(
        textFields.at(3),
        'DifferentPassword123',
      ); // different password

      // Tap create account
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();

      // Should show password mismatch error
      expect(find.text('Passwords do not match'), findsOneWidget);
    });
  });
}
