import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../core/theme/app_theme.dart';

class ReplayVideoTile extends StatefulWidget {
  const ReplayVideoTile({
    super.key,
    required this.title,
    required this.playbackUrl,
    this.thumbnailUrl,
    this.subtitle,
  });

  final String title;
  final String playbackUrl;
  final String? thumbnailUrl;
  final String? subtitle;

  @override
  State<ReplayVideoTile> createState() => _ReplayVideoTileState();
}

class _ReplayVideoTileState extends State<ReplayVideoTile> {
  VideoPlayerController? _controller;
  bool _loading = false;
  String? _error;

  Future<void> _play() async {
    if (_loading) return;
    final existing = _controller;
    if (existing != null && existing.value.isInitialized) {
      if (existing.value.isPlaying) {
        await existing.pause();
      } else {
        await existing.play();
      }
      if (mounted) setState(() {});
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final controller =
          VideoPlayerController.networkUrl(Uri.parse(widget.playbackUrl));
      await controller.initialize();
      await controller.setLooping(false);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Lecture impossible pour le moment.';
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller?.value.isInitialized == true;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: widget.playbackUrl.isEmpty ? null : _play,
            child: AspectRatio(
              aspectRatio: ready ? controller!.value.aspectRatio : 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  if (ready)
                    VideoPlayer(controller!)
                  else if (widget.thumbnailUrl != null)
                    Image.network(
                      widget.thumbnailUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const ColoredBox(color: AppColors.navy),
                    )
                  else
                    const ColoredBox(color: AppColors.navy),
                  if (!ready || controller!.value.isPlaying == false)
                    Center(
                      child: _loading
                          ? const CircularProgressIndicator(
                              color: AppColors.gold,
                            )
                          : const CircleAvatar(
                              radius: 27,
                              backgroundColor: AppColors.gold,
                              child: Icon(
                                Icons.play_arrow_rounded,
                                color: AppColors.navy,
                                size: 34,
                              ),
                            ),
                    ),
                  if (_error != null)
                    Positioned(
                      left: 10,
                      right: 10,
                      bottom: 8,
                      child: Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          shadows: [Shadow(blurRadius: 6)],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                if (widget.subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.subtitle!,
                    style: const TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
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
