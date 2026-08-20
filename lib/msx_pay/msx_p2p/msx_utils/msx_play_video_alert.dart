import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:video_player/video_player.dart';

///仅仅展示图片dialog
Future<String?> playVideoDialog(BuildContext context, {String? filePath}) {
  return showDialog(
    barrierColor: Colors.black.withOpacity(0.8),
    context: context,
    builder: (context) {
      return Center(
        child: MSXPlayVideoWidget(netPath: filePath),
      );
    },
  );
}

class MSXPlayVideoWidget extends StatefulWidget {
  const MSXPlayVideoWidget({super.key, this.netPath});

  final String? netPath;

  @override
  State<MSXPlayVideoWidget> createState() => MSX_PlayVideoWidgetState();
}

class MSX_PlayVideoWidgetState extends State<MSXPlayVideoWidget> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        VideoPlayerController.networkUrl(Uri.parse(widget.netPath ?? ''))
          ..initialize().then((_) {
            setState(() {});
            _controller.play();
          });
  }

  @override
  void dispose() {
    super.dispose();
    _controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapUp: (value) {
        context.popHybrid();
      },
      child: Center(
        child: _controller.value.isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const CircularProgressIndicator(),
      ),
    );
  }
}
