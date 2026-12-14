
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';

import 'app_navigator.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'screens/app_shell.dart';
import 'screens/auth_screen.dart';
import 'screens/verification_screen.dart';
import 'theme/devhub_theme.dart';
import 'services/notification_service.dart';
import 'services/push_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await PushService.markBackgroundMessageDelivered(message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ZegoUIKitPrebuiltCallInvitationService()
      .setNavigatorKey(devHubNavigatorKey);

  await ZegoUIKit().initLog();

  await ZegoUIKitPrebuiltCallInvitationService().useSystemCallingUI([
    ZegoUIKitSignalingPlugin(),
  ]);

  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  try {
    await NotificationService.initialize();
  } catch (e) {
    debugPrint('Notification initialization failed: $e');
  }

  runApp(const DevHubApp());
}

class DevHubApp extends StatelessWidget {
  const DevHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider()..loadBookmarks(),
      child: Consumer<AppProvider>(
        builder: (context, app, _) => MaterialApp(
          navigatorKey: devHubNavigatorKey,
          debugShowCheckedModeBanner: false,
          title: 'GitHub DevHub',
          theme: DevHubTheme.light,
          darkTheme: DevHubTheme.dark,
          themeMode: app.isDark ? ThemeMode.dark : ThemeMode.light,
          locale: Locale(app.languageCode),
          supportedLocales: const [
            Locale('en'),
            Locale('ar'),
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          // Keep the call page alive while navigating back to the app.
          home: ZegoUIKitPrebuiltCallMiniPopScope(
            child: StreamBuilder<User?>(
              stream: FirebaseAuth.instance.userChanges(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                final user = snapshot.data;

                if (user == null) {
                  return const AuthScreen();
                }

                if (!user.emailVerified) {
                  return const VerificationScreen();
                }

                return const AppShell();
              },
            ),
          ),

          // Keep the overlay above every app screen.
          builder: (context, child) {
            return Directionality(
              textDirection: app.languageCode == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              child: Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  ZegoUIKitPrebuiltCallMiniOverlayPage(
                    contextQuery: () {
                      return devHubNavigatorKey.currentState!.context;
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
