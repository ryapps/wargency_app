import 'package:flutter/material.dart';

/// Reusable password strength indicator widget
class PasswordStrengthIndicator extends StatelessWidget {
  /// The password text to evaluate
  final String password;

  /// Height of the progress bar
  final double height;

  /// Whether to show the label text
  final bool showLabel;

  const PasswordStrengthIndicator({
    super.key,
    required this.password,
    this.height = 4,
    this.showLabel = true,
  });

  /// Calculate password strength (0-100)
  int _getPasswordStrength(String password) {
    int strength = 0;

    if (password.isEmpty) return 0;

    // Length checks
    if (password.length >= 8) strength += 20;
    if (password.length >= 12) strength += 10;

    // Character type checks
    if (password.contains(RegExp(r'[a-z]'))) strength += 15;
    if (password.contains(RegExp(r'[A-Z]'))) strength += 15;
    if (password.contains(RegExp(r'[0-9]'))) strength += 20;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength += 20;

    return strength.clamp(0, 100);
  }

  /// Get password strength label
  String _getPasswordStrengthLabel(String password) {
    int strength = _getPasswordStrength(password);
    if (strength == 0) return '';
    if (strength < 40) return 'Weak';
    if (strength < 70) return 'Fair';
    if (strength < 90) return 'Good';
    return 'Strong';
  }

  /// Get password strength color
  Color _getPasswordStrengthColor(String password) {
    int strength = _getPasswordStrength(password);
    if (strength == 0) return Colors.transparent;
    if (strength < 40) return Colors.red;
    if (strength < 70) return Colors.orange;
    if (strength < 90) return Colors.yellow[700]!;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: _getPasswordStrength(password) / 100,
            backgroundColor: Colors.grey[300],
            valueColor: AlwaysStoppedAnimation(
              _getPasswordStrengthColor(password),
            ),
            minHeight: height,
          ),
        ),
        if (showLabel)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Password strength: ${_getPasswordStrengthLabel(password)}',
              style: TextStyle(
                fontSize: 12,
                color: _getPasswordStrengthColor(password),
              ),
            ),
          ),
      ],
    );
  }
}
