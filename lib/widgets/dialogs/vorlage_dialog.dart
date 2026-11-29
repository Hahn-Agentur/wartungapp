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
        {'typ': 'kreis', 'cx': 0.5, 'cy': 0.5, 'r': 0.42},
      ],
    },
    'rollenfoerderer': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.05, 'y': 0.3, 'breite': 0.9, 'hoehe': 0.4},
        {'typ': 'linie', 'x1': 0.18, 'y1': 0.3, 'x2': 0.18, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.32, 'y1': 0.3, 'x2': 0.32, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.46, 'y1': 0.3, 'x2': 0.46, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.6, 'y1': 0.3, 'x2': 0.6, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.74, 'y1': 0.3, 'x2': 0.74, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.88, 'y1': 0.3, 'x2': 0.88, 'y2': 0.7},
      ],
    },
    'gurtfoerderer': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.05, 'y': 0.3, 'breite': 0.9, 'hoehe': 0.4},
        {'typ': 'linie', 'x1': 0.05, 'y1': 0.5, 'x2': 0.95, 'y2': 0.5},
      ],
    },
    'kettenfoerderer': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.05, 'y': 0.35, 'breite': 0.9, 'hoehe': 0.3},
        {'typ': 'kreis', 'cx': 0.2, 'cy': 0.5, 'r': 0.06},
        {'typ': 'kreis', 'cx': 0.35, 'cy': 0.5, 'r': 0.06},
        {'typ': 'kreis', 'cx': 0.5, 'cy': 0.5, 'r': 0.06},
        {'typ': 'kreis', 'cx': 0.65, 'cy': 0.5, 'r': 0.06},
        {'typ': 'kreis', 'cx': 0.8, 'cy': 0.5, 'r': 0.06},
      ],
    },
    'steigfoerderer': {
      'primitive': [
        {'typ': 'linie', 'x1': 0.05, 'y1': 0.78, 'x2': 0.95, 'y2': 0.28},
        {'typ': 'linie', 'x1': 0.05, 'y1': 0.92, 'x2': 0.95, 'y2': 0.42},
      ],
    },
    'palettenfoerderer': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.05, 'y': 0.44, 'breite': 0.9, 'hoehe': 0.24},
        {'typ': 'rechteck', 'x': 0.1, 'y': 0.16, 'breite': 0.24, 'hoehe': 0.18},
        {
          'typ': 'rechteck',
          'x': 0.38,
          'y': 0.16,
          'breite': 0.24,
          'hoehe': 0.18,
        },
        {
          'typ': 'rechteck',
          'x': 0.66,
          'y': 0.16,
          'breite': 0.24,
          'hoehe': 0.18,
        },
      ],
    },
    'drehtisch': {
      'primitive': [
        {'typ': 'kreis', 'cx': 0.5, 'cy': 0.5, 'r': 0.34},
        {'typ': 'linie', 'x1': 0.26, 'y1': 0.26, 'x2': 0.74, 'y2': 0.74},
        {'typ': 'linie', 'x1': 0.26, 'y1': 0.74, 'x2': 0.74, 'y2': 0.26},
      ],
    },
    'hubtisch': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.2, 'y': 0.5, 'breite': 0.6, 'hoehe': 0.34},
        {'typ': 'linie', 'x1': 0.5, 'y1': 0.42, 'x2': 0.5, 'y2': 0.1},
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.4, 'y': 0.22},
            {'x': 0.5, 'y': 0.1},
            {'x': 0.6, 'y': 0.22},
          ],
        },
      ],
    },
    'heber': {
      'primitive': [
        {
          'typ': 'rechteck',
          'x': 0.36,
          'y': 0.08,
          'breite': 0.28,
          'hoehe': 0.84,
        },
        {'typ': 'linie', 'x1': 0.26, 'y1': 0.62, 'x2': 0.74, 'y2': 0.62},
        {'typ': 'linie', 'x1': 0.5, 'y1': 0.56, 'x2': 0.5, 'y2': 0.2},
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.42, 'y': 0.3},
            {'x': 0.5, 'y': 0.2},
            {'x': 0.58, 'y': 0.3},
          ],
        },
      ],
    },
    'eckumsetzer': {
      'primitive': [
        {
          'typ': 'rechteck',
          'x': 0.14,
          'y': 0.14,
          'breite': 0.72,
          'hoehe': 0.72,
        },
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.3, 'y': 0.3},
            {'x': 0.3, 'y': 0.7},
            {'x': 0.7, 'y': 0.7},
          ],
        },
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.6, 'y': 0.62},
            {'x': 0.7, 'y': 0.7},
            {'x': 0.6, 'y': 0.78},
          ],
        },
      ],
    },
    'uebergabeeinheit': {
      'primitive': [
        {
          'typ': 'rechteck',
          'x': 0.36,
          'y': 0.36,
          'breite': 0.28,
          'hoehe': 0.28,
        },
        {'typ': 'linie', 'x1': 0.05, 'y1': 0.5, 'x2': 0.36, 'y2': 0.5},
        {'typ': 'linie', 'x1': 0.64, 'y1': 0.5, 'x2': 0.9, 'y2': 0.5},
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.82, 'y': 0.42},
            {'x': 0.92, 'y': 0.5},
            {'x': 0.82, 'y': 0.58},
          ],
        },
      ],
    },
    'rollenkurve': {
      'primitive': [
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.9, 'y': 0.18},
            {'x': 0.6, 'y': 0.18},
            {'x': 0.35, 'y': 0.32},
            {'x': 0.2, 'y': 0.56},
            {'x': 0.2, 'y': 0.9},
          ],
        },
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.9, 'y': 0.4},
            {'x': 0.66, 'y': 0.4},
            {'x': 0.46, 'y': 0.52},
            {'x': 0.36, 'y': 0.68},
            {'x': 0.36, 'y': 0.9},
          ],
        },
        {'typ': 'linie', 'x1': 0.78, 'y1': 0.18, 'x2': 0.82, 'y2': 0.4},
        {'typ': 'linie', 'x1': 0.56, 'y1': 0.22, 'x2': 0.62, 'y2': 0.44},
        {'typ': 'linie', 'x1': 0.36, 'y1': 0.42, 'x2': 0.48, 'y2': 0.56},
        {'typ': 'linie', 'x1': 0.24, 'y1': 0.66, 'x2': 0.4, 'y2': 0.72},
      ],
    },
    'gurtkurve': {
      'primitive': [
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.9, 'y': 0.18},
            {'x': 0.6, 'y': 0.18},
            {'x': 0.35, 'y': 0.32},
            {'x': 0.2, 'y': 0.56},
            {'x': 0.2, 'y': 0.9},
          ],
        },
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.9, 'y': 0.4},
            {'x': 0.66, 'y': 0.4},
            {'x': 0.46, 'y': 0.52},
            {'x': 0.36, 'y': 0.68},
            {'x': 0.36, 'y': 0.9},
          ],
        },
      ],
    },
    'stapler': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.28, 'y': 0.58, 'breite': 0.44, 'hoehe': 0.3},
        {
          'typ': 'rechteck',
          'x': 0.28,
          'y': 0.34,
          'breite': 0.44,
          'hoehe': 0.22,
        },
        {'typ': 'rechteck', 'x': 0.34, 'y': 0.12, 'breite': 0.32, 'hoehe': 0.2},
      ],
    },
    'entstapler': {
      'primitive': [
        {
          'typ': 'rechteck',
          'x': 0.28,
          'y': 0.62,
          'breite': 0.44,
          'hoehe': 0.26,
        },
        {
          'typ': 'rechteck',
          'x': 0.34,
          'y': 0.44,
          'breite': 0.32,
          'hoehe': 0.16,
        },
        {'typ': 'linie', 'x1': 0.5, 'y1': 0.4, 'x2': 0.5, 'y2': 0.1},
        {
          'typ': 'polylinie',
          'punkte': [
            {'x': 0.4, 'y': 0.2},
            {'x': 0.5, 'y': 0.1},
            {'x': 0.6, 'y': 0.2},
          ],
        },
      ],
    },
    'staurollenfoerderer': {
      'primitive': [
        {'typ': 'rechteck', 'x': 0.05, 'y': 0.3, 'breite': 0.9, 'hoehe': 0.4},
        {'typ': 'linie', 'x1': 0.16, 'y1': 0.3, 'x2': 0.16, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.26, 'y1': 0.3, 'x2': 0.26, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.36, 'y1': 0.3, 'x2': 0.36, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.5, 'y1': 0.3, 'x2': 0.5, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.6, 'y1': 0.3, 'x2': 0.6, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.7, 'y1': 0.3, 'x2': 0.7, 'y2': 0.7},
        {'typ': 'linie', 'x1': 0.84, 'y1': 0.3, 'x2': 0.84, 'y2': 0.7},
      ],
    },
  };

  static const _basisNamen = <String, String>{
    'rechteck': 'Rechteck',
    'kreis': 'Kreis',
    'rollenfoerderer': 'Rollenförderer',
    'gurtfoerderer': 'Gurtförderer',
    'kettenfoerderer': 'Kettenförderer',
    'steigfoerderer': 'Steigförderer',
    'palettenfoerderer': 'Palettenförderer',
    'drehtisch': 'Drehtisch',
    'hubtisch': 'Hubtisch',
    'heber': 'Heber',
    'eckumsetzer': 'Eckumsetzer',
    'uebergabeeinheit': 'Übergabeeinheit',
    'rollenkurve': 'Rollenkurve',
    'gurtkurve': 'Gurtkurve',
    'stapler': 'Stapler',
    'entstapler': 'Entstapler',
    'staurollenfoerderer': 'Staurollenförderer',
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

  /// Geometrie für die Mini-Vorschau eines Auswahl-Eintrags.
  Map<String, dynamic> _geometrieFuer(String schluessel) {
    if (schluessel == 'bestehend') {
      return widget.vorlage?.geometrie ?? _basisFormen['rechteck']!;
    }

    return _basisFormen[schluessel] ?? _basisFormen['rechteck']!;
  }

  /// Kleine Vorschau (Symbol) für einen Eintrag.
  Widget _vorschau(String schluessel) {
    return SizedBox(
      width: 40,
      height: 26,
      child: CustomPaint(
        painter: PlanSymbolPainter(
          geometrie: _geometrieFuer(schluessel),
          farbe: Colors.blueGrey,
        ),
      ),
    );
  }

  Widget _basisEintrag(String schluessel, String name) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [_vorschau(schluessel), const SizedBox(width: 10), Text(name)],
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
        DropdownMenuItem(
          value: 'bestehend',
          child: _basisEintrag('bestehend', 'Bestehende Skizze beibehalten'),
        ),
      for (final eintrag in _basisFormen.keys)
        DropdownMenuItem(
          value: eintrag,
          child: _basisEintrag(eintrag, _basisNamen[eintrag] ?? eintrag),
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
