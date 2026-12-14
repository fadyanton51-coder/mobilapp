# Video calling integration

The app includes a video-room entry screen but does not pretend to place a call. Real calling requires a media/signaling provider and credentials.

Recommended options:
- LiveKit Cloud (Flutter SDK + room token endpoint)
- Agora (Flutter SDK + token server)
- WebRTC directly (signaling service + STUN/TURN; TURN is essential for reliable NAT traversal)

Implementation checklist:
1. Choose provider and create a project.
2. Keep API secrets on a trusted backend (Cloud Functions or your server); never embed provider secrets in Flutter.
3. Add Android camera/microphone permissions and iOS usage descriptions.
4. Implement authenticated room-token creation, invite/accept/reject, call lifecycle, mute/camera toggles and cleanup.
5. Test two physical devices on different networks, including mobile data.

The UI currently communicates this setup requirement rather than simulating a connected call.
