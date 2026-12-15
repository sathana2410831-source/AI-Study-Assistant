import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'register_screen.dart';
import 'dashboard_screen.dart';
import 'details_screen.dart';
import 'password_reset_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() =>
      _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController _emailController =
  TextEditingController();

  final TextEditingController _passwordController =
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

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    // Listen for Supabase authentication events.
    _supabase.auth.onAuthStateChange.listen(
          (data) {
        final event = data.event;

        // --------------------------------------------------------
        // PASSWORD RECOVERY
        // --------------------------------------------------------

        if (event == AuthChangeEvent.passwordRecovery) {
          if (!mounted) return;

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
              const PasswordResetScreen(),
            ),
          );
        }
      },
    );
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<void> _signIn() async {
    final email =
    _emailController.text.trim();

    final password =
    _passwordController.text.trim();

    // ==========================================================
    // VALIDATION
    // ==========================================================

    if (email.isEmpty) {
      _showMessage(
        'Please enter your email.',
      );
      return;
    }

    if (!_isValidEmail(email)) {
      _showMessage(
        'Please enter a valid email address.',
      );
      return;
    }

    if (password.isEmpty) {
      _showMessage(
        'Please enter your password.',
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // ========================================================
      // SUPABASE LOGIN
      // ========================================================

      final response =
      await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;

      if (user == null) {
        throw Exception(
          'Login failed. User was not found.',
        );
      }

      debugPrint(
        'Login successful.',
      );

      debugPrint(
        'User ID: ${user.id}',
      );

      debugPrint(
        'Email: ${user.email}',
      );

      debugPrint(
        'Email confirmed: ${user.emailConfirmedAt}',
      );

      // ========================================================
      // CHECK EMAIL VERIFICATION
      // ========================================================

      if (user.emailConfirmedAt == null) {
        await _supabase.auth.signOut();

        if (!mounted) return;

        await _showEmailNotVerifiedDialog(
          email,
        );

        return;
      }

      // ========================================================
      // CHECK PROFILE
      // ========================================================

      final profile = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      // ========================================================
      // NEW USER
      // ========================================================

      if (profile == null) {
        debugPrint(
          'No profile found. Opening DetailsScreen.',
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) =>
            const DetailsScreen(
              isFirstTime: true,
            ),
          ),
        );

        return;
      }

      // ========================================================
      // EXISTING USER
      // ========================================================

      debugPrint(
        'Profile found. Opening Dashboard.',
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) =>
          const DashboardScreen(),
        ),
      );
    } on AuthException catch (e) {
      debugPrint(
        'Supabase login error: ${e.message}',
      );

      if (!mounted) return;

      final errorMessage =
      e.message.toLowerCase();

      String message;

      // ========================================================
      // EMAIL NOT CONFIRMED
      // ========================================================

      if (errorMessage.contains(
        'email not confirmed',
      ) ||
          errorMessage.contains(
            'email_not_confirmed',
          )) {
        message =
        'Please confirm your email before signing in.';
      }

      // ========================================================
      // INVALID LOGIN
      // ========================================================

      else if (errorMessage.contains(
        'invalid login credentials',
      )) {
        message =
        'Incorrect email or password.';
      }

      // ========================================================
      // RATE LIMIT
      // ========================================================

      else if (errorMessage.contains(
        'rate limit',
      )) {
        message =
        'Too many attempts. Please try again later.';
      }

      // ========================================================
      // OTHER AUTH ERROR
      // ========================================================

      else {
        message = e.message;
      }

      _showMessage(message);
    } on PostgrestException catch (e) {
      debugPrint(
        'Supabase profile error: ${e.message}',
      );

      if (!mounted) return;

      _showMessage(
        'Could not check your profile.\n\n'
            '${e.message}',
      );
    } catch (e) {
      debugPrint(
        'Login error: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Something went wrong.\n\n$e',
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
  // EMAIL VALIDATION
  // ============================================================

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    return emailRegex.hasMatch(email);
  }

  // ============================================================
  // EMAIL NOT VERIFIED DIALOG
  // ============================================================

  Future<void> _showEmailNotVerifiedDialog(
      String email,
      ) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.warning_amber_outlined,
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Email Not Verified',
                ),
              ),
            ],
          ),

          content: Text(
            'Your email address has not been confirmed yet.\n\n'
                'Email:\n'
                '$email\n\n'
                'Please open the verification email and tap '
                '"Confirm your email".\n\n'
                'Then return here and sign in again.',
          ),

          actions: [
            // ==================================================
            // RESEND EMAIL
            // ==================================================

            TextButton(
              onPressed: () async {
                Navigator.of(
                  dialogContext,
                ).pop();

                await _resendConfirmationEmail(
                  email,
                );
              },

              child: const Text(
                'Resend Email',
              ),
            ),

            // ==================================================
            // CLOSE
            // ==================================================

            ElevatedButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop();
              },

              child: const Text(
                'OK',
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // RESEND CONFIRMATION EMAIL
  // ============================================================

  Future<void> _resendConfirmationEmail(
      String email,
      ) async {
    if (email.isEmpty) {
      _showMessage(
        'Please enter your email first.',
      );
      return;
    }

    if (!_isValidEmail(email)) {
      _showMessage(
        'Please enter a valid email address.',
      );
      return;
    }

    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: email,
      );

      if (!mounted) return;

      _showMessage(
        'Confirmation email sent again.\n'
            'Please check your inbox.',
      );
    } on AuthException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not resend confirmation email.',
      );
    }
  }

  // ============================================================
  // FORGOT PASSWORD
  // ============================================================

  Future<void> _forgotPassword() async {
    final email =
    _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage(
        'Enter your email first.',
      );
      return;
    }

    if (!_isValidEmail(email)) {
      _showMessage(
        'Please enter a valid email address.',
      );
      return;
    }

    try {
      // ========================================================
      // SEND PASSWORD RESET EMAIL
      // ========================================================

      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo:
        'ai-study-assistant://auth-callback/',
      );

      if (!mounted) return;

      await _showPasswordResetDialog(
        email,
      );
    } on AuthException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not send password reset email.',
      );
    }
  }

  // ============================================================
  // PASSWORD RESET EMAIL SENT DIALOG
  // ============================================================

  Future<void> _showPasswordResetDialog(
      String email,
      ) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.lock_reset_outlined,
                size: 30,
              ),

              SizedBox(width: 10),

              Expanded(
                child: Text(
                  'Password Reset',
                ),
              ),
            ],
          ),

          content: Text(
            'A password reset email has been sent to:\n\n'
                '$email\n\n'
                'Open the email and tap the password reset link.\n\n'
                'The app will open the password reset screen '
                'where you can create a new password.',
          ),

          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop();
              },

              child: const Text(
                'OK',
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _showMessage(
      String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(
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
    _emailController.dispose();
    _passwordController.dispose();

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
          'AI Study Assistant',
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
              // WELCOME
              // ==================================================

              const Text(
                'Welcome Back!',

                textAlign:
                TextAlign.center,

                style: TextStyle(
                  fontSize: 28,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              const Text(
                'Sign in to continue your studies',

                textAlign:
                TextAlign.center,
              ),

              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // EMAIL
              // ==================================================

              TextField(
                controller:
                _emailController,

                keyboardType:
                TextInputType.emailAddress,

                enabled:
                !_isLoading,

                textInputAction:
                TextInputAction.next,

                decoration:
                const InputDecoration(
                  labelText: 'Email',

                  hintText:
                  'Enter your email',

                  prefixIcon:
                  Icon(
                    Icons.email_outlined,
                  ),

                  border:
                  OutlineInputBorder(),
                ),
              ),

              const SizedBox(
                height: 16,
              ),

              // ==================================================
              // PASSWORD
              // ==================================================

              TextField(
                controller:
                _passwordController,

                obscureText:
                _obscurePassword,

                enabled:
                !_isLoading,

                textInputAction:
                TextInputAction.done,

                onSubmitted: (_) {
                  if (!_isLoading) {
                    _signIn();
                  }
                },

                decoration:
                InputDecoration(
                  labelText:
                  'Password',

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
                height: 8,
              ),

              // ==================================================
              // FORGOT PASSWORD
              // ==================================================

              Align(
                alignment:
                Alignment.centerRight,

                child:
                TextButton(
                  onPressed:
                  _isLoading
                      ? null
                      : _forgotPassword,

                  child:
                  const Text(
                    'Forgot Password?',
                  ),
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              // ==================================================
              // SIGN IN
              // ==================================================

              SizedBox(
                height: 52,

                child:
                ElevatedButton(
                  onPressed:
                  _isLoading
                      ? null
                      : _signIn,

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
                    'Sign In',

                    style:
                    TextStyle(
                      fontSize: 16,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              // ==================================================
              // RESEND CONFIRMATION
              // ==================================================

              TextButton.icon(
                onPressed:
                _isLoading
                    ? null
                    : () {
                  _resendConfirmationEmail(
                    _emailController
                        .text
                        .trim(),
                  );
                },

                icon:
                const Icon(
                  Icons.email_outlined,
                ),

                label:
                const Text(
                  'Resend Confirmation Email',
                ),
              ),

              const SizedBox(
                height: 15,
              ),

              // ==================================================
              // REGISTER
              // ==================================================

              Row(
                mainAxisAlignment:
                MainAxisAlignment.center,

                children: [
                  const Text(
                    'New user?',
                  ),

                  TextButton(
                    onPressed:
                    _isLoading
                        ? null
                        : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (context) =>
                          const RegisterScreen(),
                        ),
                      );
                    },

                    child:
                    const Text(
                      'Register',
                    ),
                  ),
                ],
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