import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';
import '../mobile/replay_video_tile.dart';

class AdminEmissionsScreen extends StatefulWidget {
  const AdminEmissionsScreen({super.key});
  @override
  State<AdminEmissionsScreen> createState() => _AdminEmissionsScreenState();
}

class _AdminEmissionsScreenState extends State<AdminEmissionsScreen> {
  late Future<Map<String, dynamic>> replaysFuture;
  @override
  void initState() {
    super.initState();
    replaysFuture = I24hApiClient.instance.request('/api/replays');
  }
  Future<void> _refresh() async {
    setState(() => replaysFuture = I24hApiClient.instance.request('/api/replays'));
    await replaysFuture;
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Émissions & replays', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('Replays publiés et disponibles dans la base Cloudflare.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      I24HCard(child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.blue),
        const SizedBox(width: 10),
        const Expanded(child: Text('Chaque direct terminé est enregistré automatiquement par Cloudflare Stream et publié ici après traitement.', style: TextStyle(color: AppColors.muted, fontSize: 12))),
      ])),
      const SizedBox(height: 16),
      FutureBuilder<Map<String, dynamic>>(
        future: replaysFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
          if (snapshot.hasError) return I24HCard(child: Column(children: [
            const Text('Impossible de charger les replays.'),
            Text(snapshot.error.toString(), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            TextButton(onPressed: _refresh, child: const Text('Réessayer')),
          ]));
          final rows = (snapshot.data?['data'] as List<dynamic>? ?? []);
          if (rows.isEmpty) return const I24HCard(child: Text('Aucun replay publié pour le moment.'));
          return Column(children: rows.map((item) {
            final replay = item as Map<String, dynamic>;
            final seconds = (replay['duration_seconds'] as num?)?.toInt();
            final duration = seconds == null ? 'Durée non renseignée' : '${seconds ~/ 60} min';
            final published = DateTime.tryParse(replay['published_at']?.toString() ?? '')?.toLocal();
            final date = published == null ? 'Date non renseignée' : '${_two(published.day)}/${_two(published.month)}/${published.year}';
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ReplayVideoTile(
                title: replay['title']?.toString() ?? 'Replay',
                playbackUrl: replay['playback_url']?.toString() ?? '',
                thumbnailUrl: replay['thumbnail_key']?.toString(),
                subtitle: '$date · $duration',
              ),
            );
          }).toList());
        },
      ),
    ]),
  );
}
