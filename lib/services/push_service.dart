import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app_navigator.dart';
import '../screens/conversation_screen.dart';
import 'notification_service.dart';

class PushService {
  static StreamSubscription<RemoteMessage>? _foregroundSubscription;
  static StreamSubscription<RemoteMessage>? _openedSubscription;
  static StreamSubscription<String>? _tokenSubscription;
  static bool _listenersReady = false;

  static Future<void> initializeForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission(alert: true, badge: true, sound: true);
    debugPrint('FCM permission: ${permission.authorizationStatus}');
    await NotificationService.initialize();

    if (!_listenersReady) {
      _foregroundSubscription = FirebaseMessaging.onMessage.listen((message) async {
        await _markDelivered(message);
        final notification = message.notification;
        final title = notification?.title ?? message.data['senderName']?.toString() ?? 'New DevHub message';
        final body = notification?.body ?? message.data['text']?.toString() ?? 'You received a message';
        await NotificationService.show(title, body, payload: message.data['chatId']?.toString());
      });
      _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_openFromMessage);
      _listenersReady = true;
    }

    await _saveToken(user.uid, await messaging.getToken());
    _tokenSubscription ??= messaging.onTokenRefresh.listen((token) async {
      final current = FirebaseAuth.instance.currentUser;
      if (current != null) await _saveToken(current.uid, token);
    });

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      await _markDelivered(initialMessage);
      _openFromMessage(initialMessage);
    }
  }

  static Future<void> markBackgroundMessageDelivered(RemoteMessage message) async {
    await _markDelivered(message);
  }

  static Future<void> _markDelivered(RemoteMessage message) async {
    final user = FirebaseAuth.instance.currentUser;
    final chatId = message.data['chatId']?.toString();
    final messageId = message.data['messageId']?.toString();
    final senderId = message.data['senderId']?.toString();
    if (user == null || chatId == null || messageId == null || senderId == user.uid) return;
    try {
      await FirebaseFirestore.instance
          .collection('devhub_chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .update({'deliveredTo': FieldValue.arrayUnion([user.uid])});
    } catch (e) {
      debugPrint('Could not record message delivery: $e');
    }
  }

  static void _openFromMessage(RemoteMessage message) {
    final chatId = message.data['chatId']?.toString();
    if (chatId == null || chatId.isEmpty) return;
    final isGroup = message.data['chatType'] == 'group';
    devHubNavigatorKey.currentState?.push(MaterialPageRoute(
      builder: (_) => ConversationScreen(
        chatId: chatId,
        title: message.data['chatTitle']?.toString() ?? 'Chat',
        isGroup: isGroup,
      ),
    ));
  }

  static Future<void> _saveToken(String uid, String? token) async {
    if (token == null || token.isEmpty) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('devices')
        .doc(token.hashCode.toString())
        .set({
      'token': token,
      'updatedAt': FieldValue.serverTimestamp(),
      'platform': defaultTargetPlatform.name,
    }, SetOptions(merge: true));
  }

  static Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _tokenSubscription?.cancel();
    _foregroundSubscription = null;
    _openedSubscription = null;
    _tokenSubscription = null;
    _listenersReady = false;
  }
}
