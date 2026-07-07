import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wargency_app/ui/widgets/auth/password_strength_indicator.dart';

void main() {
  group('PasswordStrengthIndicator', () {
    testWidgets('shows nothing for empty password', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PasswordStrengthIndicator(password: ''),
          ),
        ),
      );

      // Should not show any widgets
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Password strength:'), findsNothing);
    });

    testWidgets('shows weak indicator for short password',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PasswordStrengthIndicator(password: 'weak'),
          ),
        ),
      );

      // Should show progress indicator
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      // Should show weak label
      expect(find.text('Weak'), findsOneWidget);
    });

    testWidgets('shows strong indicator for strong password',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PasswordStrengthIndicator(password: 'VeryStrong@123!'),
          ),
        ),
      );

      // Should show progress indicator
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      // Should show strong label
      expect(find.text('Strong'), findsOneWidget);
    });

    testWidgets('shows fair indicator for medium password',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PasswordStrengthIndicator(password: 'Medium123'),
          ),
        ),
      );

      // Should show progress indicator
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      // Should show fair or good label
      expect(
        find.byWidgetPredicate((widget) =>
            widget is Text &&
            (widget.data == 'Fair' || widget.data == 'Good')),
        findsOneWidget,
      );
    });

    testWidgets('hides label when showLabel is false',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PasswordStrengthIndicator(
              password: 'VeryStrong@123!',
              showLabel: false,
            ),
          ),
        ),
      );

      // Should show progress indicator
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      // Should not show label
      expect(find.text('Password strength:'), findsNothing);
    });
  });
}
