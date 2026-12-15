import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState
    extends State<ForgotPasswordScreen> {
  final TextEditingController _passwordController =
  TextEditingController();

  final TextEditingController _confirmPasswordController =
  TextEditingController();

  final SupabaseClient _supabase =
      Supabase.instance.client;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // ============================================================
  // UPDATE PASSWORD
  // ============================================================

  Future<void> _updatePassword() async {
    final password =
    _passwordController.text.trim();

    final confirmPassword =
    _confirmPasswordController.text.trim();

    if (password.isEmpty) {
      _showMessage(
        'Please enter your new password.',
      );
      return;
    }

    if (password.length < 6) {
      _showMessage(
        'Password must contain at least 6 characters.',
      );
      return;
    }

    if (confirmPassword.isEmpty) {
      _showMessage(
        'Please confirm your new password.',
      );
      return;
    }

    if (password != confirmPassword) {
      _showMessage(
        'Passwords do not match.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // ========================================================
      // UPDATE SUPABASE PASSWORD
      // ========================================================

      await _supabase.auth.updateUser(
        UserAttributes(
          password: password,
        ),
      );

      if (!mounted) return;

      // ========================================================
      // SUCCESS
      // ========================================================

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title: const Text(
              'Password Updated',
            ),
            content: const Text(
              'Your password has been changed successfully.\n\n'
                  'You can now sign in using your new password.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();

                  // Sign out the recovery session.
                  await _supabase.auth.signOut();

                  if (!mounted) return;

                  // Return to login.
                  Navigator.of(context).popUntil(
                        (route) => route.isFirst,
                  );
                },
                child: const Text(
                  'Go to Login',
                ),
              ),
            ],
          );
        },
      );
    } on AuthException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not update password. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
      String message,
      ) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
      BuildContext context,
      ) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reset Password',
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),

          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.stretch,

            children: [
              const SizedBox(
                height: 40,
              ),

              // ==================================================
              // ICON
              // ==================================================

              const Icon(
                Icons.lock_reset,
                size: 70,
              ),

              const SizedBox(
                height: 25,
              ),

              // ==================================================
              // TITLE
              // ==================================================

              const Text(
                'Create New Password',

                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 12,
              ),

              const Text(
                'Enter a new password for your account.',

                textAlign: TextAlign.center,
              ),

              const SizedBox(
                height: 35,
              ),

              // ==================================================
              // NEW PASSWORD
              // ==================================================

              TextField(
                controller:
                _passwordController,

                obscureText:
                _obscurePassword,

                enabled:
                !_isLoading,

                decoration: InputDecoration(
                  labelText:
                  'New Password',

                  hintText:
                  'At least 6 characters',

                  prefixIcon:
                  const Icon(
                    Icons.lock_outline,
                  ),

                  border:
                  const OutlineInputBorder(),

                  suffixIcon:
                  IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),

                    onPressed:
                    _isLoading
                        ? null
                        : () {
                      setState(() {
                        _obscurePassword =
                        !_obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(
                height: 18,
              ),

              // ==================================================
              // CONFIRM PASSWORD
              // ==================================================

              TextField(
                controller:
                _confirmPasswordController,

                obscureText:
                _obscureConfirmPassword,

                enabled:
                !_isLoading,

                decoration: InputDecoration(
                  labelText:
                  'Confirm New Password',

                  prefixIcon:
                  const Icon(
                    Icons.lock_outline,
                  ),

                  border:
                  const OutlineInputBorder(),

                  suffixIcon:
                  IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),

                    onPressed:
                    _isLoading
                        ? null
                        : () {
                      setState(() {
                        _obscureConfirmPassword =
                        !_obscureConfirmPassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(
                height: 28,
              ),

              // ==================================================
              // UPDATE PASSWORD BUTTON
              // ==================================================

              SizedBox(
                height: 52,

                child: ElevatedButton(
                  onPressed:
                  _isLoading
                      ? null
                      : _updatePassword,

                  child:
                  _isLoading
                      ? const SizedBox(
                    height: 24,
                    width: 24,
                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Update Password',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              const Text(
                'Your new password must contain at least 6 characters.',

                textAlign:
                TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}