import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/komponenten_status.dart';
import '../models/kunde.dart';
import '../providers/kunden_provider.dart';
import '../widgets/kennzahl.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kundenAsync = ref.watch(kundenProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Dashboard',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text(
          'Übersicht aller Kunden und Wartungsaktivitäten',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const SizedBox(height: 28),
        Expanded(
          child: kundenAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (fehler, _) => _Fehler(
              fehler: fehler,
              erneutVersuchen: () =>
                  ref.read(kundenProvider.notifier).aktualisieren(),
            ),
            data: (kunden) => _Kennzahlen(kunden: kunden),
          ),
        ),
      ],
    );
  }
}

class _Kennzahlen extends StatelessWidget {
  const _Kennzahlen({required this.kunden});

  final List<Kunde> kunden;

  @override
  Widget build(BuildContext context) {
    var anlagenAnzahl = 0;
    var inOrdnung = 0;
    var stoerungen = 0;

    for (final kunde in kunden) {
      for (final bereich in kunde.bereiche) {
        for (final anlage in bereich.anlagen) {
          anlagenAnzahl++;

          final status = anlage.gesamtStatusOderNull;
          if (status == null) continue;

          switch (status) {
            case KomponentenStatus.inOrdnung:
              inOrdnung++;
            case KomponentenStatus.nichtInOrdnung:
              stoerungen++;
            case KomponentenStatus.inBeobachtung:
              break;
          }
        }
      }
    }

    return GridView.count(
      crossAxisCount: 4,
      crossAxisSpacing: 18,
      mainAxisSpacing: 18,
      childAspectRatio: 1.6,
      children: [
        Kennzahl(
          titel: 'Kunden',
          wert: kunden.length.toString(),
          icon: Icons.business,
          farbe: Colors.blue,
        ),
        Kennzahl(
          titel: 'Anlagen',
          wert: anlagenAnzahl.toString(),
          icon: Icons.precision_manufacturing,
          farbe: Colors.indigo,
        ),
        Kennzahl(
          titel: 'In Ordnung',
          wert: inOrdnung.toString(),
          icon: Icons.check_circle,
          farbe: Colors.green,
        ),
        Kennzahl(
          titel: 'Störungen',
          wert: stoerungen.toString(),
          icon: Icons.warning,
          farbe: Colors.red,
        ),
      ],
    );
  }
}

class _Fehler extends StatelessWidget {
  const _Fehler({required this.fehler, required this.erneutVersuchen});

  final Object fehler;
  final VoidCallback erneutVersuchen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.red),
          const SizedBox(height: 12),
          const Text(
            'Daten konnten nicht geladen werden.',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text('$fehler', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: erneutVersuchen,
            icon: const Icon(Icons.refresh),
            label: const Text('Erneut versuchen'),
          ),
        ],
      ),
    );
  }
}
