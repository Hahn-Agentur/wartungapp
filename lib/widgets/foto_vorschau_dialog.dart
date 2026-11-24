import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/status_farben.dart';
import '../models/komponenten_foto.dart';
import 'dialogs/text_eingabe_dialog.dart';

class FotoVorschauDialog extends StatefulWidget {
  const FotoVorschauDialog({
    super.key,
    required this.foto,
    required this.onBeschreibungAendern,
    required this.onLoeschen,
    this.bild,
    this.bearbeitbar = true,
  });

  final KomponentenFoto foto;
  final Future<Object?> Function(String beschreibung) onBeschreibungAendern;
  final Future<Object?> Function() onLoeschen;

  /// Optionaler Bildanbieter, z. B. für Tests.
  final ImageProvider? bild;

  /// Wenn `false`, werden Bearbeiten und Löschen ausgeblendet.
  final bool bearbeitbar;

  @override
  State<FotoVorschauDialog> createState() => _FotoVorschauDialogState();
}

class _FotoVorschauDialogState extends State<FotoVorschauDialog> {
  late String _beschreibung;
  bool _arbeitet = false;

  @override
  void initState() {
    super.initState();
    _beschreibung = widget.foto.beschreibung;
  }

  void _fehlerZeigen(Object fehler) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$fehler'), backgroundColor: farbeGefahr),
    );
  }

  Future<void> _bearbeiten() async {
    final neueBeschreibung = await showDialog<String>(
      context: context,
      builder: (dialogContext) => TextEingabeDialog(
        titel: 'Beschreibung bearbeiten',
        label: 'Kurze Beschreibung',
        initialText: _beschreibung,
      ),
    );

    final text = neueBeschreibung?.trim();
    if (!mounted || text == null || text.isEmpty) return;

    setState(() => _arbeitet = true);
    final fehler = await widget.onBeschreibungAendern(text);

    if (!mounted) return;

    setState(() {
      _arbeitet = false;
      if (fehler == null) _beschreibung = text;
    });

    if (fehler != null) _fehlerZeigen(fehler);
  }

  Future<void> _loeschen() async {
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Foto löschen?'),
        content: const Text('Möchtest du diesen Anhang wirklich löschen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (!mounted || bestaetigt != true) return;

    setState(() => _arbeitet = true);
    final fehler = await widget.onLoeschen();

    if (!mounted) return;

    if (fehler == null) {
      Navigator.of(context).pop();
      return;
    }

    setState(() => _arbeitet = false);
    _fehlerZeigen(fehler);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900, maxHeight: 720),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _beschreibung.isEmpty ? 'Foto' : _beschreibung,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (widget.bearbeitbar)
                    IconButton(
                      tooltip: 'Beschreibung bearbeiten',
                      onPressed: _arbeitet ? null : _bearbeiten,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  if (widget.bearbeitbar)
                    IconButton(
                      tooltip: 'Foto löschen',
                      onPressed: _arbeitet ? null : _loeschen,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: farbeGefahr,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Schließen',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Container(
                color: Colors.black87,
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 5,
                  child: Center(
                    child: Image(
                      image: widget.bild ?? FileImage(File(widget.foto.pfad)),
                      errorBuilder: (_, _, _) => const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Bild konnte nicht geladen werden.',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
