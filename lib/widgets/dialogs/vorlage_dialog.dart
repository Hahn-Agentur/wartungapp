import 'package:material_ui/material_ui.dart';

import '../../models/plan_symbol.dart';
import '../plan/plan_symbol_painter.dart';

class VorlageDialog extends StatefulWidget {
  const VorlageDialog({super.key, this.vorlage, this.kopie = false});

  final PlanSymbol? vorlage;
  final bool kopie;

  @override
  State<VorlageDialog> createState() => _VorlageDialogState();
}

class _VorlageDialogState extends State<VorlageDialog> {
  static const _basisFormen = <String, Map<String, dynamic>>{
    'rechteck': {
      'primitive': [
        {
          'typ': 'rechteck',
          'x': 0.04,
          'y': 0.08,
          'breite': 0.92,
          'hoehe': 0.84,
        },
      ],
    },
    'kreis': {
      'primitive': [
        {'typ': 'kreis', 'cx': 0.5, 'cy': 0.5, 'r': 0.4},
      ],
    },
    'linie': {
      'primitive': [
        {'typ': 'linie', 'x1': 0.08, 'y1': 0.5, 'x2': 0.92, 'y2': 0.5},
      ],
    },
    'pfeil': {
      'primitive': [
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.08, 'y': 0.5},
            {'x': 0.9, 'y': 0.5},
            {'x': 0.7, 'y': 0.32},
          ],
        },
      ],
    },
  };

  static const _basisNamen = <String, String>{
    'rechteck': 'Rechteck',
    'kreis': 'Kreis',
    'linie': 'Linie',
    'pfeil': 'Pfeil',
  };

  late final TextEditingController _nameController;
  late final TextEditingController _kategorieController;
  late final TextEditingController _anlagentypController;
  late final TextEditingController _breiteController;
  late final TextEditingController _hoeheController;

  late String _basis;

  @override
  void initState() {
    super.initState();

    final vorlage = widget.vorlage;

    _nameController = TextEditingController(text: vorlage?.name ?? '');
    _kategorieController = TextEditingController(
      text: vorlage?.kategorie ?? 'allgemein',
    );
    _anlagentypController = TextEditingController(
      text: vorlage?.empfohlenerAnlagentyp ?? '',
    );
    _breiteController = TextEditingController(
      text: (vorlage?.standardBreite ?? 100).toStringAsFixed(0),
    );
    _hoeheController = TextEditingController(
      text: (vorlage?.standardHoehe ?? 100).toStringAsFixed(0),
    );
    _basis = vorlage == null ? 'rechteck' : 'bestehend';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _kategorieController.dispose();
    _anlagentypController.dispose();
    _breiteController.dispose();
    _hoeheController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _geometrie {
    if (_basis == 'bestehend') {
      return widget.vorlage?.geometrie ?? _basisFormen['rechteck']!;
    }

    return _basisFormen[_basis] ?? _basisFormen['rechteck']!;
  }

  void _speichern() {
    final name = _nameController.text.trim();
    final breite = double.tryParse(_breiteController.text.replaceAll(',', '.'));
    final hoehe = double.tryParse(_hoeheController.text.replaceAll(',', '.'));

    if (name.isEmpty) {
      _hinweis('Bitte einen Vorlagennamen eingeben.');
      return;
    }

    if (breite == null || breite <= 0 || hoehe == null || hoehe <= 0) {
      _hinweis('Bitte gültige Standardmaße größer 0 eingeben.');
      return;
    }

    final anlagentyp = _anlagentypController.text.trim();

    Navigator.of(context).pop(
      PlanSymbol(
        id: widget.vorlage?.id,
        schluessel: widget.vorlage?.schluessel,
        name: name,
        kategorie: _kategorieController.text.trim().isEmpty
            ? 'allgemein'
            : _kategorieController.text.trim(),
        geometrie: _geometrie,
        standardBreite: breite,
        standardHoehe: hoehe,
        empfohlenerAnlagentyp: anlagentyp.isEmpty ? null : anlagentyp,
        version: widget.vorlage?.version ?? 1,
        revision: widget.vorlage?.revision ?? 1,
      ),
    );
  }

  void _hinweis(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _eingabe(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titel = widget.kopie
        ? 'Vorlage duplizieren'
        : widget.vorlage == null
        ? 'Neue Vorlage'
        : 'Vorlage bearbeiten';

    final basisItems = <DropdownMenuItem<String>>[
      if (widget.vorlage != null)
        const DropdownMenuItem(
          value: 'bestehend',
          child: Text('Bestehende Skizze beibehalten'),
        ),
      for (final eintrag in _basisFormen.keys)
        DropdownMenuItem(
          value: eintrag,
          child: Text(_basisNamen[eintrag] ?? eintrag),
        ),
    ];

    return AlertDialog(
      title: Text(titel),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _eingabe(_nameController, 'Name'),
              _eingabe(_kategorieController, 'Kategorie'),
              _eingabe(_anlagentypController, 'Empfohlener Anlagentyp'),
              Row(
                children: [
                  Expanded(
                    child: _eingabe(_breiteController, 'Standardbreite'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: _eingabe(_hoeheController, 'Standardhöhe')),
                ],
              ),
              InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Basisfigur',
                  border: OutlineInputBorder(),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _basis,
                    isExpanded: true,
                    items: basisItems,
                    onChanged: (wert) {
                      if (wert != null) setState(() => _basis = wert);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Vorschau',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                height: 90,
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: CustomPaint(
                  painter: PlanSymbolPainter(
                    geometrie: _geometrie,
                    farbe: Colors.blueGrey,
                  ),
                ),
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
