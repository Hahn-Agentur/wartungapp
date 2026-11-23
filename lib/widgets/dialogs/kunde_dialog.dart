import 'package:material_ui/material_ui.dart';

import '../../models/kunde.dart';

class KundeDialog extends StatefulWidget {
  const KundeDialog({super.key, this.kunde});

  final Kunde? kunde;

  @override
  State<KundeDialog> createState() => _KundeDialogState();
}

class _KundeDialogState extends State<KundeDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _nummerController;
  late final TextEditingController _adresseController;
  late final TextEditingController _kontaktController;
  late final TextEditingController _telefonController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();

    final kunde = widget.kunde;

    _nameController = TextEditingController(text: kunde?.name ?? '');
    _nummerController = TextEditingController(text: kunde?.nummer ?? '');
    _adresseController = TextEditingController(text: kunde?.adresse ?? '');
    _kontaktController = TextEditingController(
      text: kunde?.ansprechpartner ?? '',
    );
    _telefonController = TextEditingController(text: kunde?.telefon ?? '');
    _emailController = TextEditingController(text: kunde?.email ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nummerController.dispose();
    _adresseController.dispose();
    _kontaktController.dispose();
    _telefonController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _speichern() {
    final name = _nameController.text.trim();
    final nummer = _nummerController.text.trim();

    if (name.isEmpty || nummer.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte Firmenname und Kundennummer eingeben.'),
        ),
      );
      return;
    }

    Navigator.of(context).pop(
      Kunde(
        name: name,
        nummer: nummer,
        adresse: _adresseController.text.trim(),
        ansprechpartner: _kontaktController.text.trim(),
        telefon: _telefonController.text.trim(),
        email: _emailController.text.trim(),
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
        widget.kunde == null ? 'Neuen Kunden anlegen' : 'Kunde bearbeiten',
      ),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _eingabe(_nameController, 'Firmenname'),
              _eingabe(_nummerController, 'Kundennummer'),
              _eingabe(_adresseController, 'Anschrift'),
              _eingabe(_kontaktController, 'Ansprechpartner'),
              _eingabe(_telefonController, 'Telefon'),
              _eingabe(_emailController, 'E-Mail'),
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
