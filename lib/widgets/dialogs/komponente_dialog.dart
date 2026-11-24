import 'package:material_ui/material_ui.dart';

import '../../models/anlagen_komponente.dart';
import '../../models/komponenten_status.dart';

class KomponenteDialog extends StatefulWidget {
  const KomponenteDialog({super.key, this.komponente});

  final AnlagenKomponente? komponente;

  @override
  State<KomponenteDialog> createState() => _KomponenteDialogState();
}

class _KomponenteDialogState extends State<KomponenteDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _nummerController;
  late final TextEditingController _stueckzahlController;
  late final TextEditingController _beschreibungController;

  late KomponentenStatus _ausgewaehlterStatus;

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
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nummerController.dispose();
    _stueckzahlController.dispose();
    _beschreibungController.dispose();
    super.dispose();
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

    Navigator.of(context).pop(
      AnlagenKomponente(
        name: _nameController.text.trim(),
        nummer: _nummerController.text.trim(),
        stueckzahl: stueckzahl,
        beschreibung: _beschreibungController.text.trim(),
        status: _ausgewaehlterStatus,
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
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
