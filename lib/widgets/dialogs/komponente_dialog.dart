import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/anlagen_komponente.dart';
import '../../models/komponenten_status.dart';
import '../../models/komponenten_vorlage.dart';
import '../../providers/komponentenvorlagen_provider.dart';

class KomponenteDialog extends ConsumerStatefulWidget {
  const KomponenteDialog({super.key, this.komponente});

  final AnlagenKomponente? komponente;

  @override
  ConsumerState<KomponenteDialog> createState() => _KomponenteDialogState();
}

class _EigenschaftFeld {
  _EigenschaftFeld({
    required this.name,
    required this.typ,
    this.optionen = const [],
    String wert = '',
  }) : controller = TextEditingController(text: wert),
       auswahlWert = optionen.contains(wert) ? wert : null;

  final String name;
  final KomponentenFeldTyp typ;
  final List<String> optionen;
  final TextEditingController controller;
  String? auswahlWert;

  String get wert =>
      typ == KomponentenFeldTyp.auswahl ? (auswahlWert ?? '') : controller.text;

  void dispose() {
    controller.dispose();
  }
}

class _KomponenteDialogState extends ConsumerState<KomponenteDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _nummerController;
  late final TextEditingController _stueckzahlController;
  late final TextEditingController _beschreibungController;

  late KomponentenStatus _ausgewaehlterStatus;

  final List<_EigenschaftFeld> _felder = [];
  bool _ausVorlage = false;

  @override
  void initState() {
    super.initState();

    final komponente = widget.komponente;

    _nameController = TextEditingController(text: komponente?.name ?? '');
    _nummerController = TextEditingController(text: komponente?.nummer ?? '');
    _stueckzahlController = TextEditingController(
      text: (komponente?.stueckzahl ?? 1).toString(),
    );
    _beschreibungController = TextEditingController(
      text: komponente?.beschreibung ?? '',
    );
    _ausgewaehlterStatus = komponente?.status ?? KomponentenStatus.inOrdnung;

    // Vorhandene Eigenschaften als einfache Textfelder anzeigen.
    for (final eintrag
        in komponente?.eigenschaften.entries ??
            const <MapEntry<String, dynamic>>[]) {
      _felder.add(
        _EigenschaftFeld(
          name: eintrag.key,
          typ: KomponentenFeldTyp.text,
          wert: '${eintrag.value}',
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nummerController.dispose();
    _stueckzahlController.dispose();
    _beschreibungController.dispose();
    for (final feld in _felder) {
      feld.dispose();
    }
    super.dispose();
  }

  void _vorlageUebernehmen(KomponentenVorlage vorlage) {
    setState(() {
      for (final feld in _felder) {
        feld.dispose();
      }
      _felder
        ..clear()
        ..addAll(
          vorlage.felder.map(
            (feld) => _EigenschaftFeld(
              name: feld.name,
              typ: feld.typ,
              optionen: feld.optionen,
              wert: feld.muster,
            ),
          ),
        );

      if (_nameController.text.trim().isEmpty) {
        _nameController.text = vorlage.name;
      }
    });
  }

  void _speichern() {
    if (_nameController.text.trim().isEmpty ||
        _nummerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte Komponentenname und Nummer eingeben.'),
        ),
      );
      return;
    }

    final stueckzahl = int.tryParse(_stueckzahlController.text.trim());

    if (stueckzahl == null || stueckzahl < 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte eine gültige Stückzahl ab 1 eingeben.'),
        ),
      );
      return;
    }

    final eigenschaften = <String, dynamic>{
      for (final feld in _felder)
        if (feld.name.trim().isNotEmpty && feld.wert.trim().isNotEmpty)
          feld.name.trim(): feld.wert.trim(),
    };

    Navigator.of(context).pop(
      AnlagenKomponente(
        name: _nameController.text.trim(),
        nummer: _nummerController.text.trim(),
        stueckzahl: stueckzahl,
        beschreibung: _beschreibungController.text.trim(),
        status: _ausgewaehlterStatus,
        eigenschaften: eigenschaften,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.komponente == null ? 'Neue Komponente' : 'Komponente bearbeiten',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Komponentenname',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nummerController,
                decoration: const InputDecoration(
                  labelText: 'Komponentennummer',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _stueckzahlController,
                decoration: const InputDecoration(
                  labelText: 'Stückzahl',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _beschreibungController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Beschreibung',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              if (widget.komponente == null)
                DropdownButtonFormField<KomponentenStatus>(
                  initialValue: _ausgewaehlterStatus,
                  decoration: const InputDecoration(
                    labelText: 'Komponentenstatus (Startstatus)',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final status in KomponentenStatus.values)
                      DropdownMenuItem(
                        value: status,
                        child: Text(status.label),
                      ),
                  ],
                  onChanged: (wert) {
                    if (wert != null) {
                      setState(() => _ausgewaehlterStatus = wert);
                    }
                  },
                )
              else
                Text(
                  'Der Status wird über „Status ändern“ geändert und '
                  'protokolliert.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              const Divider(height: 32),
              CheckboxListTile(
                value: _ausVorlage,
                onChanged: (wert) =>
                    setState(() => _ausVorlage = wert ?? false),
                title: const Text('Aus Vorlage auswählen'),
                subtitle: const Text(
                  'Felder mit Musterdaten vorbefüllen (danach bearbeitbar)',
                ),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
              ),
              if (_ausVorlage) _vorlagenAuswahl(),
              if (_felder.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final feld in _felder) _feldWidget(feld),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Abbrechen'),
        ),
        FilledButton(onPressed: _speichern, child: const Text('Speichern')),
      ],
    );
  }

  Widget _vorlagenAuswahl() {
    final vorlagen =
        ref.watch(komponentenvorlagenProvider).value ??
        const <KomponentenVorlage>[];

    if (vorlagen.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Keine Komponentenvorlagen vorhanden.'),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Autocomplete<KomponentenVorlage>(
        displayStringForOption: (vorlage) => vorlage.name,
        optionsBuilder: (wert) {
          final suche = wert.text.toLowerCase().trim();
          if (suche.isEmpty) return vorlagen;
          return vorlagen.where(
            (vorlage) => vorlage.name.toLowerCase().contains(suche),
          );
        },
        onSelected: _vorlageUebernehmen,
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            decoration: const InputDecoration(
              labelText: 'Vorlage suchen',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => onSubmitted(),
          );
        },
      ),
    );
  }

  Widget _feldWidget(_EigenschaftFeld feld) {
    if (feld.typ == KomponentenFeldTyp.auswahl) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: DropdownButtonFormField<String>(
          initialValue: feld.auswahlWert,
          decoration: InputDecoration(
            labelText: feld.name,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final option in feld.optionen)
              DropdownMenuItem(value: option, child: Text(option)),
          ],
          onChanged: (wert) => setState(() => feld.auswahlWert = wert),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: feld.controller,
        keyboardType: feld.typ == KomponentenFeldTyp.zahl
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: feld.name,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
