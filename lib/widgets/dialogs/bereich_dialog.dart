import 'package:material_ui/material_ui.dart';

import '../../models/bereich.dart';

class BereichDialog extends StatefulWidget {
  const BereichDialog({super.key, this.bereich});

  final Bereich? bereich;

  @override
  State<BereichDialog> createState() => _BereichDialogState();
}

class _BereichDialogState extends State<BereichDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _beschreibungController;

  @override
  void initState() {
    super.initState();

    final bereich = widget.bereich;

    _nameController = TextEditingController(text: bereich?.name ?? '');
    _beschreibungController = TextEditingController(
      text: bereich?.beschreibung ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _beschreibungController.dispose();
    super.dispose();
  }

  void _speichern() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte einen Bereichsnamen eingeben.')),
      );
      return;
    }

    Navigator.of(context).pop(
      Bereich(name: name, beschreibung: _beschreibungController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.bereich == null ? 'Neuen Bereich anlegen' : 'Bereich bearbeiten',
      ),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Bereichsname',
                  hintText: 'z. B. Produktion',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _beschreibungController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Beschreibung',
                  border: OutlineInputBorder(),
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
