import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/anlage.dart';
import '../../models/anlagentyp.dart';
import '../../providers/anlagentypen_provider.dart';

/// Ergebnis des [AnlageDialog]: die Anlage plus optionale Angaben, ob die
/// Standardkomponenten eines Anlagentyps übernommen werden sollen.
class AnlageDialogErgebnis {
  const AnlageDialogErgebnis({
    required this.anlage,
    this.anlagentypId,
    this.komponentenUebernehmen = false,
  });

  final Anlage anlage;
  final String? anlagentypId;
  final bool komponentenUebernehmen;
}

class AnlageDialog extends ConsumerStatefulWidget {
  const AnlageDialog({super.key, this.anlage});

  final Anlage? anlage;

  @override
  ConsumerState<AnlageDialog> createState() => _AnlageDialogState();
}

class _AnlageDialogState extends ConsumerState<AnlageDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _nummerController;
  late final TextEditingController _beschreibungController;

  String? _typ;
  bool _komponentenUebernehmen = false;

  @override
  void initState() {
    super.initState();

    final anlage = widget.anlage;

    _nameController = TextEditingController(text: anlage?.name ?? '');
    _nummerController = TextEditingController(text: anlage?.nummer ?? '');
    _beschreibungController = TextEditingController(
      text: anlage?.beschreibung ?? '',
    );
    _typ = anlage?.typ;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nummerController.dispose();
    _beschreibungController.dispose();
    super.dispose();
  }

  Anlagentyp? _gewaehlterTyp(List<Anlagentyp> typen) {
    for (final typ in typen) {
      if (typ.name == _typ) return typ;
    }
    return null;
  }

  void _speichern() {
    if (_nameController.text.trim().isEmpty ||
        _nummerController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte Anlagenname und Anlagennummer eingeben.'),
        ),
      );
      return;
    }

    final typen = ref.read(anlagentypenProvider).value ?? const [];
    final gewaehlt = _gewaehlterTyp(typen);
    final uebernehmen =
        widget.anlage == null &&
        _komponentenUebernehmen &&
        gewaehlt != null &&
        gewaehlt.komponenten.isNotEmpty;

    Navigator.of(context).pop(
      AnlageDialogErgebnis(
        anlage: Anlage(
          name: _nameController.text.trim(),
          nummer: _nummerController.text.trim(),
          typ: _typ ?? '',
          beschreibung: _beschreibungController.text.trim(),
        ),
        anlagentypId: uebernehmen ? gewaehlt.id : null,
        komponentenUebernehmen: uebernehmen,
      ),
    );
  }

  Widget _anlagentypFeld() {
    final typenAsync = ref.watch(anlagentypenProvider);

    if (typenAsync.isLoading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: LinearProgressIndicator(),
      );
    }

    if (typenAsync.hasError) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Text('Anlagentypen konnten nicht geladen werden.'),
      );
    }

    final typen = typenAsync.value ?? const [];
    final namen = <String>{
      for (final typ in typen)
        if (typ.name.trim().isNotEmpty) typ.name.trim(),
      if ((_typ ?? '').trim().isNotEmpty) _typ!.trim(),
    }.toList()..sort();

    if (namen.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Anlagentyp',
            hintText: 'Bitte zuerst unter Vorlagen einen Anlagentyp anlegen.',
          ),
          child: SizedBox.shrink(),
        ),
      );
    }

    final ausgewaehlt = namen.contains(_typ) ? _typ : null;
    final gewaehlt = _gewaehlterTyp(typen);
    final hatKomponenten = gewaehlt != null && gewaehlt.komponenten.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InputDecorator(
            decoration: const InputDecoration(labelText: 'Anlagentyp'),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: ausgewaehlt,
                hint: const Text('Anlagentyp wählen'),
                isExpanded: true,
                items: [
                  for (final name in namen)
                    DropdownMenuItem(value: name, child: Text(name)),
                ],
                onChanged: (wert) => setState(() {
                  _typ = wert;
                  _komponentenUebernehmen = false;
                }),
              ),
            ),
          ),
        ),
        if (widget.anlage == null && hatKomponenten)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Komponenten aus Anlagentyp übernehmen'),
              subtitle: Text(
                '${gewaehlt.komponenten.length} Standardkomponente(n) '
                'anlegen (Nummern bleiben leer)',
              ),
              value: _komponentenUebernehmen,
              onChanged: (wert) =>
                  setState(() => _komponentenUebernehmen = wert),
            ),
          ),
      ],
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
    return AlertDialog(
      title: Text(
        widget.anlage == null ? 'Neue Anlage anlegen' : 'Anlage bearbeiten',
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _eingabe(_nameController, 'Anlagenname'),
              _eingabe(_nummerController, 'Anlagennummer'),
              _anlagentypFeld(),
              _eingabe(_beschreibungController, 'Beschreibung'),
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
}
