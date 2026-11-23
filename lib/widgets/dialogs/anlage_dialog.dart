import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/anlage.dart';
import '../../providers/plan_symbole_provider.dart';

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

    Navigator.of(context).pop(
      Anlage(
        name: _nameController.text.trim(),
        nummer: _nummerController.text.trim(),
        typ: _typ ?? '',
        beschreibung: _beschreibungController.text.trim(),
      ),
    );
  }

  Widget _anlagentypFeld() {
    final symboleAsync = ref.watch(planSymboleProvider);

    if (symboleAsync.isLoading) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Anlagentyp',
            border: OutlineInputBorder(),
          ),
          child: LinearProgressIndicator(),
        ),
      );
    }

    if (symboleAsync.hasError) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Anlagentyp',
            border: OutlineInputBorder(),
            hintText: 'Vorlagen konnten nicht geladen werden.',
          ),
          child: SizedBox.shrink(),
        ),
      );
    }

    final symbole = symboleAsync.value ?? const [];
    final typen = <String>{
      for (final symbol in symbole)
        if ((symbol.empfohlenerAnlagentyp ?? symbol.name).trim().isNotEmpty)
          (symbol.empfohlenerAnlagentyp ?? symbol.name).trim(),
      if ((_typ ?? '').trim().isNotEmpty) _typ!.trim(),
    }.toList()..sort();

    if (typen.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Anlagentyp',
            border: OutlineInputBorder(),
            hintText: 'Bitte zuerst unter Vorlagen einen Anlagentyp anlegen.',
          ),
          child: SizedBox.shrink(),
        ),
      );
    }

    final ausgewaehlt = typen.contains(_typ) ? _typ : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InputDecorator(
        decoration: const InputDecoration(
          labelText: 'Anlagentyp',
          border: OutlineInputBorder(),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: ausgewaehlt,
            hint: const Text('Anlagentyp wählen'),
            isExpanded: true,
            items: [
              for (final typ in typen)
                DropdownMenuItem(value: typ, child: Text(typ)),
            ],
            onChanged: (wert) => setState(() => _typ = wert),
          ),
        ),
      ),
    );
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
    return AlertDialog(
      title: Text(
        widget.anlage == null ? 'Neue Anlage anlegen' : 'Anlage bearbeiten',
      ),
      content: SizedBox(
        width: 450,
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
