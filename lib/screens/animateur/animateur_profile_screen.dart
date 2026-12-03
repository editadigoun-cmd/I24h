import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_auth_service.dart';
import '../../core/widgets/app_widgets.dart';

class AnimateurProfileScreen extends StatelessWidget {
  const AnimateurProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<I24hUser?>(
    future: I24hAuthService.instance.currentUser(),
    builder: (context, snapshot) {
      final user = snapshot.data;
      final name = user?.fullName.isNotEmpty == true ? user!.fullName : 'Animateur I24H';
      final initials = name.trim().split(RegExp(r'\s+')).take(2).map((part) => part[0].toUpperCase()).join();
      return ListView(padding: const EdgeInsets.all(18), children: [
        I24HCard(child: Row(children: [
          CircleAvatar(radius: 30, backgroundColor: AppColors.navy, child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 4),
            Text(user?.email ?? 'Compte animateur', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ])),
        ])),
        const SizedBox(height: 18),
        I24HCard(child: Column(children: [
          _profileItem(context, 'Préférences studio', Icons.tune_rounded),
          _profileItem(context, 'Notifications', Icons.notifications_none_rounded),
          _profileItem(context, 'Sécurité', Icons.lock_outline_rounded),
          _profileItem(context, 'Aide', Icons.help_outline_rounded),
        ])),
        const SizedBox(height: 18),
        OutlinedButton(
          onPressed: () async {
            try { await I24hAuthService.instance.logout(); } catch (_) {}
            if (!context.mounted) return;
            Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
          },
          child: const Text('Se déconnecter', style: TextStyle(color: AppColors.danger)),
        ),
      ]);
    },
  );

  Widget _profileItem(BuildContext context, String label, IconData icon) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: AppColors.navy),
    title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
    trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
    onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$label sera activé dans une prochaine étape.'))),
  );
}
