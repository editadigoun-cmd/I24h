import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AnimateurReplaysScreen extends StatefulWidget {
  const AnimateurReplaysScreen({super.key});
  @override
  State<AnimateurReplaysScreen> createState() => _AnimateurReplaysScreenState();
}
class _AnimateurReplaysScreenState extends State<AnimateurReplaysScreen> {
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
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Replays disponibles', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('Émissions publiées sur la plateforme.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 18),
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
            final duration = (replay['duration_seconds'] as num?)?.toInt();
            final label = duration == null ? 'Durée non renseignée' : '${duration ~/ 60} min';
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: I24HCard(child: Row(children: [
              const Icon(Icons.play_circle_outline_rounded, color: AppColors.navy, size: 30),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(replay['title']?.toString() ?? 'Replay', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 3),
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ])),
              const StatusPill(label: 'Publié', color: AppColors.success),
            ])));
          }).toList());
        },
      ),
    ]),
  );
}
