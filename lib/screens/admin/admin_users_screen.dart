import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<Map<String, dynamic>> usersFuture;

  @override
  void initState() {
    super.initState();
    usersFuture = _loadUsers();
  }

  Future<Map<String, dynamic>> _loadUsers() =>
      I24hApiClient.instance.request('/api/admin/users');

  Future<void> _changeRole(String userId, String role) async {
    try {
      await I24hApiClient.instance.request('/api/admin/users/role', method: 'PATCH', body: {'user_id': userId, 'role': role});
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rôle mis à jour.')));
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _refresh() async {
    setState(() => usersFuture = _loadUsers());
    await usersFuture;
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const Text('Utilisateurs', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
        const SizedBox(height: 6),
        const Text('Comptes enregistrés dans la base Cloudflare.', style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        FutureBuilder<Map<String, dynamic>>(
          future: usersFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()));
            }
            if (snapshot.hasError) {
              return I24HCard(child: Column(children: [
                const Icon(Icons.cloud_off_outlined, size: 32, color: AppColors.danger),
                const SizedBox(height: 8),
                const Text('Impossible de charger les utilisateurs.', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(snapshot.error.toString(), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                TextButton(onPressed: _refresh, child: const Text('Réessayer')),
              ]));
            }
            final rows = (snapshot.data?['data'] as List<dynamic>? ?? []);
            if (rows.isEmpty) return const I24HCard(child: Text('Aucun compte enregistré pour le moment.'));
            return Column(children: rows.map((item) {
              final user = item as Map<String, dynamic>;
              final name = user['full_name']?.toString() ?? 'Utilisateur';
              final email = user['email']?.toString() ?? '';
              final role = user['role']?.toString() ?? 'member';
              final active = user['status']?.toString() == 'active';
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: I24HCard(child: Row(children: [
                  const CircleAvatar(backgroundColor: Color(0xFFE9EEF7), child: Icon(Icons.person_outline, color: AppColors.navy)),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 3),
                    Text(email, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    const SizedBox(height: 5),
                    Text(role == 'admin' ? 'Administrateur' : role == 'animateur' ? 'Animateur' : 'Membre',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.blue)),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    StatusPill(label: active ? 'Actif' : 'Suspendu', color: active ? AppColors.success : AppColors.danger),
                    PopupMenuButton<String>(
                      tooltip: 'Modifier le rôle',
                      onSelected: (value) => _changeRole(user['id'].toString(), value),
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'member', child: Text('Membre')),
                        PopupMenuItem(value: 'animateur', child: Text('Animateur')),
                        PopupMenuItem(value: 'admin', child: Text('Administrateur')),
                      ],
                      child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.more_horiz, color: AppColors.muted)),
                    ),
                  ]),
                ])),
              );
            }).toList());
          },
        ),
      ],
    ),
  );
}
