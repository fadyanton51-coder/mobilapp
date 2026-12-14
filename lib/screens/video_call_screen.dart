
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';

import '../services/zego_call_service.dart';

class VideoCallScreen extends StatefulWidget {
  final String? callId;
  final bool video;

  const VideoCallScreen({
    super.key,
    this.callId,
    this.video = true,
  });

  @override
  State<VideoCallScreen> createState() => _VideoCallScreenState();
}

class _VideoCallScreenState extends State<VideoCallScreen> {
  String _zegoUserId(String id) {
    final safe = id.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9_]'),
      '_',
    );

    if (safe.isEmpty) return 'developer';

    return safe.length > 32 ? safe.substring(0, 32) : safe;
  }

  String _userName(User user) {
    final displayName = user.displayName?.trim();

    if (displayName != null && displayName.isNotEmpty) {
      return displayName;
    }

    final emailName = user.email?.split('@').first.trim();

    if (emailName != null && emailName.isNotEmpty) {
      return emailName;
    }

    return 'Developer';
  }

  ZegoUIKitPrebuiltCallConfig _buildCallConfig() {
    final config = widget.video
        ? ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
        : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall();

    // Enable the top menu bar and its minimize button.
    config.topMenuBar.isVisible = true;

    if (!config.topMenuBar.buttons.contains(
      ZegoCallMenuBarButtonName.minimizingButton,
    )) {
      config.topMenuBar.buttons.insert(
        0,
        ZegoCallMenuBarButtonName.minimizingButton,
      );
    }

    return config;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || widget.callId == null || widget.callId!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Call')),
        body: const Center(
          child: Text(
            'Call information is unavailable. '
            'Start the call from a conversation.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (ZegoCallService.appSign.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Call setup required')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'ZEGO_APP_SIGN is missing. Run the app with the '
              'ZEGO_APP_SIGN dart-define value from your Zego Console.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: ZegoUIKitPrebuiltCall(
        appID: ZegoCallService.appID,
        appSign: ZegoCallService.appSign,
        userID: _zegoUserId(user.uid),
        userName: _userName(user),
        callID: widget.callId!,
        config: _buildCallConfig(),
      ),
    );
  }
}
