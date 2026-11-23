import 'package:material_ui/material_ui.dart';

class TextEingabeDialog extends StatefulWidget {
  const TextEingabeDialog({
    super.key,
    required this.titel,
    required this.label,
    this.initialText = '',
    this.hint,
    this.bestaetigenText = 'Speichern',
  });

  final String titel;
  final String label;
  final String initialText;
  final String? hint;
  final String bestaetigenText;

  @override
  State<TextEingabeDialog> createState() => _TextEingabeDialogState();
}

class _TextEingabeDialogState extends State<TextEingabeDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _speichern() {
    Navigator.of(context).pop(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titel),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: widget.hint,
            border: const OutlineInputBorder(),
          ),
          onSubmitted: (_) => _speichern(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _speichern,
          child: Text(widget.bestaetigenText),
        ),
      ],
    );
  }
}
