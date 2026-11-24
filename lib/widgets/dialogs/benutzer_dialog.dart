import 'package:material_ui/material_ui.dart';

import '../../models/benutzer.dart';

/// Ergebnis des [BenutzerDialog].
class BenutzerFormular {
  const BenutzerFormular({
    required this.name,
    required this.email,
    required this.passwort,
    required this.rolle,
  });

  final String name;
  final String email;

  /// Leer bedeutet beim Bearbeiten: Passwort unverändert lassen.
  final String passwort;
  final BenutzerRolle rolle;
}

class BenutzerDialog extends StatefulWidget {
  const BenutzerDialog({super.key, this.benutzer});

  final Benutzer? benutzer;

  @override
  State<BenutzerDialog> createState() => _BenutzerDialogState();
}

class _BenutzerDialogState extends State<BenutzerDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwortController;
  late BenutzerRolle _rolle;

  bool get _istNeu => widget.benutzer == null;

  @override
  void initState() {
    super.initState();

    final benutzer = widget.benutzer;

    _nameController = TextEditingController(text: benutzer?.name ?? '');
    _emailController = TextEditingController(text: benutzer?.email ?? '');
    _passwortController = TextEditingController();
    _rolle = benutzer?.rolle ?? BenutzerRolle.techniker;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwortController.dispose();
    super.dispose();
  }

  void _fehler(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _speichern() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final passwort = _passwortController.text;

    if (name.isEmpty) {
      _fehler('Bitte einen Namen eingeben.');
      return;
    }

    if (_istNeu && (email.isEmpty || !email.contains('@'))) {
      _fehler('Bitte eine gültige E-Mail-Adresse eingeben.');
      return;
    }

    if (passwort.isNotEmpty && passwort.length < 8) {
      _fehler('Das Passwort muss mindestens 8 Zeichen haben.');
      return;
    }

    if (_istNeu && passwort.isEmpty) {
      _fehler('Bitte ein Passwort mit mindestens 8 Zeichen eingeben.');
      return;
    }

    Navigator.of(context).pop(
      BenutzerFormular(
        name: name,
        email: email,
        passwort: passwort,
        rolle: _rolle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_istNeu ? 'Neuen Benutzer anlegen' : 'Benutzer bearbeiten'),
      content: SizedBox(
        width: 450,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              TextField(
                controller: _emailController,
                enabled: _istNeu,
                decoration: InputDecoration(
                  labelText: 'E-Mail',
                  border: const OutlineInputBorder(),
                  helperText: _istNeu
                      ? null
                      : 'Die E-Mail-Adresse kann nicht geändert werden.',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwortController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: _istNeu ? 'Passwort' : 'Neues Passwort (optional)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<BenutzerRolle>(
                initialValue: _rolle,
                decoration: const InputDecoration(
                  labelText: 'Rolle',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final rolle in BenutzerRolle.values)
                    DropdownMenuItem(value: rolle, child: Text(rolle.label)),
                ],
                onChanged: (wert) {
                  if (wert != null) setState(() => _rolle = wert);
                },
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
