import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/stammdaten_lookup.dart';
import '../../models/benutzer.dart';
import '../../models/wartung.dart';
import '../../providers/benutzer_provider.dart';
import '../../providers/kunden_provider.dart';

class WartungDialog extends ConsumerStatefulWidget {
  const WartungDialog({super.key, this.wartung});

  final Wartung? wartung;

  @override
  ConsumerState<WartungDialog> createState() => _WartungDialogState();
}

class _WartungDialogState extends ConsumerState<WartungDialog> {
  late final TextEditingController _titelController;
  late final TextEditingController _beschreibungController;
  String? _kundenId;
  String? _bereichId;
  String? _technikerId;
  late DateTime _startDatum;
  late DateTime _endDatum;

  @override
  void initState() {
    super.initState();

    final wartung = widget.wartung;

    _titelController = TextEditingController(text: wartung?.titel ?? '');
    _beschreibungController = TextEditingController(
      text: wartung?.beschreibung ?? '',
    );
    _kundenId = wartung?.kundenId;
    _bereichId = wartung?.bereichId;
    _technikerId = wartung?.technikerId;
    _startDatum = wartung?.startDatum ?? DateTime.now();
    _endDatum =
        wartung?.endDatum ?? DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _titelController.dispose();
    _beschreibungController.dispose();
    super.dispose();
  }

  Future<void> _datumWaehlen(bool start) async {
    final gewaehlt = await showDatePicker(
      context: context,
      initialDate: start ? _startDatum : _endDatum,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (gewaehlt == null) return;

    setState(() {
      if (start) {
        _startDatum = gewaehlt;
        if (_endDatum.isBefore(gewaehlt)) _endDatum = gewaehlt;
      } else {
        _endDatum = gewaehlt;
        if (_startDatum.isAfter(gewaehlt)) _startDatum = gewaehlt;
      }
    });
  }

  void _fehler(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _speichern() {
    if (_kundenId == null || _bereichId == null || _technikerId == null) {
      _fehler('Bitte Kunde, Bereich und Techniker auswählen.');
      return;
    }

    if (_endDatum.isBefore(_startDatum)) {
      _fehler('Das Enddatum darf nicht vor dem Startdatum liegen.');
      return;
    }

    Navigator.of(context).pop(
      Wartung(
        id: widget.wartung?.id,
        revision: widget.wartung?.revision ?? 1,
        status: widget.wartung?.status ?? WartungStatus.geplant,
        kundenId: _kundenId!,
        bereichId: _bereichId!,
        technikerId: _technikerId!,
        titel: _titelController.text.trim(),
        beschreibung: _beschreibungController.text.trim(),
        startDatum: DateTime(
          _startDatum.year,
          _startDatum.month,
          _startDatum.day,
        ),
        endDatum: DateTime(_endDatum.year, _endDatum.month, _endDatum.day),
      ),
    );
  }

  Widget _datumFeld(String label, DateTime datum, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 18),
            const SizedBox(width: 8),
            Text(formatiereDatum(datum)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);
    final benutzerAsync = ref.watch(benutzerVerwaltungProvider);

    return AlertDialog(
      title: Text(
        widget.wartung == null ? 'Neue Wartung planen' : 'Wartung bearbeiten',
      ),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              kundenAsync.when(
                data: (kunden) => DropdownButtonFormField<String>(
                  key: ValueKey('kunde-${_kundenId ?? ''}'),
                  initialValue: _kundenId,
                  isExpanded: true,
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
                  onChanged: (wert) => setState(() {
                    _kundenId = wert;
                    _bereichId = null;
                  }),
                ),
                loading: () => const SizedBox(
                  height: 56,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox(height: 56),
              ),
              const SizedBox(height: 12),
              kundenAsync.when(
                data: (kunden) {
                  final kunde = _kundenId == null
                      ? null
                      : findeKunde(kunden, _kundenId!);
                  final bereiche = kunde?.bereiche ?? const [];

                  return DropdownButtonFormField<String>(
                    key: ValueKey(
                      'bereich-${_kundenId ?? ''}-${_bereichId ?? ''}',
                    ),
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
                            child: Text(
                              bereich.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                    ],
                    onChanged: _kundenId == null
                        ? null
                        : (wert) => setState(() => _bereichId = wert),
                  );
                },
                loading: () => const SizedBox(height: 56),
                error: (_, _) => const SizedBox(height: 56),
              ),
              const SizedBox(height: 12),
              benutzerAsync.when(
                data: (benutzer) {
                  final techniker = [
                    for (final eintrag in benutzer)
                      if (eintrag.rolle == BenutzerRolle.techniker &&
                          (eintrag.aktiv || eintrag.id == _technikerId))
                        eintrag,
                  ];

                  return DropdownButtonFormField<String>(
                    key: ValueKey('techniker-${_technikerId ?? ''}'),
                    initialValue: _technikerId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Techniker',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final eintrag in techniker)
                        DropdownMenuItem(
                          value: eintrag.id,
                          child: Text(
                            eintrag.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (wert) => setState(() => _technikerId = wert),
                  );
                },
                loading: () => const SizedBox(height: 56),
                error: (_, _) => const SizedBox(height: 56),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titelController,
                decoration: const InputDecoration(
                  labelText: 'Titel (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _beschreibungController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Beschreibung (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _datumFeld(
                      'Startdatum',
                      _startDatum,
                      () => _datumWaehlen(true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _datumFeld(
                      'Enddatum',
                      _endDatum,
                      () => _datumWaehlen(false),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(onPressed: _speichern, child: const Text('Speichern')),
      ],
    );
  }
}
