import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../core/format.dart';
import '../models/bericht.dart';
import '../models/kunde.dart';
import '../providers/bericht_provider.dart';
import '../providers/kunden_provider.dart';
import '../services/api_client.dart';
import 'bericht_screen.dart';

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
        .read(berichteProvider.notifier)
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

  Future<void> _loeschen(Bericht bericht) async {
    final id = bericht.id;
    if (id == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bericht löschen?'),
        content: Text(
          'Möchtest du den Bericht "${bericht.kundeName} - '
          '${bericht.bereichName}" wirklich löschen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (!mounted || bestaetigt != true) return;

    final fehler = await ref.read(berichteProvider.notifier).loeschen(id);

    if (!mounted || fehler == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$fehler'), backgroundColor: farbeGefahr),
    );
  }

  void _anschauen(Bericht bericht) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => BerichtScreen(bericht: bericht)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);
    final berichteAsync = ref.watch(berichteProvider);

    return Padding(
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
          Expanded(
            child: berichteAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => Center(child: Text('$fehler')),
              data: (berichte) {
                if (berichte.isEmpty) {
                  return const Center(
                    child: Text('Noch keine Berichte erstellt.'),
                  );
                }

                return ListView.separated(
                  itemCount: berichte.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final bericht = berichte[index];

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: const CircleAvatar(
                          child: Icon(Icons.description),
                        ),
                        title: Text(
                          '${bericht.kundeName} - ${bericht.bereichName}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Erstellt am '
                              '${formatiereZeitpunkt(bericht.erstelltAm)}',
                            ),
                            Text('Zeitraum: ${_zeitraumText(bericht)}'),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              onPressed: () => _anschauen(bericht),
                              icon: const Icon(Icons.visibility),
                              label: const Text('Anschauen'),
                            ),
                            IconButton(
                              tooltip: 'Bericht löschen',
                              onPressed: () => _loeschen(bericht),
                              icon: const Icon(
                                Icons.delete_outline,
                                color: farbeGefahr,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Zeitraum eines Berichts als Datum (ohne Uhrzeit).
String _zeitraumText(Bericht bericht) {
  final von = bericht.zeitraumVon;
  final bis = bericht.zeitraumBis;

  if (von == null && bis == null) return 'Gesamter Zeitraum';
  if (von != null && bis != null) {
    return '${formatiereDatum(von)} – ${formatiereDatum(bis)}';
  }
  if (von != null) return 'ab ${formatiereDatum(von)}';

  return 'bis ${formatiereDatum(bis)}';
}
