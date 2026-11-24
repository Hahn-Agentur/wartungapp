import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/anlagentyp.dart';
import '../../providers/plan_symbole_provider.dart';

class AnlagentypDialog extends ConsumerStatefulWidget {
  const AnlagentypDialog({super.key, this.anlagentyp});

  final Anlagentyp? anlagentyp;

  @override
  ConsumerState<AnlagentypDialog> createState() => _AnlagentypDialogState();
}

class _Zeile {
  _Zeile({String name = '', String stueckzahl = '1'})
    : nameController = TextEditingController(text: name),
      stueckzahlController = TextEditingController(text: stueckzahl);

  final TextEditingController nameController;
  final TextEditingController stueckzahlController;

  void dispose() {
    nameController.dispose();
    stueckzahlController.dispose();
  }
}

class _AnlagentypDialogState extends ConsumerState<AnlagentypDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _beschreibungController;
  late final List<_Zeile> _zeilen;
  String _vorlageId = '';

  @override
  void initState() {
    super.initState();

    final typ = widget.anlagentyp;

    _nameController = TextEditingController(text: typ?.name ?? '');
    _beschreibungController = TextEditingController(
      text: typ?.beschreibung ?? '',
    );
    _vorlageId = typ?.vorlageId ?? '';
    _zeilen = [
      for (final komponente
          in typ?.komponenten ?? const <AnlagentypKomponente>[])
        _Zeile(
          name: komponente.name,
          stueckzahl: komponente.stueckzahl.toString(),
        ),
    ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _beschreibungController.dispose();
    for (final zeile in _zeilen) {
      zeile.dispose();
    }
    super.dispose();
  }

  void _fehler(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _speichern() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _fehler('Bitte einen Namen für den Anlagentyp eingeben.');
      return;
    }

    final komponenten = <AnlagentypKomponente>[];

    for (final zeile in _zeilen) {
      final komponentenName = zeile.nameController.text.trim();
      if (komponentenName.isEmpty) continue;

      final anzahl = int.tryParse(zeile.stueckzahlController.text.trim()) ?? 1;

      komponenten.add(
        AnlagentypKomponente(
          name: komponentenName,
          stueckzahl: anzahl < 1 ? 1 : anzahl,
        ),
      );
    }

    Navigator.of(context).pop(
      Anlagentyp(
        id: widget.anlagentyp?.id,
        revision: widget.anlagentyp?.revision ?? 1,
        name: name,
        beschreibung: _beschreibungController.text.trim(),
        vorlageId: _vorlageId.isEmpty ? null : _vorlageId,
        komponenten: komponenten,
      ),
    );
  }

  Widget _eingabe(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final symboleAsync = ref.watch(planSymboleProvider);

    return AlertDialog(
      title: Text(
        widget.anlagentyp == null
            ? 'Neuen Anlagentyp anlegen'
            : 'Anlagentyp bearbeiten',
      ),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _eingabe(_nameController, 'Name (z. B. Rollenbahn)'),
              _eingabe(_beschreibungController, 'Beschreibung (optional)'),
              symboleAsync.when(
                data: (symbole) => DropdownButtonFormField<String>(
                  initialValue: _vorlageId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Anlagenvorlage (optional)',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Keine Vorlage'),
                    ),
                    for (final symbol in symbole)
                      if (symbol.id != null)
                        DropdownMenuItem(
                          value: symbol.id!,
                          child: Text(
                            symbol.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                  ],
                  onChanged: (wert) => setState(() => _vorlageId = wert ?? ''),
                ),
                loading: () => const SizedBox(
                  height: 56,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox(height: 56),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Standardkomponenten',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _zeilen.add(_Zeile())),
                    icon: const Icon(Icons.add),
                    label: const Text('Komponente'),
                  ),
                ],
              ),
              for (var i = 0; i < _zeilen.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: _zeilen[i].nameController,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _zeilen[i].stueckzahlController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stückzahl',
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Komponente entfernen',
                        onPressed: () =>
                            setState(() => _zeilen.removeAt(i).dispose()),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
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
