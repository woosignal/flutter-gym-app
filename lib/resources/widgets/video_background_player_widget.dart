//  WooGym
//
//  Created by Anthony Gordon.
//  2025, WooSignal Ltd. All rights reserved.
//

//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:nylo_framework/nylo_framework.dart';
import 'package:video_player/video_player.dart';

class VideoBackgroundPlayerWidget extends StatefulWidget {
  VideoBackgroundPlayerWidget({super.key, this.color, this.opacity = 0.5});

  final Color? color;
  final double opacity;

  @override
  State<VideoBackgroundPlayerWidget> createState() =>
      _VideoBackgroundPlayerWidgetState();
}

class _VideoBackgroundPlayerWidgetState
    extends NyState<VideoBackgroundPlayerWidget> {
  VideoPlayerController? _controller;

  @override
  get init => () async {
    try {
      VideoPlayerController controller =
          // VideoPlayerController.asset(Uri.encodeFull(getAsset('videos/' + getEnv('APP_HERO_VIDEO'))));
          VideoPlayerController.asset(getAsset('videos/' + getEnv('APP_HERO_VIDEO')));
      _controller = controller;
      await controller.initialize();
      await controller.setVolume(0.0);
      await controller.setLooping(true);
      await controller.play();
    } catch (e) {
      // A missing or unplayable APP_HERO_VIDEO must not take the landing page
      // down with it - `view()` falls back to an empty background.
      NyLogger.error("VideoBackgroundPlayerWidget could not start: $e");
    }
  };

  /// Release the player, otherwise it keeps decoding after the landing page is
  /// popped (e.g. when the user navigates to Login or Register).
  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget view(BuildContext context) {
    VideoPlayerController? controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return SizedBox.shrink();
    }
    return Container(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: controller.value.size.width,
          height: controller.value.size.height,
          child: Opacity(
            opacity: widget.opacity,
            child: VideoPlayer(controller),
          ),
        ),
      ),
    ).animate().fadeIn(duration: Duration(seconds: 1));
  }
}
