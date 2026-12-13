import 'package:material_ui/material_ui.dart';

import '../../models/komponenten_vorlage.dart';

class KomponentenvorlageDialog extends StatefulWidget {
  const KomponentenvorlageDialog({super.key, this.vorlage});

  final KomponentenVorlage? vorlage;

  @override
  State<KomponentenvorlageDialog> createState() =>
      _KomponentenvorlageDialogState();
}

class _FeldEingabe {
  _FeldEingabe({
    String name = '',
    this.typ = KomponentenFeldTyp.text,
    String muster = '',
    List<String> optionen = const [],
  }) : nameController = TextEditingController(text: name),
       musterController = TextEditingController(text: muster),
       optionenController = TextEditingController(text: optionen.join(', '));

  final TextEditingController nameController;
  final TextEditingController musterController;
  final TextEditingController optionenController;
  KomponentenFeldTyp typ;

  KomponentenFeld zuFeld() {
    return KomponentenFeld(
      name: nameController.text.trim(),
      typ: typ,
      muster: musterController.text.trim(),
      optionen: typ == KomponentenFeldTyp.auswahl
          ? optionenController.text
                .split(',')
                .map((wert) => wert.trim())
                .where((wert) => wert.isNotEmpty)
                .toList()
          : const [],
    );
  }

  void dispose() {
    nameController.dispose();
    musterController.dispose();
    optionenController.dispose();
  }
}

class _KomponentenvorlageDialogState extends State<KomponentenvorlageDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _beschreibungController;
  final List<_FeldEingabe> _felder = [];

  @override
  void initState() {
    super.initState();

    final vorlage = widget.vorlage;

    _nameController = TextEditingController(text: vorlage?.name ?? '');
    _beschreibungController = TextEditingController(
      text: vorlage?.beschreibung ?? '',
    );

    for (final feld in vorlage?.felder ?? const <KomponentenFeld>[]) {
      _felder.add(
        _FeldEingabe(
          name: feld.name,
          typ: feld.typ,
          muster: feld.muster,
          optionen: feld.optionen,
        ),
      );
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _beschreibungController.dispose();
    for (final feld in _felder) {
      feld.dispose();
    }
    super.dispose();
  }

  void _feldHinzufuegen() {
    setState(() => _felder.add(_FeldEingabe()));
  }

  void _feldEntfernen(int index) {
    setState(() {
      _felder.removeAt(index).dispose();
    });
  }

  void _speichern() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte einen Namen eingeben.')),
      );
      return;
    }

    final felder = [
      for (final feld in _felder)
        if (feld.nameController.text.trim().isNotEmpty) feld.zuFeld(),
    ];

    Navigator.of(context).pop(
      KomponentenVorlage(
        id: widget.vorlage?.id,
        name: name,
        beschreibung: _beschreibungController.text.trim(),
        felder: felder,
        revision: widget.vorlage?.revision ?? 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titel = widget.vorlage == null
        ? 'Neue Komponentenvorlage'
        : 'Komponentenvorlage bearbeiten';

    return AlertDialog(
      title: Text(titel),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name (z. B. Antriebswelle)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _beschreibungController,
                decoration: const InputDecoration(
                  labelText: 'Beschreibung',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Felder',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: _feldHinzufuegen,
                    icon: const Icon(Icons.add),
                    label: const Text('Feld hinzufügen'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_felder.isEmpty)
                Text(
                  'Noch keine Felder. Über „Feld hinzufügen" z. B. Länge, '
                  'Durchmesser oder Innendurchmesser anlegen.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              for (var i = 0; i < _felder.length; i++) _feldZeile(i),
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

  Widget _feldZeile(int index) {
    final feld = _felder[index];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: feld.nameController,
                    decoration: const InputDecoration(
                      labelText: 'Feldname',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 150,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Typ',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<KomponentenFeldTyp>(
                        value: feld.typ,
                        isDense: true,
                        isExpanded: true,
                        items: [
                          for (final typ in KomponentenFeldTyp.values)
                            DropdownMenuItem(
                              value: typ,
                              child: Text(typ.anzeige),
                            ),
                        ],
                        onChanged: (wert) {
                          if (wert != null) {
                            setState(() => feld.typ = wert);
                          }
                        },
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Feld entfernen',
                  onPressed: () => _feldEntfernen(index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: feld.musterController,
                    decoration: const InputDecoration(
                      labelText: 'Musterwert',
                      hintText: 'Wert eingeben',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                if (feld.typ == KomponentenFeldTyp.auswahl) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: feld.optionenController,
                      decoration: const InputDecoration(
                        labelText: 'Optionen (Komma-getrennt)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
