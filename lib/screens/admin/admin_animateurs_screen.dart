import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AdminAnimateursScreen extends StatefulWidget {
  const AdminAnimateursScreen({super.key});
  @override
  State<AdminAnimateursScreen> createState() => _AdminAnimateursScreenState();
}
class _AdminAnimateursScreenState extends State<AdminAnimateursScreen> {
  late Future<Map<String, dynamic>> usersFuture;
  @override
  void initState() {
    super.initState();
    usersFuture = I24hApiClient.instance.request('/api/admin/users');
  }
  Future<void> _refresh() async {
    setState(() => usersFuture = I24hApiClient.instance.request('/api/admin/users'));
    await usersFuture;
  }
  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Animateurs', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('Comptes disposant du rôle animateur.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      FutureBuilder<Map<String, dynamic>>(
        future: usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
          if (snapshot.hasError) return I24HCard(child: Column(children: [
            const Text('Impossible de charger les animateurs.'),
            Text(snapshot.error.toString(), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            TextButton(onPressed: _refresh, child: const Text('Réessayer')),
          ]));
          final rows = (snapshot.data?['data'] as List<dynamic>? ?? []).where((item) => (item as Map<String, dynamic>)['role'] == 'animateur').toList();
          if (rows.isEmpty) return const I24HCard(child: Text('Aucun animateur enregistré. Dans Utilisateurs, attribuez le rôle Animateur à un compte existant.'));
          return Column(children: rows.map((item) {
            final user = item as Map<String, dynamic>;
            final active = user['status'] == 'active';
            final name = user['full_name']?.toString() ?? 'Animateur';
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: I24HCard(child: Row(children: [
              const CircleAvatar(backgroundColor: AppColors.navy, child: Icon(Icons.person, color: Colors.white)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 3),
                Text(user['email']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ])),
              StatusPill(label: active ? 'Actif' : 'Suspendu', color: active ? AppColors.success : AppColors.danger),
            ])));
          }).toList());
        },
      ),
    ]),
  );
}
