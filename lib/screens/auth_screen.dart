
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/firebase_service.dart';
import '../widgets/neon_card.dart';
import '../theme/devhub_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final username = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();

  bool create = false;
  bool busy = false;
  bool obscure = true;
  String? error;

  Future<void> submit() async {
    final cleanUsername =
        username.text.trim().replaceAll('@', '').toLowerCase();
    final cleanEmail = email.text.trim();

    if (create) {
      if (!RegExp(r'^[a-z0-9_]{3,24}$').hasMatch(cleanUsername)) {
        setState(() {
          error =
              'Username must be 3–24 characters using lowercase letters, numbers, and underscores.';
        });
        return;
      }
    }

    if (cleanEmail.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(cleanEmail) ||
        password.text.length < 6) {
      setState(() {
        error = 'Enter a valid email and password (6+ characters).';
      });
      return;
    }

    setState(() {
      busy = true;
      error = null;
    });

    try {
      final service = FirebaseService();

      if (create) {
        await service.signUp(
          cleanEmail,
          password.text,
          username: cleanUsername,
        );
      } else {
        await service.signIn(
          cleanEmail,
          password.text,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() {
          error = e.message ?? 'Authentication failed.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  Future<void> resetPassword() async {
    if (email.text.trim().isEmpty) {
      setState(() => error = 'Enter your email first.');
      return;
    }

    try {
      await FirebaseService().resetPassword(email.text.trim());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Password reset email sent.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    }
  }

  @override
  void dispose() {
    username.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -110,
            right: -90,
            child: _orb(280, DevHubColors.purple),
          ),
          Positioned(
            bottom: -120,
            left: -90,
            child: _orb(300, DevHubColors.cyan),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    children: [
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: DevHubColors.panel,
                          border: Border.all(
                            color: DevHubColors.cyan,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: DevHubColors.purple.withOpacity(.6),
                              blurRadius: 32,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.code,
                          size: 46,
                          color: DevHubColors.cyan,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'GitHub DevHub',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Text(
                        'Discover • Analyze • Compare',
                        style: TextStyle(
                          color: DevHubColors.muted,
                        ),
                      ),
                      const SizedBox(height: 28),
                      NeonCard(
                        glow: DevHubColors.cyan,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              create
                                  ? 'Create your account'
                                  : 'Welcome back',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),

                            if (create) ...[
                              TextField(
                                controller: username,
                                textCapitalization:
                                    TextCapitalization.none,
                                autocorrect: false,
                                decoration: const InputDecoration(
                                  labelText: 'Username',
                                  hintText: 'e.g. mathew',
                                  prefixIcon: Icon(Icons.alternate_email),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            TextField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email address',
                                prefixIcon: Icon(Icons.email_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: password,
                              obscureText: obscure,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon:
                                    const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () {
                                    setState(() => obscure = !obscure);
                                  },
                                  icon: Icon(
                                    obscure
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                ),
                              ),
                            ),
                            if (error != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  error!,
                                  style: const TextStyle(
                                    color: DevHubColors.pink,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: busy ? null : submit,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  busy
                                      ? 'Please wait...'
                                      : create
                                          ? 'Create account'
                                          : 'Sign in',
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () {
                                      setState(() {
                                        create = !create;
                                        error = null;
                                      });
                                    },
                              child: Text(
                                create
                                    ? 'Already registered? Sign in'
                                    : 'Create an account',
                              ),
                            ),
                            if (!create)
                              TextButton(
                                onPressed:
                                    busy ? null : resetPassword,
                                child: const Text('Forgot password?'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Sign in to access GitHub DevHub.',
                        style: TextStyle(
                          color: DevHubColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orb(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withOpacity(.25),
            color.withOpacity(0),
          ],
        ),
      ),
    );
  }
}
