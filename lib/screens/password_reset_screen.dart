import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key});

  @override
  State<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

class _PasswordResetScreenState
    extends State<PasswordResetScreen> {
  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController _passwordController =
  TextEditingController();

  final TextEditingController _confirmPasswordController =
  TextEditingController();

  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // STATE
  // ============================================================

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

    // ==========================================================
    // VALIDATION
    // ==========================================================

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
      // SUCCESS MESSAGE
      // ========================================================

      _showMessage(
        'Password changed successfully!',
      );

      // ========================================================
      // SIGN OUT
      //
      // This makes the user log in again with the
      // new password.
      // ========================================================

      await _supabase.auth.signOut();

      if (!mounted) return;

      // ========================================================
      // RETURN TO LOGIN
      // ========================================================

      Navigator.popUntil(
        context,
            (route) => route.isFirst,
      );
    } on AuthException catch (e) {
      debugPrint(
        'Password update error: ${e.message}',
      );

      if (!mounted) return;

      _showMessage(
        e.message,
      );
    } catch (e) {
      debugPrint(
        'Password update error: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Could not change your password.\n\n$e',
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

  void _showMessage(String message) {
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
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reset Password',
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding:
          const EdgeInsets.all(24),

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
                Icons.lock_reset_outlined,
                size: 80,
              ),

              const SizedBox(
                height: 20,
              ),

              // ==================================================
              // TITLE
              // ==================================================

              const Text(
                'Create New Password',

                textAlign:
                TextAlign.center,

                style: TextStyle(
                  fontSize: 28,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 12,
              ),

              const Text(
                'Enter a new password for your account.',

                textAlign:
                TextAlign.center,

                style: TextStyle(
                  fontSize: 16,
                ),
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

                enabled:
                !_isLoading,

                obscureText:
                _obscurePassword,

                textInputAction:
                TextInputAction.next,

                decoration:
                InputDecoration(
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
                height: 16,
              ),

              // ==================================================
              // CONFIRM PASSWORD
              // ==================================================

              TextField(
                controller:
                _confirmPasswordController,

                enabled:
                !_isLoading,

                obscureText:
                _obscureConfirmPassword,

                textInputAction:
                TextInputAction.done,

                onSubmitted: (_) {
                  if (!_isLoading) {
                    _updatePassword();
                  }
                },

                decoration:
                InputDecoration(
                  labelText:
                  'Confirm Password',

                  hintText:
                  'Enter password again',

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
                height: 12,
              ),

              // ==================================================
              // PASSWORD REQUIREMENT
              // ==================================================

              const Text(
                'Password must contain at least 6 characters.',

                style: TextStyle(
                  fontSize: 13,
                ),
              ),

              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // UPDATE BUTTON
              // ==================================================

              SizedBox(
                height: 52,

                child:
                ElevatedButton.icon(
                  onPressed:
                  _isLoading
                      ? null
                      : _updatePassword,

                  icon:
                  _isLoading
                      ? const SizedBox(
                    height: 22,
                    width: 22,

                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(
                    Icons
                        .lock_reset_outlined,
                  ),

                  label:
                  Text(
                    _isLoading
                        ? 'Updating...'
                        : 'Change Password',

                    style:
                    const TextStyle(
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

              // ==================================================
              // INFORMATION
              // ==================================================

              const Text(
                'After changing your password, you will be '
                    'signed out and returned to the login screen. '
                    'Sign in again using your new password.',

                textAlign:
                TextAlign.center,

                style: TextStyle(
                  fontSize: 14,
                ),
              ),

              const SizedBox(
                height: 30,
              ),
            ],
          ),
        ),
      ),
    );
  }
}