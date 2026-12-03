import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/theme/app_theme.dart';

class LiveVideoPlayer extends StatefulWidget {
  const LiveVideoPlayer({super.key});

  @override
  State<LiveVideoPlayer> createState() => _LiveVideoPlayerState();
}

class _LiveVideoPlayerState extends State<LiveVideoPlayer> {
  late Future<void> _loadFuture;
  Map<String, dynamic>? _status;
  VideoPlayerController? _controller;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  Future<void> _load() async {
    final data = await I24hApiClient.instance.request('/api/live/status');
    VideoPlayerController? nextController;
    final playbackUrl = data['playback_url']?.toString();
    if (data['live'] == true && playbackUrl != null && playbackUrl.isNotEmpty) {
      nextController = VideoPlayerController.networkUrl(Uri.parse(playbackUrl));
      await nextController.initialize();
      await nextController.setLooping(false);
      await nextController.play();
    }

    if (!mounted) {
      await nextController?.dispose();
      return;
    }
    final previous = _controller;
    setState(() {
      _status = data;
      _controller = nextController;
    });
    await previous?.dispose();
  }

  void _refresh() {
    setState(() => _loadFuture = _load());
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, Color(0xFF173E72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _status?['live'] == true
                      ? Colors.redAccent
                      : Colors.white38,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _status?['live'] == true ? 'DIRECT VIDÉO' : 'I24H VIDÉO',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _refresh,
                tooltip: 'Actualiser le direct',
                icon: const Icon(Icons.refresh_rounded, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: FutureBuilder<void>(
              future: _loadFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    _controller == null) {
                  return const AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: Color(0xFF0A1930),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.gold),
                      ),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: const Color(0xFF0A1930),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            snapshot.error.toString(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                      ),
                    ),
                  );
                }
                final controller = _controller;
                if (_status?['live'] != true || controller == null) {
                  return const AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: Color(0xFF0A1930),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.videocam_off_outlined,
                              color: Colors.white70,
                              size: 38,
                            ),
                            SizedBox(height: 10),
                            Text(
                              'Aucun direct vidéo pour le moment',
                              style: TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                if (!controller.value.isInitialized) {
                  return const AspectRatio(
                    aspectRatio: 16 / 9,
                    child: ColoredBox(
                      color: Color(0xFF0A1930),
                      child: Center(
                        child: CircularProgressIndicator(color: AppColors.gold),
                      ),
                    ),
                  );
                }
                return AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: VideoPlayer(controller),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _status?['session']?['title']?.toString() ??
                'Retrouvez I24H en vidéo',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Le direct vidéo démarre ici dès que l’équipe prend l’antenne.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    );
  }
}
