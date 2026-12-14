import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import '../providers/app_provider.dart';
import '../services/firebase_service.dart';
import '../services/account_deletion_service.dart';
import '../widgets/neon_card.dart';
import 'auth_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _deleting = false;

  Future<void> _exitToLogin({required bool isDemo}) async {
    if (!isDemo) {
      await FirebaseService().signOut();
    }

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account permanently?'),
        content: const Text(
          'This action cannot be undone. Your profile and personal account '
          'data will be deleted. Shared conversations and messages will '
          'be preserved, but you will be removed from their member lists.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.red,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final passwordController = TextEditingController();

    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Verify your identity'),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Account password',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            Navigator.pop(dialogContext, value);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            onPressed: () {
              Navigator.pop(
                dialogContext,
                passwordController.text,
              );
            },
            child: const Text('Delete permanently'),
          ),
        ],
      ),
    );

    passwordController.dispose();

    if (password == null || password.isEmpty || !mounted) return;

    setState(() => _deleting = true);

    try {
      await AccountDeletionService().deleteAccount(
        password: password,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your account has been deleted.'),
        ),
      );

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
        (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Incorrect password. Your account was not deleted.';
          break;
        case 'requires-recent-login':
          message = 'Please sign in again, then retry account deletion.';
          break;
        case 'network-request-failed':
          message = 'Network error. Check your connection and try again.';
          break;
        default:
          message = e.message ?? 'Could not delete your account.';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Account deletion failed: $e'),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final user =
        Firebase.apps.isEmpty ? null : FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'PERSONALIZE YOUR SPACE',
            style: TextStyle(
              color: Color(0xFF168BFF),
              letterSpacing: 1.5,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          NeonCard(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.palette_outlined,
                    color: Color(0xFF168BFF),
                  ),
                  title: const Text('Appearance'),
                  subtitle: Text(app.isDark ? 'Neon Dark' : 'Light'),
                  trailing: Switch(
                    value: app.isDark,
                    onChanged: (_) => app.toggleTheme(),
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.language,
                    color: Color(0xFFE5253A),
                  ),
                  title: const Text('Language'),
                  subtitle: Text(
                    app.languageCode == 'ar' ? 'Ø§Ù„Ø¹Ø±Ø¨ÙŠØ©' : 'English',
                  ),
                  trailing: TextButton(
                    onPressed: app.toggleLanguage,
                    child: const Text('Switch'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          NeonCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Account',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user == null
                      ? 'Demo mode â€” cloud account is not connected.'
                      : 'Signed in as ${user.email ?? user.uid}',
                  style: const TextStyle(
                    color: Color(0xFFAFBED7),
                  ),
                ),
                const SizedBox(height: 12),
                if (user == null)
                  OutlinedButton.icon(
                    onPressed: () => _exitToLogin(isDemo: true),
                    icon: const Icon(
                      Icons.exit_to_app,
                      color: Color(0xFFE5253A),
                    ),
                    label: const Text(
                      'Exit Demo & Back to Login',
                      style: TextStyle(color: Color(0xFFE5253A)),
                    ),
                  ),
                if (user != null) ...[
                  OutlinedButton.icon(
                    onPressed:
                        _deleting ? null : () => _exitToLogin(isDemo: false),
                    icon: const Icon(Icons.logout),
                    label: const Text('Sign out'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _deleting ? null : _deleteAccount,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    icon: _deleting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.red,
                            ),
                          )
                        : const Icon(Icons.delete_forever),
                    label: Text(
                      _deleting
                          ? 'Deleting account...'
                          : 'Delete Account Permanently',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
