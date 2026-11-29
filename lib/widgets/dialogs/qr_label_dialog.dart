import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../models/firmendaten.dart';
import '../../services/anlagen_label_pdf_service.dart';

/// Dialog zum Gestalten und Drucken eines Anlagen-Etiketts (QR + Firmendaten).
class QrLabelDialog extends StatefulWidget {
  const QrLabelDialog({
    super.key,
    required this.firma,
    required this.anlagenNummer,
    required this.anlagenName,
    required this.qrLink,
  });

  final Firmendaten firma;
  final String anlagenNummer;
  final String anlagenName;
  final String qrLink;

  @override
  State<QrLabelDialog> createState() => _QrLabelDialogState();
}

class _QrLabelDialogState extends State<QrLabelDialog> {
  static const _service = AnlagenLabelPdfService();

  final TextEditingController _zusatztext = TextEditingController();

  bool _logo = true;
  bool _adresse = true;
  bool _telefon = true;
  bool _email = false;
  bool _arbeitet = false;

  @override
  void dispose() {
    _zusatztext.dispose();
    super.dispose();
  }

  AnlagenLabelOptionen get _optionen => AnlagenLabelOptionen(
    logo: _logo,
    adresse: _adresse,
    telefon: _telefon,
    email: _email,
    zusatztext: _zusatztext.text,
  );

  Future<Uint8List> _pdfBytes() {
    return _service.erstelle(
      firma: widget.firma,
      anlagenNummer: widget.anlagenNummer,
      anlagenName: widget.anlagenName,
      qrLink: widget.qrLink,
      optionen: _optionen,
    );
  }

  void _fehlerZeigen(Object fehler) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Fehler: $fehler')));
  }

  Future<void> _drucken() async {
    if (_arbeitet) return;
    setState(() => _arbeitet = true);

    try {
      final bytes = await _pdfBytes();
      if (!mounted) return;
      await Printing.layoutPdf(
        onLayout: (format) async => bytes,
        name: 'anlage-${widget.anlagenNummer}.pdf',
      );
    } catch (fehler) {
      if (mounted) _fehlerZeigen(fehler);
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  Future<void> _speichern() async {
    if (_arbeitet) return;
    setState(() => _arbeitet = true);

    try {
      final bytes = await _pdfBytes();
      final pfad = await FileSaver.instance.saveAs(
        name: 'anlage-${widget.anlagenNummer}',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        dialogTitle: 'Etikett speichern',
        initialDirectory: '/storage/emulated/0/Download',
      );

      if (!mounted || pfad == null) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Etikett gespeichert: $pfad')));
    } catch (fehler) {
      if (mounted) _fehlerZeigen(fehler);
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Etikett drucken',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _Vorschau(
                firma: widget.firma,
                anlagenNummer: widget.anlagenNummer,
                anlagenName: widget.anlagenName,
                qrLink: widget.qrLink,
                optionen: _optionen,
              ),
              const SizedBox(height: 16),
              const Text(
                'Inhalt',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              _Schalter(
                titel: 'Logo',
                wert: _logo,
                aktiv: widget.firma.logoPfad != null,
                onChanged: (wert) => setState(() => _logo = wert),
              ),
              _Schalter(
                titel: 'Adresse',
                wert: _adresse,
                aktiv: widget.firma.adresse.isNotEmpty,
                onChanged: (wert) => setState(() => _adresse = wert),
              ),
              _Schalter(
                titel: 'Telefon',
                wert: _telefon,
                aktiv: widget.firma.telefon.isNotEmpty,
                onChanged: (wert) => setState(() => _telefon = wert),
              ),
              _Schalter(
                titel: 'E-Mail',
                wert: _email,
                aktiv: widget.firma.email.isNotEmpty,
                onChanged: (wert) => setState(() => _email = wert),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _zusatztext,
                decoration: const InputDecoration(
                  labelText: 'Zusatztext (optional)',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: _arbeitet
                        ? null
                        : () => Navigator.of(context).pop(),
                    child: const Text('Schließen'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _arbeitet ? null : _speichern,
                    icon: const Icon(Icons.save_alt),
                    label: const Text('Speichern'),
                  ),
                  FilledButton.icon(
                    onPressed: _arbeitet ? null : _drucken,
                    icon: _arbeitet
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print_outlined),
                    label: const Text('Drucken'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Etikett 50 × 80 mm (Hochformat)',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Schalter extends StatelessWidget {
  const _Schalter({
    required this.titel,
    required this.wert,
    required this.aktiv,
    required this.onChanged,
  });

  final String titel;
  final bool wert;
  final bool aktiv;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: wert,
      onChanged: aktiv ? (neu) => onChanged(neu ?? false) : null,
      title: Text(titel),
      subtitle: aktiv ? null : const Text('Keine Angabe hinterlegt'),
      dense: true,
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
    );
  }
}

/// Flutter-Vorschau im Verhältnis 50:80 (Hochformat, QR oben, Daten unten).
class _Vorschau extends StatelessWidget {
  const _Vorschau({
    required this.firma,
    required this.anlagenNummer,
    required this.anlagenName,
    required this.qrLink,
    required this.optionen,
  });

  final Firmendaten firma;
  final String anlagenNummer;
  final String anlagenName;
  final String qrLink;
  final AnlagenLabelOptionen optionen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final logoPfad = firma.logoPfad;
    final zeigeLogo = optionen.logo && logoPfad != null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(10),
      child: AspectRatio(
        aspectRatio:
            AnlagenLabelPdfService.breiteMm / AnlagenLabelPdfService.hoeheMm,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final qrGroesse = math.min(
              constraints.maxWidth * 0.62,
              constraints.maxHeight * 0.44,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: SizedBox(
                    width: qrGroesse,
                    height: qrGroesse,
                    child: QrImageView(
                      data: qrLink,
                      version: QrVersions.auto,
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (zeigeLogo)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 5),
                            child: Image.file(
                              File(logoPfad),
                              height: 70,
                              alignment: Alignment.centerLeft,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                        const Text(
                          'Betreut von',
                          style: TextStyle(fontSize: 12, color: Colors.black54),
                        ),
                        Text(
                          firma.name.isEmpty ? '—' : firma.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        if (optionen.adresse && firma.adresse.isNotEmpty)
                          Text(
                            firma.adresse,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        if (optionen.telefon && firma.telefon.isNotEmpty)
                          Text(
                            'Tel.: ${firma.telefon}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        if (optionen.email && firma.email.isNotEmpty)
                          Text(
                            firma.email,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        const Divider(height: 12),
                        const Text(
                          'Bei Rückfragen:',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                        Text(
                          'Anlage $anlagenNummer',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        if (anlagenName.isNotEmpty)
                          Text(
                            anlagenName,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                        if (optionen.zusatztext.trim().isNotEmpty)
                          Text(
                            optionen.zusatztext.trim(),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
