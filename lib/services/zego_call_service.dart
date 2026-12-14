import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';

class ZegoCallService {
  ZegoCallService._();

  static final ZegoCallService instance = ZegoCallService._();

  static const int appID = 1052632861;
  static const String appSign = String.fromEnvironment('ZEGO_APP_SIGN');

  bool _initialized = false;
  String? _initializedUserId;

  bool get isInitialized => _initialized;

  String _normalizeUserId(String userId) {
    final safeUserId = userId.trim().replaceAll(
      RegExp(r'[^a-zA-Z0-9_]'),
      '_',
    );

    if (safeUserId.isEmpty) {
      throw ArgumentError('Zego user ID cannot be empty.');
    }

    return safeUserId.length > 32
        ? safeUserId.substring(0, 32)
        : safeUserId;
  }

  Future<void> initialize({
    required String userId,
    required String userName,
  }) async {
    if (appSign.isEmpty) {
      throw StateError('ZEGO_APP_SIGN is missing.');
    }

    final normalizedId = _normalizeUserId(userId);
    final normalizedName = userName.trim().isEmpty
        ? normalizedId
        : userName.trim();

    if (_initialized && _initializedUserId == normalizedId) {
      return;
    }

    if (_initialized) {
      await dispose();
    }

    await ZegoUIKitPrebuiltCallInvitationService().init(
      appID: appID,
      appSign: appSign,
      userID: normalizedId,
      userName: normalizedName,
      plugins: [ZegoUIKitSignalingPlugin()],
      requireConfig: (ZegoCallInvitationData data) {
        final config = data.invitees.length > 1
            ? (data.type == ZegoCallType.videoCall
                ? ZegoUIKitPrebuiltCallConfig.groupVideoCall()
                : ZegoUIKitPrebuiltCallConfig.groupVoiceCall())
            : (data.type == ZegoCallType.videoCall
                ? ZegoUIKitPrebuiltCallConfig.oneOnOneVideoCall()
                : ZegoUIKitPrebuiltCallConfig.oneOnOneVoiceCall());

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
      },
    );

    _initialized = true;
    _initializedUserId = normalizedId;
  }

  Future<void> dispose() async {
    if (!_initialized) return;

    await ZegoUIKitPrebuiltCallInvitationService().uninit();

    _initialized = false;
    _initializedUserId = null;
  }
}
