import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AdminDonsScreen extends StatefulWidget {
  const AdminDonsScreen({super.key});
  @override
  State<AdminDonsScreen> createState() => _AdminDonsScreenState();
}

class _AdminDonsScreenState extends State<AdminDonsScreen> {
  late Future<Map<String, dynamic>> donationsFuture;
  @override
  void initState() {
    super.initState();
    donationsFuture = I24hApiClient.instance.request('/api/admin/donations');
  }
  Future<void> _refresh() async {
    setState(() => donationsFuture = I24hApiClient.instance.request('/api/admin/donations'));
    await donationsFuture;
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Dons', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 6),
      const Text('Suivi des contributions enregistrées.', style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 16),
      FutureBuilder<Map<String, dynamic>>(
        future: donationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasError) {
            return I24HCard(child: Column(children: [
              const Text('Impossible de charger les dons.'),
              Text(snapshot.error.toString(), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              TextButton(onPressed: _refresh, child: const Text('Réessayer')),
            ]));
          }
          final rows = (snapshot.data?['data'] as List<dynamic>? ?? []);
          final total = rows.fold<int>(0, (sum, item) => sum + ((item as Map<String, dynamic>)['amount_minor'] as num? ?? 0).toInt());
          final confirmed = rows.where((item) => (item as Map<String, dynamic>)['status'] == 'succeeded').length;
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width > 700 ? 3 : 2,
              shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 1.25,
              children: [
                StatCard(value: (total / 100).toStringAsFixed(0), label: 'Total (unités monétaires)', icon: Icons.payments_outlined),
                StatCard(value: '${rows.length}', label: 'Contributions', icon: Icons.people_outline),
                StatCard(value: '${confirmed}', label: 'Confirmés', icon: Icons.check_circle_outline),
              ],
            ),
            const SizedBox(height: 20),
            if (rows.isEmpty)
              const I24HCard(child: Text('Aucun don enregistré. Les contributions apparaîtront ici après confirmation par le prestataire de paiement.'))
            else
              ...rows.map((item) {
                final donation = item as Map<String, dynamic>;
                final amount = ((donation['amount_minor'] as num?) ?? 0) / 100;
                final status = donation['status']?.toString() ?? 'pending';
                final label = status == 'succeeded' ? 'Confirmé' : status == 'failed' ? 'Échoué' : status == 'refunded' ? 'Remboursé' : 'En attente';
                return Padding(padding: const EdgeInsets.only(bottom: 9), child: I24HCard(child: Row(children: [
                  const Icon(Icons.favorite_rounded, color: AppColors.gold),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(donation['donor_name']?.toString() ?? 'Donateur', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink)),
                    Text('${amount.toStringAsFixed(0)} ${donation['currency'] ?? 'XOF'}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  ])),
                  StatusPill(label: label, color: status == 'succeeded' ? AppColors.success : status == 'failed' ? AppColors.danger : AppColors.navy),
                ])));
              }),
          ]);
        },
      ),
    ]),
  );
}
