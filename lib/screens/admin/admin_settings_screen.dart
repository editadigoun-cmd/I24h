import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});
  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}
class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  late Future<Map<String, dynamic>> healthFuture;
  @override
  void initState() {
    super.initState();
    healthFuture = I24hApiClient.instance.request('/api/health', authenticated: false);
  }
  Future<void> _refresh() async {
    setState(() => healthFuture = I24hApiClient.instance.request('/api/health', authenticated: false));
    await healthFuture;
  }
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Paramètres & système', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('État des services Cloudflare utilisés par I24H.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 18),
      FutureBuilder<Map<String, dynamic>>(
        future: healthFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const I24HCard(child: Center(child: CircularProgressIndicator()));
          if (snapshot.hasError) return I24HCard(child: Column(children: [
            const Icon(Icons.cloud_off_outlined, color: AppColors.danger, size: 34),
            const SizedBox(height: 8),
            const Text('API Cloudflare injoignable', style: TextStyle(fontWeight: FontWeight.w800)),
            Text(snapshot.error.toString(), style: const TextStyle(color: AppColors.muted, fontSize: 12), textAlign: TextAlign.center),
            TextButton(onPressed: _refresh, child: const Text('Réessayer')),
          ]));
          final data = snapshot.data ?? {};
          final ok = data['status'] == 'ok';
          return I24HCard(child: Column(children: [
            Row(children: [
              Icon(ok ? Icons.cloud_done_outlined : Icons.warning_amber_rounded, color: ok ? AppColors.success : AppColors.danger, size: 30),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ok ? 'API opérationnelle' : 'État API à vérifier', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                Text(data['service']?.toString() ?? 'i24h-api', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ])),
              StatusPill(label: ok ? 'En ligne' : 'Alerte', color: ok ? AppColors.success : AppColors.danger),
            ]),
            const Divider(height: 24),
            _serviceRow('Base de données D1', data['database'] == true),
            const SizedBox(height: 10),
            _serviceRow('Stockage R2', data['storage'] == true),
            const SizedBox(height: 10),
            _serviceRow('Direct vidéo Cloudflare Stream', data['videoLiveConfigured'] == true),
            const SizedBox(height: 10),
            _serviceRow('Enregistrement automatique des replays', data['videoReplayAutoSaveConfigured'] == true),
          ]));
        },
      ),
      const SizedBox(height: 16),
      I24HCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Autres services à finaliser', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 12),
        const ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.notifications_outlined, color: AppColors.muted), title: Text('FCM / APNs'), subtitle: Text('Notifications push — configuration requise')),
        const ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.payments_outlined, color: AppColors.muted), title: Text('Prestataire de paiement'), subtitle: Text('Dons — identifiants et webhooks requis')),
      ])),
      const SizedBox(height: 16),
      const I24HCard(child: Text('Les secrets d’API et les mots de passe ne doivent jamais être enregistrés dans le code Flutter ou dans le dépôt Git. Ils restent dans les secrets Cloudflare.', style: TextStyle(color: AppColors.muted, height: 1.5))),
    ]),
  );

  Widget _serviceRow(String title, bool active) => Row(children: [
    Icon(active ? Icons.check_circle : Icons.error_outline, color: active ? AppColors.success : AppColors.danger, size: 19),
    const SizedBox(width: 9),
    Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
    Text(active ? 'Connecté' : 'Indisponible', style: TextStyle(color: active ? AppColors.success : AppColors.danger, fontSize: 12, fontWeight: FontWeight.w700)),
  ]);
}
