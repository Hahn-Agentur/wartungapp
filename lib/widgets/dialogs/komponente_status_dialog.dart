import 'package:material_ui/material_ui.dart';

import '../../models/anlagen_komponente.dart';
import '../../models/komponenten_status.dart';

typedef KomponentenStatusWechsel = ({
  KomponentenStatus status,
  String bemerkung,
});

class KomponenteStatusDialog extends StatefulWidget {
  const KomponenteStatusDialog({
    super.key,
    required this.komponente,
    this.erlaubeBestaetigung = false,
  });

  final AnlagenKomponente komponente;

  /// Im Wartungskontext darf derselbe Status als Prüfung bestätigt werden.
  final bool erlaubeBestaetigung;

  @override
  State<KomponenteStatusDialog> createState() => _KomponenteStatusDialogState();
}

class _KomponenteStatusDialogState extends State<KomponenteStatusDialog> {
  late KomponentenStatus _status;
  late final TextEditingController _bemerkungController;

  @override
  void initState() {
    super.initState();

    _status = widget.komponente.status;
    _bemerkungController = TextEditingController();
  }

  @override
  void dispose() {
    _bemerkungController.dispose();
    super.dispose();
  }

  void _speichern() {
    if (_status == widget.komponente.status && !widget.erlaubeBestaetigung) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Der Status ist unverändert.')),
      );
      return;
    }

    Navigator.of(context)
        .pop((status: _status, bemerkung: _bemerkungController.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.erlaubeBestaetigung ? 'Status erfassen' : 'Status ändern',
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.komponente.name} • ${widget.komponente.nummer}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<KomponentenStatus>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Neuer Status',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final status in KomponentenStatus.values)
                    DropdownMenuItem(value: status, child: Text(status.label)),
                ],
                onChanged: (wert) {
                  if (wert != null) setState(() => _status = wert);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _bemerkungController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Bemerkung (optional)',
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
        FilledButton(onPressed: _speichern, child: const Text('Übernehmen')),
      ],
    );
  }
}
