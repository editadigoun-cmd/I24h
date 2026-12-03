import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/i24h_api_client.dart';
import '../../core/widgets/app_widgets.dart';

class AdminPlanningScreen extends StatefulWidget {
  const AdminPlanningScreen({super.key});
  @override
  State<AdminPlanningScreen> createState() => _AdminPlanningScreenState();
}

class _AdminPlanningScreenState extends State<AdminPlanningScreen> {
  late Future<Map<String, dynamic>> planningFuture;

  @override
  void initState() {
    super.initState();
    planningFuture = _load();
  }

  Future<Map<String, dynamic>> _load() =>
      I24hApiClient.instance.request('/api/programs');

  Future<void> _refresh() async {
    setState(() => planningFuture = _load());
    await planningFuture;
  }

  Future<void> _add() async {
    final title = TextEditingController();
    final description = TextEditingController();
    final start = TextEditingController(text: '09:00');
    final end = TextEditingController(text: '10:00');
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, setSheetState) =>
        Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
          child: Form(
            key: formKey,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Ajouter au planning', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 16),
              TextFormField(controller: title, decoration: const InputDecoration(labelText: 'Nom de l’émission'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Champ obligatoire' : null),
              const SizedBox(height: 10),
              TextField(controller: description, decoration: const InputDecoration(labelText: 'Animateur / description')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextFormField(controller: start, decoration: const InputDecoration(labelText: 'Début (HH:MM)'), validator: _validateTime)),
                const SizedBox(width: 10),
                Expanded(child: TextFormField(controller: end, decoration: const InputDecoration(labelText: 'Fin (HH:MM)'), validator: _validateTime)),
              ]),
              const SizedBox(height: 18),
              SizedBox(width: double.infinity, child: FilledButton(
                onPressed: () async {
                  if (!(formKey.currentState?.validate() ?? false)) return;
                  try {
                    final now = DateTime.now();
                    final startParts = start.text.split(':').map(int.parse).toList();
                    final endParts = end.text.split(':').map(int.parse).toList();
                    var startAt = DateTime(now.year, now.month, now.day, startParts[0], startParts[1]);
                    var endAt = DateTime(now.year, now.month, now.day, endParts[0], endParts[1]);
                    if (!endAt.isAfter(startAt)) endAt = endAt.add(const Duration(days: 1));
                    await I24hApiClient.instance.request('/api/programs', method: 'POST', body: {
                      'title': title.text.trim(),
                      'description': description.text.trim(),
                      'starts_at': startAt.toUtc().toIso8601String(),
                      'ends_at': endAt.toUtc().toIso8601String(),
                    });
                    if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                  } on ApiException catch (error) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
                  } catch (_) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Impossible de publier ce créneau.')));
                  }
                },
                child: const Text('Enregistrer le créneau'),
              )),
            ]),
          ),
        ),
      ),
    );
    title.dispose(); description.dispose(); start.dispose(); end.dispose();
    if (saved == true && mounted) {
      await _refresh();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Émission enregistrée dans Cloudflare.')));
    }
  }

  String? _validateTime(String? value) {
    if (value == null || !RegExp(r'^([01]?[0-9]|2[0-3]):[0-5][0-9]$').hasMatch(value)) return 'Format HH:MM';
    return null;
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _refresh,
    child: ListView(padding: const EdgeInsets.all(18), children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Planning 24/7', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
          SizedBox(height: 4),
          Text('Les créneaux enregistrés sur Cloudflare.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ])),
        FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add), label: const Text('Ajouter')),
      ]),
      const SizedBox(height: 18),
      FutureBuilder<Map<String, dynamic>>(
        future: planningFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()));
          if (snapshot.hasError) return I24HCard(child: Column(children: [
            const Text('Impossible de charger le planning.'),
            Text(snapshot.error.toString(), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            TextButton(onPressed: _refresh, child: const Text('Réessayer')),
          ]));
          final rows = (snapshot.data?['data'] as List<dynamic>? ?? []);
          if (rows.isEmpty) return const I24HCard(child: Text('Aucun créneau publié. Utilisez « Ajouter » pour créer le premier programme.'));
          return Column(children: rows.map((item) {
            final program = item as Map<String, dynamic>;
            final starts = DateTime.tryParse(program['starts_at']?.toString() ?? '')?.toLocal();
            final ends = DateTime.tryParse(program['ends_at']?.toString() ?? '')?.toLocal();
            final time = starts == null ? 'Date à confirmer' : '${starts.day.toString().padLeft(2,'0')}/${starts.month.toString().padLeft(2,'0')} · ${starts.hour.toString().padLeft(2,'0')}:${starts.minute.toString().padLeft(2,'0')}${ends == null ? '' : ' — ${ends.hour.toString().padLeft(2,'0')}:${ends.minute.toString().padLeft(2,'0')}'}';
            final status = program['status']?.toString() ?? 'scheduled';
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: I24HCard(child: Row(children: [
              Container(width: 52, height: 52, decoration: BoxDecoration(color: AppColors.navy.withOpacity(.07), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.schedule, color: AppColors.navy)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(program['title']?.toString() ?? 'Émission', style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 4),
                Text(time, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                if ((program['description']?.toString() ?? '').isNotEmpty) Text(program['description'].toString(), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
              ])),
              StatusPill(label: status == 'live' ? 'En direct' : status == 'completed' ? 'Terminé' : 'Programmé', color: status == 'live' ? AppColors.success : AppColors.navy),
            ])));
          }).toList());
        },
      ),
    ]),
  );
}
