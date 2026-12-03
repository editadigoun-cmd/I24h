import 'package:flutter/material.dart';
import 'package:rtmp_streaming/rtmp_streaming.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/theme/app_theme.dart';

class AnimateurLiveScreen extends StatefulWidget {
  const AnimateurLiveScreen({super.key});

  @override
  State<AnimateurLiveScreen> createState() => _AnimateurLiveScreenState();
}

class _AnimateurLiveScreenState extends State<AnimateurLiveScreen> {
  CameraController? _camera;
  List<dynamic> _cameras = [];
  int _cameraIndex = 0;
  bool _cameraReady = false;
  String? _rtmpUrl;
  String? _streamKey;
  String? _error;
  bool _busy = true;
  bool _streaming = false;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    _initializeStudio();
  }

  Future<void> _initializeStudio() async {
    try {
      final credentials =
          await I24hApiClient.instance.request('/api/live/credentials');
      final permissions = await [Permission.camera, Permission.microphone].request();
      if (permissions[Permission.camera]?.isGranted != true || permissions[Permission.microphone]?.isGranted != true) {
        throw Exception('Autorisez la caméra et le microphone pour lancer le direct.');
      }
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('Aucune caméra détectée sur cet appareil.');
      }
      final controller = CameraController(
        ResolutionPreset.high,
        enableAudio: true,
      );
      await controller.initialize(cameras.first);
      await controller.setAudioSettings(128 * 1024);
      await controller.setVideoSettings(
        bitrate: 1500 * 1024,
        width: 1280,
        height: 720,
      );
      await controller.setFrameRate(30);

      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameras = cameras;
        _cameraReady = true;
        _rtmpUrl = credentials['rtmp_url']?.toString();
        _streamKey = credentials['stream_key']?.toString();
        _busy = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _busy = false;
        });
      }
    }
  }

  Future<void> _startLive() async {
    final camera = _camera;
    final baseUrl = _rtmpUrl;
    final key = _streamKey;
    if (camera == null || baseUrl == null || key == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await camera.startVideoStreaming(
        '$baseUrl$key',
        protocol: StreamingProtocol.rtmp,
      );
      await I24hApiClient.instance.request(
        '/api/live/start',
        method: 'POST',
        body: {'title': 'I24H — Direct vidéo'},
      );
      if (mounted) {
        setState(() {
          _streaming = true;
          _busy = false;
        });
      }
    } catch (e) {
      try {
        await camera.stopVideoStreaming();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _error = 'Impossible de démarrer le direct : $e';
          _busy = false;
        });
      }
    }
  }

  Future<void> _stopLive() async {
    final camera = _camera;
    setState(() => _busy = true);
    try {
      await camera?.stopVideoStreaming();
      await I24hApiClient.instance.request('/api/live/end', method: 'POST');
      if (mounted) {
        setState(() {
          _streaming = false;
          _busy = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Arrêt du direct à vérifier : $e';
          _busy = false;
        });
      }
    }
  }

  Future<void> _toggleMicrophone() async {
    final camera = _camera;
    if (camera == null || !_streaming) return;
    final nextMuted = !_muted;
    await camera.setAudioMuted(nextMuted);
    if (mounted) setState(() => _muted = nextMuted);
  }

  Future<void> _switchCamera() async {
    try {
      if (_camera == null || _cameras.length < 2) return;
      _cameraIndex = (_cameraIndex + 1) % _cameras.length;
      await _camera!.switchCamera(_cameras[_cameraIndex].name);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Changement de caméra impossible : $e');
      }
    }
  }

  @override
  void dispose() {
    final camera = _camera;
    if (_streaming) {
      camera?.stopVideoStreaming();
      I24hApiClient.instance.request('/api/live/end', method: 'POST');
    }
    camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text(
          'Studio vidéo I24H',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w900,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Diffusez en direct avec la caméra et le microphone de votre téléphone.',
          style: TextStyle(color: AppColors.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: camera != null && _cameraReady
                ? CameraPreview(camera)
                : ColoredBox(
                    color: AppColors.ink,
                    child: Center(
                      child: _busy
                          ? const CircularProgressIndicator(
                              color: AppColors.gold,
                            )
                          : const Icon(
                              Icons.videocam_off_outlined,
                              color: Colors.white70,
                              size: 48,
                            ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: _streaming ? Colors.redAccent : AppColors.muted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _streaming ? 'DIFFUSION EN COURS' : 'STUDIO PRÊT',
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
            ),
            if (camera != null && camera.value.isInitialized == true)
              IconButton.filledTonal(
                onPressed: _switchCamera,
                tooltip: 'Changer de caméra',
                icon: const Icon(Icons.cameraswitch_rounded),
              ),
            const SizedBox(width: 6),
            IconButton.filledTonal(
              onPressed: _streaming ? _toggleMicrophone : null,
              tooltip: _muted ? 'Réactiver le micro' : 'Couper le micro',
              icon: Icon(
                _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 54,
          child: FilledButton.icon(
            onPressed: _busy
                ? null
                : (_streaming ? _stopLive : _startLive),
            style: FilledButton.styleFrom(
              backgroundColor:
                  _streaming ? AppColors.danger : AppColors.navy,
              foregroundColor: Colors.white,
            ),
            icon: Icon(
              _streaming ? Icons.stop_circle_outlined : Icons.live_tv_rounded,
            ),
            label: Text(
              _busy
                  ? 'Préparation…'
                  : (_streaming ? 'Arrêter le direct' : 'Démarrer le direct vidéo'),
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: const TextStyle(color: AppColors.danger, height: 1.4),
          ),
        ],
        const SizedBox(height: 18),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: AppColors.blue),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Le direct est envoyé de façon sécurisée à Cloudflare Stream. La clé de diffusion reste protégée côté serveur et n’est accessible qu’aux animateurs et administrateurs connectés.',
                    style: TextStyle(color: AppColors.muted, height: 1.45),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
