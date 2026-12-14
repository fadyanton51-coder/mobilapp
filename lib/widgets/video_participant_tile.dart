
import 'package:flutter/material.dart';

import '../theme/devhub_theme.dart';

class VideoParticipantTile extends StatelessWidget {
  final String name;
  final bool muted;
  final bool cameraOff;

  const VideoParticipantTile({
    super.key,
    required this.name,
    this.muted = false,
    this.cameraOff = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DevHubColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: DevHubColors.royalBlue.withValues(alpha: 0.5),
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Icon(
              cameraOff ? Icons.person : Icons.videocam,
              size: 48,
              color: DevHubColors.cyan,
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (muted) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.mic_off,
                      color: Colors.redAccent,
                      size: 18,
                    ),
                  ],
                  if (cameraOff) ...[
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.videocam_off,
                      color: Colors.white70,
                      size: 18,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
