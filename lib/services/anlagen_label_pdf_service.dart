import 'dart:io';
import 'dart:typed_data';

import 'package:barcode/barcode.dart' as bc;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/firmendaten.dart';

/// Auswahl, welche Angaben auf dem Anlagen-Etikett erscheinen.
class AnlagenLabelOptionen {
  const AnlagenLabelOptionen({
    this.logo = true,
    this.adresse = true,
    this.telefon = true,
    this.email = false,
    this.zusatztext = '',
  });

  final bool logo;
  final bool adresse;
  final bool telefon;
  final bool email;
  final String zusatztext;

  AnlagenLabelOptionen copyWith({
    bool? logo,
    bool? adresse,
    bool? telefon,
    bool? email,
    String? zusatztext,
  }) {
    return AnlagenLabelOptionen(
      logo: logo ?? this.logo,
      adresse: adresse ?? this.adresse,
      telefon: telefon ?? this.telefon,
      email: email ?? this.email,
      zusatztext: zusatztext ?? this.zusatztext,
    );
  }
}

/// Erzeugt ein druckbares Einzel-Etikett (Standard 50 × 80 mm, Hochformat)
/// mit QR-Code oben und den Angaben darunter.
class AnlagenLabelPdfService {
  const AnlagenLabelPdfService();

  static const double breiteMm = 50;
  static const double hoeheMm = 80;

  Future<Uint8List> erstelle({
    required Firmendaten firma,
    required String anlagenNummer,
    required String anlagenName,
    required String qrLink,
    AnlagenLabelOptionen optionen = const AnlagenLabelOptionen(),
  }) async {
    final dokument = pw.Document();
    final logo = optionen.logo ? await _ladeBytes(firma.logoPfad) : null;

    final pageFormat = PdfPageFormat(
      breiteMm * PdfPageFormat.mm,
      hoeheMm * PdfPageFormat.mm,
    );

    dokument.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(4 * PdfPageFormat.mm),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: bc.Barcode.qrCode(),
                  data: qrLink,
                  width: 26 * PdfPageFormat.mm,
                  height: 26 * PdfPageFormat.mm,
                  drawText: false,
                ),
              ),
              pw.SizedBox(height: 4),
              if (logo != null) ...[
                pw.Image(
                  pw.MemoryImage(logo),
                  height: 10,
                  fit: pw.BoxFit.contain,
                  alignment: pw.Alignment.centerLeft,
                ),
                pw.SizedBox(height: 3),
              ],
              pw.Text(
                'Betreut von',
                style: const pw.TextStyle(
                  fontSize: 6.5,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                firma.name.isEmpty ? '—' : firma.name,
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (optionen.adresse && firma.adresse.isNotEmpty)
                pw.Text(
                  firma.adresse,
                  style: const pw.TextStyle(fontSize: 6.5),
                ),
              if (optionen.telefon && firma.telefon.isNotEmpty)
                pw.Text(
                  'Tel.: ${firma.telefon}',
                  style: const pw.TextStyle(fontSize: 6.5),
                ),
              if (optionen.email && firma.email.isNotEmpty)
                pw.Text(firma.email, style: const pw.TextStyle(fontSize: 6.5)),
              pw.Divider(height: 5, thickness: 0.5, color: PdfColors.grey400),
              pw.Text(
                'Bei Rückfragen:',
                style: const pw.TextStyle(
                  fontSize: 6.5,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                'Anlage $anlagenNummer',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (anlagenName.isNotEmpty)
                pw.Text(anlagenName, style: const pw.TextStyle(fontSize: 7)),
              if (optionen.zusatztext.trim().isNotEmpty) ...[
                pw.SizedBox(height: 3),
                pw.Text(
                  optionen.zusatztext.trim(),
                  style: const pw.TextStyle(
                    fontSize: 6.5,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );

    return dokument.save();
  }

  Future<Uint8List?> _ladeBytes(String? pfad) async {
    if (pfad == null || pfad.isEmpty) return null;

    final datei = File(pfad);

    if (!await datei.exists()) return null;

    return datei.readAsBytes();
  }
}
