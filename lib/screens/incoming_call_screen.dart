
import 'package:flutter/material.dart';

import '../services/call_service.dart';
import 'video_call_screen.dart';

class IncomingCallScreen extends StatefulWidget {
  final String callId;
  final String callerName;

  const IncomingCallScreen({
    super.key,
    required this.callId,
    required this.callerName,
  });

  @override
  State<IncomingCallScreen> createState() =>
      _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  final CallService calls = CallService();

  bool processing = false;

  Future<void> _rejectCall() async {
    if (processing) return;

    setState(() => processing = true);

    try {
      await calls.rejectCall(widget.callId);

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      _showError('Could not reject call: $e');
    }
  }

  Future<void> _acceptCall() async {
    if (processing) return;

    setState(() => processing = true);

    try {
      await calls.acceptCall(widget.callId);

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => VideoCallScreen(
            callId: widget.callId,
          ),
        ),
      );
    } catch (e) {
      _showError('Could not accept call: $e');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    setState(() => processing = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071226),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 52,
                  backgroundColor: Color(0xFF263B5C),
                  child: Icon(
                    Icons.person,
                    size: 52,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  widget.callerName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Incoming call...',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 38),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CallAction(
                      color: Colors.red,
                      icon: Icons.call_end,
                      label: 'Decline',
                      onPressed: processing ? null : _rejectCall,
                    ),
                    const SizedBox(width: 48),
                    _CallAction(
                      color: Colors.green,
                      icon: Icons.call,
                      label: 'Accept',
                      onPressed: processing ? null : _acceptCall,
                    ),
                  ],
                ),
                if (processing) ...[
                  const SizedBox(height: 28),
                  const CircularProgressIndicator(
                    color: Colors.white,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CallAction extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _CallAction({
    required this.color,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IconButton.filled(
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: color,
            foregroundColor: Colors.white,
            fixedSize: const Size(64, 64),
          ),
          icon: Icon(icon, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white),
        ),
      ],
    );
  }
}
