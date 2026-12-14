
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/firebase_service.dart';
import '../theme/devhub_theme.dart';

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  bool checking = false;
  bool sending = false;
  String? message;
  String? error;

  String get email =>
      FirebaseAuth.instance.currentUser?.email ?? 'your email address';

  Future<void> checkVerification() async {
    setState(() {
      checking = true;
      error = null;
      message = null;
    });

    try {
      final verified =
          await FirebaseService().checkEmailVerification();

      if (!mounted) return;

      if (verified) {
        setState(() {
          message = 'Email verified successfully. Opening DevHub...';
        });
      } else {
        setState(() {
          error = 'Your email is not verified yet. Check your inbox.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Future<void> resendEmail() async {
    setState(() {
      sending = true;
      error = null;
      message = null;
    });

    try {
      await FirebaseService().resendVerificationEmail();

      if (!mounted) return;

      setState(() {
        message = 'A new verification email has been sent.';
      });
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> logout() async {
    await FirebaseService().signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              DevHubColors.panel,
              DevHubColors.bg,
              DevHubColors.panel,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Card(
                  color: DevHubColors.panel,
                  child: Padding(
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.mark_email_unread_outlined,
                          size: 76,
                          color: DevHubColors.cyan,
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Verify your email',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'We sent a verification link to:',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          email,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: DevHubColors.cyan,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Open the email and click the verification link. '
                          'Then return here and check your verification status.',
                          textAlign: TextAlign.center,
                        ),
                        if (message != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            message!,
                            style: const TextStyle(
                              color: Colors.greenAccent,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        if (error != null) ...[
                          const SizedBox(height: 16),
                          Text(
                            error!,
                            style: const TextStyle(
                              color: DevHubColors.pink,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: checking ? null : checkVerification,
                            icon: checking
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.verified_outlined),
                            label: Text(
                              checking
                                  ? 'Checking...'
                                  : 'I have verified my email',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: sending ? null : resendEmail,
                            icon: const Icon(Icons.refresh),
                            label: Text(
                              sending
                                  ? 'Sending...'
                                  : 'Resend verification email',
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: logout,
                          child: const Text('Sign out'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
