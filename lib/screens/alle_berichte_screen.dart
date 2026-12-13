import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/bericht_provider.dart';
import '../providers/kunden_provider.dart';
import '../widgets/bericht_kachel.dart';

const _monatsnamen = [
  'Januar',
  'Februar',
  'März',
  'April',
  'Mai',
  'Juni',
  'Juli',
  'August',
  'September',
  'Oktober',
  'November',
  'Dezember',
];

/// Berichtssuche: filtert nach Kunde (optional) und Erstellmonat.
class AlleBerichteScreen extends ConsumerStatefulWidget {
  const AlleBerichteScreen({super.key});

  @override
  ConsumerState<AlleBerichteScreen> createState() => _AlleBerichteScreenState();
}

class _AlleBerichteScreenState extends ConsumerState<AlleBerichteScreen> {
  static final _jahrVon = DateTime(2020).year;

  String? _kundeId;
  late DateTime _monat;

  @override
  void initState() {
    super.initState();
    _monat = _aktuellerMonat();
  }

  static DateTime _aktuellerMonat() {
    final jetzt = DateTime.now();
    return DateTime(jetzt.year, jetzt.month);
  }

  void _zuruecksetzen() {
    setState(() {
      _kundeId = null;
      _monat = _aktuellerMonat();
    });
  }

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);
    final berichteAsync = ref.watch(
      berichteProvider(BerichtFilter(kundeId: _kundeId, monat: _monat)),
    );
    final jahrBis = DateTime.now().year + 1;

    return Scaffold(
      appBar: AppBar(title: const Text('Bericht suchen')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 300,
                  child: kundenAsync.when(
                    data: (kunden) => DropdownButtonFormField<String>(
                      key: ValueKey('kunde-${_kundeId ?? 'alle'}'),
                      initialValue: _kundeId,
                      isExpanded: true,
                      hint: const Text('Alle Kunden'),
                      decoration: const InputDecoration(
                        labelText: 'Kunde',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final kunde in kunden)
                          if (kunde.id != null)
                            DropdownMenuItem(
                              value: kunde.id!,
                              child: Text(
                                '${kunde.name} (${kunde.nummer})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                      ],
                      onChanged: (wert) => setState(() => _kundeId = wert),
                    ),
                    loading: () => const SizedBox(
                      height: 56,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => const SizedBox(height: 56),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('monat-${_monat.month}'),
                    initialValue: _monat.month,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Monat',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(
                          value: m,
                          child: Text(_monatsnamen[m - 1]),
                        ),
                    ],
                    onChanged: (wert) => setState(() {
                      if (wert != null) _monat = DateTime(_monat.year, wert);
                    }),
                  ),
                ),
                SizedBox(
                  width: 130,
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('jahr-${_monat.year}'),
                    initialValue: _monat.year,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Jahr',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (var j = _jahrVon; j <= jahrBis; j++)
                        DropdownMenuItem(value: j, child: Text('$j')),
                    ],
                    onChanged: (wert) => setState(() {
                      if (wert != null) _monat = DateTime(wert, _monat.month);
                    }),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _zuruecksetzen,
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: const Text('Zurücksetzen'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: berichteAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (fehler, _) => Center(child: Text('$fehler')),
                data: (berichte) {
                  if (berichte.isEmpty) {
                    return const Center(
                      child: Text('Keine Berichte gefunden.'),
                    );
                  }

                  return ListView.separated(
                    itemCount: berichte.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        BerichtKachel(bericht: berichte[index]),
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
