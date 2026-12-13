import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../core/format.dart';
import '../models/kunde.dart';
import '../providers/bericht_provider.dart';
import '../providers/kunden_provider.dart';
import '../services/api_client.dart';
import '../widgets/bericht_kachel.dart';
import 'alle_berichte_screen.dart';

/// Anzahl der zuletzt erstellten Berichte auf der Übersicht.
const _vorschauAnzahl = 10;

class BerichteScreen extends ConsumerStatefulWidget {
  const BerichteScreen({super.key});

  @override
  ConsumerState<BerichteScreen> createState() => _BerichteScreenState();
}

class _BerichteScreenState extends ConsumerState<BerichteScreen> {
  String? _kundenId;
  String? _bereichId;
  DateTime? _von;
  DateTime? _bis;
  bool _komponentenAnhaenge = true;
  bool _komponentenEigenschaften = true;
  bool _erstellt = false;

  Future<void> _datumWaehlen(bool von) async {
    final jetzt = DateTime.now();

    final gewaehlt = await showDatePicker(
      context: context,
      initialDate: (von ? _von : _bis) ?? jetzt,
      firstDate: DateTime(2020),
      lastDate: DateTime(jetzt.year + 1),
    );

    if (gewaehlt == null) return;

    setState(() {
      if (von) {
        _von = gewaehlt;
        if (_bis != null && _bis!.isBefore(gewaehlt)) _bis = gewaehlt;
      } else {
        _bis = gewaehlt;
        if (_von != null && _von!.isAfter(gewaehlt)) _von = gewaehlt;
      }
    });
  }

  Future<void> _erstellen() async {
    final kundenId = _kundenId;
    final bereichId = _bereichId;

    if (kundenId == null || bereichId == null) return;

    setState(() => _erstellt = true);

    final fehler = await ref
        .read(berichteProvider(const BerichtFilter()).notifier)
        .erstellen(
          kundenId: kundenId,
          bereichId: bereichId,
          von: _von,
          bis: _bis,
          komponentenAnhaenge: _komponentenAnhaenge,
          komponentenEigenschaften: _komponentenEigenschaften,
        );

    if (!mounted) return;

    setState(() => _erstellt = false);

    if (fehler != null) {
      final nachricht = fehler is ApiException
          ? fehler.message
          : 'Bericht konnte nicht erstellt werden: $fehler';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Bericht erstellt.'),
        backgroundColor: farbeErfolg,
      ),
    );
  }

  void _alleAnzeigen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AlleBerichteScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);
    final berichteAsync = ref.watch(berichteProvider(const BerichtFilter()));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Berichte',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text('Wartungsberichte pro Kunde und Bereich erstellen.'),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: kundenAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (fehler, _) => Text('$fehler'),
                data: (kunden) {
                  Kunde? kunde;

                  for (final eintrag in kunden) {
                    if (eintrag.id == _kundenId) {
                      kunde = eintrag;
                      break;
                    }
                  }

                  final bereiche = kunde?.bereiche ?? const [];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bericht erzeugen',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 260,
                            child: DropdownButtonFormField<String>(
                              initialValue: _kundenId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Kunde',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (final eintrag in kunden)
                                  if (eintrag.id != null)
                                    DropdownMenuItem(
                                      value: eintrag.id!,
                                      child: Text(eintrag.name),
                                    ),
                              ],
                              onChanged: (wert) => setState(() {
                                _kundenId = wert;
                                _bereichId = null;
                              }),
                            ),
                          ),
                          SizedBox(
                            width: 260,
                            child: DropdownButtonFormField<String>(
                              initialValue: _bereichId,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Bereich',
                                border: OutlineInputBorder(),
                              ),
                              items: [
                                for (final bereich in bereiche)
                                  if (bereich.id != null)
                                    DropdownMenuItem(
                                      value: bereich.id!,
                                      child: Text(bereich.name),
                                    ),
                              ],
                              onChanged: (wert) =>
                                  setState(() => _bereichId = wert),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _datumWaehlen(true),
                            icon: const Icon(Icons.event),
                            label: Text(
                              _von == null
                                  ? 'Zeitraum von'
                                  : formatiereZeitpunkt(_von),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _datumWaehlen(false),
                            icon: const Icon(Icons.event),
                            label: Text(
                              _bis == null
                                  ? 'Zeitraum bis'
                                  : formatiereZeitpunkt(_bis),
                            ),
                          ),
                        ],
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _komponentenAnhaenge,
                        onChanged: (wert) => setState(
                          () => _komponentenAnhaenge = wert ?? false,
                        ),
                        title: const Text('Komponentenanhänge übernehmen'),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _komponentenEigenschaften,
                        onChanged: (wert) => setState(
                          () => _komponentenEigenschaften = wert ?? false,
                        ),
                        title: const Text(
                          'Komponenteneigenschaften übernehmen',
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              _erstellt ||
                                  _kundenId == null ||
                                  _bereichId == null
                              ? null
                              : _erstellen,
                          icon: _erstellt
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.picture_as_pdf),
                          label: const Text('Bericht erstellen'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Erstellte Berichte',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          berichteAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (fehler, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text('$fehler'),
            ),
            data: (berichte) {
              if (berichte.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text('Noch keine Berichte erstellt.'),
                );
              }

              final letzte = berichte.take(_vorschauAnzahl).toList();

              return Column(
                children: [
                  for (final bericht in letzte) ...[
                    BerichtKachel(bericht: bericht),
                    const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _alleAnzeigen,
              icon: const Icon(Icons.search),
              label: const Text('Bericht suchen'),
            ),
          ),
        ],
      ),
    );
  }
}
