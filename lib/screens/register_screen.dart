import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // ============================================================
  // CONTROLLERS
  // ============================================================

  final TextEditingController emailController =
  TextEditingController();

  final TextEditingController passwordController =
  TextEditingController();

  // ============================================================
  // SUPABASE
  // ============================================================

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ============================================================
  // STATE
  // ============================================================

  bool isLoading = false;
  bool obscurePassword = true;

  // ============================================================
  // REGISTER USER
  // ============================================================

  Future<void> registerUser() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    // ==========================================================
    // VALIDATION
    // ==========================================================

    if (email.isEmpty) {
      _showMessage('Please enter your email.');
      return;
    }

    if (!_isValidEmail(email)) {
      _showMessage('Please enter a valid email address.');
      return;
    }

    if (password.isEmpty) {
      _showMessage('Please enter your password.');
      return;
    }

    if (password.length < 6) {
      _showMessage(
        'Password must contain at least 6 characters.',
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      // ========================================================
      // SUPABASE SIGN UP
      // ========================================================

      final response = await _supabase.auth.signUp(
        email: email,
        password: password,

        // ======================================================
        // EMAIL VERIFICATION REDIRECT
        // ======================================================
        //
        // After the user clicks the confirmation link,
        // Android will open the application using this
        // deep link.
        //
        // This MUST match the URL configured in:
        //
        // Supabase
        // → Authentication
        // → URL Configuration
        // → Redirect URLs
        //
        // ======================================================

        emailRedirectTo:
        'ai-study-assistant://auth-callback/',
      );

      final user = response.user;

      if (user == null) {
        throw Exception(
          'Account could not be created.',
        );
      }

      debugPrint(
        'Supabase registration successful.',
      );

      debugPrint(
        'User ID: ${user.id}',
      );

      debugPrint(
        'Session: ${response.session}',
      );

      if (!mounted) return;

      // ========================================================
      // EMAIL VERIFICATION REQUIRED
      // ========================================================

      if (response.session == null) {
        await _showVerificationDialog(email);
      } else {
        // ======================================================
        // EMAIL CONFIRMATION IS DISABLED
        // ======================================================

        _showMessage(
          'Account created successfully!',
        );

        await Future.delayed(
          const Duration(milliseconds: 500),
        );

        if (!mounted) return;

        Navigator.pop(context);
      }
    } on AuthException catch (e) {
      debugPrint(
        'Supabase registration error: ${e.message}',
      );

      if (!mounted) return;

      String message = e.message;

      final errorMessage =
      e.message.toLowerCase();

      if (errorMessage.contains(
        'user already registered',
      )) {
        message =
        'This email is already registered.\n'
            'Please sign in instead.';
      } else if (errorMessage.contains(
        'invalid email',
      )) {
        message =
        'Please enter a valid email address.';
      } else if (errorMessage.contains(
        'password',
      )) {
        message =
        'Password must contain at least 6 characters.';
      } else if (errorMessage.contains(
        'rate limit',
      )) {
        message =
        'Too many requests. Please try again later.';
      }

      _showMessage(message);
    } catch (e) {
      debugPrint(
        'Registration error: $e',
      );

      if (!mounted) return;

      _showMessage(
        'Registration failed.\n\n$e',
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // ============================================================
  // VALIDATE EMAIL
  // ============================================================

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    return emailRegex.hasMatch(email);
  }

  // ============================================================
  // VERIFICATION DIALOG
  // ============================================================

  Future<void> _showVerificationDialog(
      String email,
      ) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(
                Icons.mark_email_read_outlined,
                size: 30,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Verify Your Email',
                ),
              ),
            ],
          ),

          content: SingleChildScrollView(
            child: Text(
              'Your account has been created successfully.\n\n'
                  'A verification email has been sent to:\n\n'
                  '$email\n\n'
                  'Please open your email and tap '
                  '"Confirm your email".\n\n'
                  'After confirmation, return to the app '
                  'and sign in using your email and password.',
            ),
          ),

          actions: [
            // ==================================================
            // RESEND EMAIL
            // ==================================================

            TextButton(
              onPressed: () async {
                await _resendVerificationEmail(
                  email,
                );
              },
              child: const Text(
                'Resend Email',
              ),
            ),

            // ==================================================
            // GO TO LOGIN
            // ==================================================

            ElevatedButton(
              onPressed: () {
                Navigator.of(
                  dialogContext,
                ).pop();
              },
              child: const Text(
                'Go to Login',
              ),
            ),
          ],
        );
      },
    );

    if (!mounted) return;

    // ==========================================================
    // RETURN TO LOGIN
    // ==========================================================

    Navigator.pop(context);
  }

  // ============================================================
  // RESEND VERIFICATION EMAIL
  // ============================================================

  Future<void> _resendVerificationEmail(
      String email,
      ) async {
    try {
      await _supabase.auth.resend(
        type: OtpType.signup,
        email: email,
      );

      if (!mounted) return;

      _showMessage(
        'Verification email sent again.',
      );
    } on AuthException catch (e) {
      if (!mounted) return;

      _showMessage(
        e.message,
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Could not resend verification email.',
      );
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
    emailController.dispose();
    passwordController.dispose();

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
          'Create Account',
        ),
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.stretch,

            children: [
              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // TITLE
              // ==================================================

              const Text(
                'Create Your Account',
                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              const Text(
                'Create an account to start your personalized studies.',
                textAlign: TextAlign.center,
              ),

              const SizedBox(
                height: 30,
              ),

              // ==================================================
              // EMAIL
              // ==================================================

              TextField(
                controller:
                emailController,

                keyboardType:
                TextInputType.emailAddress,

                enabled:
                !isLoading,

                textInputAction:
                TextInputAction.next,

                decoration:
                const InputDecoration(
                  labelText: 'Email',

                  hintText:
                  'Enter your email address',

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
                passwordController,

                obscureText:
                obscurePassword,

                enabled:
                !isLoading,

                textInputAction:
                TextInputAction.done,

                onSubmitted:
                    (_) {
                  if (!isLoading) {
                    registerUser();
                  }
                },

                decoration:
                InputDecoration(
                  labelText: 'Password',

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
                      obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                    ),

                    onPressed:
                    isLoading
                        ? null
                        : () {
                      setState(() {
                        obscurePassword =
                        !obscurePassword;
                      });
                    },
                  ),
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              const Text(
                'Your email will be used to verify your account.',
                style: TextStyle(
                  fontSize: 13,
                ),
              ),

              const SizedBox(
                height: 24,
              ),

              // ==================================================
              // REGISTER BUTTON
              // ==================================================

              SizedBox(
                height: 52,
                width: double.infinity,

                child: ElevatedButton(
                  onPressed:
                  isLoading
                      ? null
                      : registerUser,

                  child:
                  isLoading
                      ? const SizedBox(
                    height: 24,
                    width: 24,

                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Text(
                    'Register',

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
                height: 20,
              ),

              // ==================================================
              // LOGIN
              // ==================================================

              Row(
                mainAxisAlignment:
                MainAxisAlignment.center,

                children: [
                  const Text(
                    'Already have an account?',
                  ),

                  TextButton(
                    onPressed:
                    isLoading
                        ? null
                        : () {
                      Navigator.pop(
                        context,
                      );
                    },

                    child:
                    const Text(
                      'Sign In',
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