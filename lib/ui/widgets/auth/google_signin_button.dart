import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wargency_app/blocs/auth/index.dart';

/// Reusable Google Sign-In button widget
class GoogleSignInButton extends StatelessWidget {
  /// Optional custom label text
  final String? label;

  /// Optional callback on press (in addition to auth event)
  final VoidCallback? onPressed;

  /// Whether the button is in loading state
  final bool isLoading;

  const GoogleSignInButton({
    super.key,
    this.label,
    this.onPressed,
    this.isLoading = false,
  });

  void _handlePressed(BuildContext context) {
    if (!isLoading) {
      context.read<AuthBloc>().add(const AuthGoogleSignInRequested());
      onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: isLoading ? null : () => _handlePressed(context),
      icon: const Icon(Icons.g_mobiledata),
      label: Text(label ?? 'Sign in with Google'),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}
