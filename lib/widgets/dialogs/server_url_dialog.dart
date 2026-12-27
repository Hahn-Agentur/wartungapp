import 'package:material_ui/material_ui.dart';

import '../../services/api_client.dart';

class ServerUrlDialog extends StatefulWidget {
  const ServerUrlDialog({
    super.key,
    required this.aktuelleUrl,
    this.nurHttps = false,
  });

  final String aktuelleUrl;

  /// Erzwingt eine `https://`-Adresse (im Release-Build aktiv).
  final bool nurHttps;

  @override
  State<ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends State<ServerUrlDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.aktuelleUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _speichern() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pop(_controller.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server-Adresse'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nurHttps
                    ? 'Adresse des Wartungs-Backends. Bitte eine verschlüsselte '
                          'HTTPS-Adresse angeben, '
                          'z. B. https://wartung.example.com.'
                    : 'Adresse des Wartungs-Backends. Im lokalen Debug-Betrieb '
                          'mit http:// und der IP des Rechners, z. B. '
                          'http://192.168.178.24:3000.',
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(
                  labelText: 'Server-URL',
                  hintText: widget.nurHttps
                      ? 'https://wartung.example.com'
                      : 'http://192.168.178.24:3000',
                  border: const OutlineInputBorder(),
                ),
                validator: (wert) =>
                    normalisiereBasisUrl(wert, nurHttps: widget.nurHttps) ==
                        null
                    ? (widget.nurHttps
                          ? 'Bitte eine gültige, verschlüsselte Adresse mit '
                                'https:// eingeben.'
                          : 'Bitte eine gültige Adresse mit http:// oder '
                                'https:// eingeben.')
                    : null,
                onFieldSubmitted: (_) => _speichern(),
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
