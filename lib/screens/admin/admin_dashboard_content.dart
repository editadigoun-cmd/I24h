import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';
import 'admin_planning_screen.dart';

class AdminDashboardContent extends StatefulWidget {
  const AdminDashboardContent({super.key});
  @override
  State<AdminDashboardContent> createState() => _AdminDashboardContentState();
}

class _AdminDashboardContentState extends State<AdminDashboardContent> {
  late Future<List<Map<String, dynamic>>> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final results = await Future.wait([
      I24hApiClient.instance.request('/api/admin/users'),
      I24hApiClient.instance.request('/api/programs'),
      I24hApiClient.instance.request('/api/admin/donations'),
    ]);
    return results;
  }

  Future<void> _refresh() async {
    setState(() => _data = _load());
    await _data;
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(22), children: [
      const Text('Bonjour, administrateur', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('Vue d’ensemble des données I24H hébergées sur Cloudflare.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 20),
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return I24HCard(child: Column(children: [
              const Icon(Icons.cloud_off_outlined, color: AppColors.danger, size: 32),
              const SizedBox(height: 8),
              const Text('Les statistiques ne sont pas accessibles.', style: TextStyle(fontWeight: FontWeight.w700)),
              Text(snapshot.error.toString(), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              TextButton(onPressed: _refresh, child: const Text('Réessayer')),
            ]));
          }
          final users = (snapshot.data![0]['data'] as List<dynamic>? ?? []);
          final programs = (snapshot.data![1]['data'] as List<dynamic>? ?? []);
          final donations = (snapshot.data![2]['data'] as List<dynamic>? ?? []);
          final confirmed = donations.where((x) => (x as Map<String, dynamic>)['status'] == 'succeeded').length;
          return Column(children: [
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 4 : 2,
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.25,
              children: [
                StatCard(value: '${users.length}', label: 'Comptes inscrits', icon: Icons.people_alt_outlined),
                StatCard(value: '${programs.length}', label: 'Programmes', icon: Icons.play_circle_outline),
                StatCard(value: '${donations.length}', label: 'Dons enregistrés', icon: Icons.payments_outlined),
                StatCard(value: '${confirmed}', label: 'Dons confirmés', icon: Icons.check_circle_outline),
              ],
            ),
            const SizedBox(height: 22),
            const SectionTitle(title: 'État de la plateforme'),
            I24HCard(child: Row(children: [
              const Icon(Icons.cloud_done_outlined, color: AppColors.success, size: 30),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('API Cloudflare connectée', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                SizedBox(height: 3),
                Text('Les chiffres ci-dessus proviennent de D1.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
              ])),
              const StatusPill(label: 'D1'),
            ])),
          ]);
        },
      ),
      const SizedBox(height: 22),
      const SectionTitle(title: 'Actions rapides'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        FilledButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPlanningScreen())), icon: const Icon(Icons.add), label: const Text('Ajouter au planning')),
        OutlinedButton.icon(onPressed: () => Navigator.pushNamed(context, '/admin'), icon: const Icon(Icons.refresh), label: const Text('Actualiser')),
      ]),
    ]),
  );
}
