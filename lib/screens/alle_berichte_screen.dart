import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/bericht.dart';
import '../providers/bericht_provider.dart';
import '../widgets/bericht_kachel.dart';

/// Vollständige Liste aller erstellten Berichte mit Suchfeld.
class AlleBerichteScreen extends ConsumerStatefulWidget {
  const AlleBerichteScreen({super.key});

  @override
  ConsumerState<AlleBerichteScreen> createState() => _AlleBerichteScreenState();
}

class _AlleBerichteScreenState extends ConsumerState<AlleBerichteScreen> {
  final _suche = TextEditingController();
  String _filter = '';

  @override
  void dispose() {
    _suche.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final berichteAsync = ref.watch(berichteProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Alle Berichte')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _suche,
              decoration: InputDecoration(
                hintText: 'Kunde, Bereich oder Nummer suchen',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: _filter.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Suche leeren',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _suche.clear();
                          setState(() => _filter = '');
                        },
                      ),
              ),
              onChanged: (wert) => setState(() => _filter = wert),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: berichteAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (fehler, _) => Center(child: Text('$fehler')),
                data: (berichte) {
                  final gefiltert = filtereBerichte(berichte, _filter);

                  if (gefiltert.isEmpty) {
                    return const Center(
                      child: Text('Keine Berichte gefunden.'),
                    );
                  }

                  return ListView.separated(
                    itemCount: gefiltert.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        BerichtKachel(bericht: gefiltert[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Filtert Berichte anhand von Kunde, Bereich oder Kundennummer
/// (Groß-/Kleinschreibung wird ignoriert).
List<Bericht> filtereBerichte(List<Bericht> berichte, String suche) {
  final begriff = suche.trim().toLowerCase();
  if (begriff.isEmpty) return berichte;

  return [
    for (final bericht in berichte)
      if (bericht.kundeName.toLowerCase().contains(begriff) ||
          bericht.bereichName.toLowerCase().contains(begriff) ||
          bericht.kundeNummer.toLowerCase().contains(begriff))
        bericht,
  ];
}
