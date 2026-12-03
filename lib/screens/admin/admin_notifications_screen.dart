import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});
  @override
  State<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}
class _AdminNotificationsScreenState extends State<AdminNotificationsScreen> {
  late Future<Map<String, dynamic>> intentionsFuture;
  @override
  void initState() {
    super.initState();
    intentionsFuture = I24hApiClient.instance.request('/api/intentions');
  }
  Future<void> _refresh() async {
    setState(() => intentionsFuture = I24hApiClient.instance.request('/api/intentions'));
    await intentionsFuture;
  }
  Future<void> _moderate(String id, String status) async {
    try {
      await I24hApiClient.instance.request('/api/intentions/$id', method: 'PATCH', body: {'status': status});
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Intention mise à jour.')));
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Intentions & notifications', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('Modérez les intentions déposées par la communauté.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      I24HCard(child: Row(children: [
        const Icon(Icons.info_outline_rounded, color: AppColors.blue),
        const SizedBox(width: 10),
        const Expanded(child: Text('Les notifications push seront activées après le raccordement FCM/APNs.', style: TextStyle(color: AppColors.muted, fontSize: 12))),
      ])),
      const SizedBox(height: 18),
      const SectionTitle(title: 'Intentions reçues'),
      FutureBuilder<Map<String, dynamic>>(
        future: intentionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
          if (snapshot.hasError) return I24HCard(child: Column(children: [
            const Text('Impossible de charger les intentions.'),
            Text(snapshot.error.toString(), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            TextButton(onPressed: _refresh, child: const Text('Réessayer')),
          ]));
          final rows = (snapshot.data?['data'] as List<dynamic>? ?? []);
          if (rows.isEmpty) return const I24HCard(child: Text('Aucune intention reçue pour le moment.'));
          return Column(children: rows.map((item) {
            final intention = item as Map<String, dynamic>;
            final status = intention['status']?.toString() ?? 'pending';
            final label = status == 'approved' ? 'Approuvée' : status == 'rejected' ? 'Refusée' : status == 'prayed' ? 'Priée' : 'En attente';
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: I24HCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.favorite_border_rounded, color: AppColors.blue),
                const SizedBox(width: 9),
                Expanded(child: Text(intention['display_name']?.toString() ?? 'Anonyme', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink))),
                StatusPill(label: label, color: status == 'rejected' ? AppColors.danger : status == 'pending' ? AppColors.navy : AppColors.success),
              ]),
              const SizedBox(height: 10),
              Text(intention['content']?.toString() ?? '', style: const TextStyle(color: AppColors.ink, height: 1.45)),
              if (status == 'pending') ...[
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton(onPressed: () => _moderate(intention['id'].toString(), 'rejected'), child: const Text('Refuser')),
                  OutlinedButton(onPressed: () => _moderate(intention['id'].toString(), 'approved'), child: const Text('Approuver')),
                  FilledButton(onPressed: () => _moderate(intention['id'].toString(), 'prayed'), child: const Text('Marquer comme priée')),
                ]),
              ],
            ])));
          }).toList());
        },
      ),
    ]),
  );
}
