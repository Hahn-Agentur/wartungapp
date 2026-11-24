import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../models/komponenten_status.dart';
import '../models/statistik.dart';
import '../models/wartung.dart';
import '../providers/kunden_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/statistik_provider.dart';
import '../providers/wartungen_provider.dart';
import '../widgets/kennzahl.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Beim Öffnen des Dashboard-Tabs die Statistik neu laden.
    ref.listen(hauptTabProvider, (vorher, nachher) {
      if (nachher == HauptTab.dashboard && vorher != nachher) {
        ref.invalidate(statistikProvider);
      }
    });

    final kundenAsync = ref.watch(kundenProvider);
    final wartungenAsync = ref.watch(wartungenProvider);
    final statistikAsync = ref.watch(statistikProvider);
    final scheme = Theme.of(context).colorScheme;

    final kundenAnzahl = kundenAsync.value?.length;
    final geplanteWartungen = wartungenAsync.value
        ?.where((wartung) => wartung.status == WartungStatus.geplant)
        .length;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Überblick über Kunden, Anlagen und Wartungen',
            style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 18,
            runSpacing: 18,
            children: [
              SizedBox(
                width: 300,
                height: 180,
                child: Kennzahl(
                  titel: 'Kunden',
                  wert: kundenAnzahl?.toString() ?? '…',
                  icon: Icons.business,
                  farbe: scheme.primary,
                  onTap: () => ref
                      .read(hauptTabProvider.notifier)
                      .setze(HauptTab.kunden),
                ),
              ),
              SizedBox(
                width: 300,
                height: 180,
                child: Kennzahl(
                  titel: 'Geplante Wartungen',
                  wert: geplanteWartungen?.toString() ?? '…',
                  icon: Icons.event_available,
                  farbe: scheme.tertiary,
                  onTap: () => ref
                      .read(hauptTabProvider.notifier)
                      .setze(HauptTab.wartungen),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          _Infotafel(statistikAsync: statistikAsync),
        ],
      ),
    );
  }
}

class _Infotafel extends StatelessWidget {
  const _Infotafel({required this.statistikAsync});

  final AsyncValue<Statistik> statistikAsync;

  String _wert(int? wert) {
    if (statistikAsync.hasError) return '–';
    return wert?.toString() ?? '…';
  }

  @override
  Widget build(BuildContext context) {
    final statistik = statistikAsync.value;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline, size: 22),
                SizedBox(width: 8),
                Text(
                  'Infotafel',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 18,
              runSpacing: 18,
              children: [
                _InfoEintrag(
                  icon: Icons.precision_manufacturing,
                  farbe: scheme.primary,
                  wert: _wert(statistik?.anlagenGesamt),
                  label: 'Anlagenbestand',
                  hinweis: 'Stück insgesamt',
                ),
                _InfoEintrag(
                  icon: Icons.warning_amber_rounded,
                  farbe: scheme.error,
                  wert: _wert(statistik?.anlagenMitStoerungen),
                  label: 'Anlagen mit Störungen',
                  hinweis: 'warten auf Service',
                ),
                _InfoEintrag(
                  icon: Icons.engineering,
                  farbe: scheme.tertiary,
                  wert: _wert(statistik?.technikerGesamt),
                  label: 'Techniker',
                  hinweis: 'registriert',
                ),
                _InfoEintrag(
                  icon: Icons.checklist,
                  farbe: statusFarbe(KomponentenStatus.inOrdnung),
                  wert: _wert(statistik?.komponentenGesamt),
                  label: 'Komponenten',
                  hinweis: 'insgesamt',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoEintrag extends StatelessWidget {
  const _InfoEintrag({
    required this.icon,
    required this.farbe,
    required this.wert,
    required this.label,
    required this.hinweis,
  });

  final IconData icon;
  final Color farbe;
  final String wert;
  final String label;
  final String hinweis;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: farbe, size: 26),
              const SizedBox(width: 10),
              Text(
                wert,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: farbe,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(
            hinweis,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
