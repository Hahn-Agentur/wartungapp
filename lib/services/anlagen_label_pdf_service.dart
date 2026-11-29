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
/// mit großem QR-Code oben und den Angaben darunter.
///
/// Die QR-Größe wird adaptiv berechnet: der QR bekommt möglichst viel Platz
/// (bis [_qrZielMm]); das Logo füllt den Rest. So läuft das Etikett auch mit
/// vielen Feldern nie über.
class AnlagenLabelPdfService {
  const AnlagenLabelPdfService();

  static const double breiteMm = 50;
  static const double hoeheMm = 80;

  static const double _randMm = 4;
  static const double _qrGapMm = 3;
  static const double _qrZielMm = 30;
  static const double _qrMinMm = 18;
  static const double _logoGapMm = 2;
  static const double _logoZielMm = 14;
  static const double _logoMinMm = 6;

  static const double _pt = 0.3528; // Punkte → mm

  static double _zeilenHoehe(double pt) => pt * _pt * 1.25;

  Future<Uint8List> erstelle({
    required Firmendaten firma,
    required String anlagenNummer,
    required String anlagenName,
    required String qrLink,
    AnlagenLabelOptionen optionen = const AnlagenLabelOptionen(),
  }) async {
    final dokument = pw.Document();
    final logoBytes = optionen.logo ? await _ladeBytes(firma.logoPfad) : null;
    final hatLogo = logoBytes != null;

    final zeigeAdresse = optionen.adresse && firma.adresse.isNotEmpty;
    final zeigeTelefon = optionen.telefon && firma.telefon.isNotEmpty;
    final zeigeEmail = optionen.email && firma.email.isNotEmpty;
    final hatAnlagenName = anlagenName.isNotEmpty;
    final zusatztext = optionen.zusatztext.trim();
    final hatZusatz = zusatztext.isNotEmpty;

    // Höhe des Datenblocks schätzen (Punkte → mm).
    double daten = _zeilenHoehe(7) + _zeilenHoehe(12);
    if (zeigeAdresse) daten += _zeilenHoehe(8);
    if (zeigeTelefon) daten += _zeilenHoehe(8);
    if (zeigeEmail) daten += _zeilenHoehe(8);
    daten += 4; // Trennlinie
    daten += _zeilenHoehe(7) + _zeilenHoehe(11);
    if (hatAnlagenName) daten += _zeilenHoehe(8);
    if (hatZusatz) daten += _zeilenHoehe(7);

    final nutzbar = hoeheMm - 2 * _randMm;
    final frei = nutzbar - _qrGapMm;
    final ueberschuss = frei - daten;

    double qrGroesse;
    double logoHoehe = 0;

    if (hatLogo) {
      // QR bevorzugen; das Logo bekommt den verbleibenden Platz.
      qrGroesse = (ueberschuss - _logoMinMm - _logoGapMm)
          .clamp(_qrMinMm, _qrZielMm)
          .toDouble();
      logoHoehe = (ueberschuss - qrGroesse - _logoGapMm)
          .clamp(_logoMinMm, _logoZielMm)
          .toDouble();
    } else {
      qrGroesse = ueberschuss.clamp(_qrMinMm, _qrZielMm).toDouble();
    }

    final pageFormat = PdfPageFormat(
      breiteMm * PdfPageFormat.mm,
      hoeheMm * PdfPageFormat.mm,
    );

    dokument.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.all(_randMm * PdfPageFormat.mm),
        build: (context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: bc.Barcode.qrCode(),
                  data: qrLink,
                  width: qrGroesse * PdfPageFormat.mm,
                  height: qrGroesse * PdfPageFormat.mm,
                  drawText: false,
                ),
              ),
              pw.SizedBox(height: _qrGapMm),
              if (logoBytes != null && logoHoehe > 0) ...[
                pw.Image(
                  pw.MemoryImage(logoBytes),
                  height: logoHoehe,
                  fit: pw.BoxFit.contain,
                  alignment: pw.Alignment.centerLeft,
                ),
                pw.SizedBox(height: _logoGapMm),
              ],
              pw.Text(
                'Betreut von',
                style: const pw.TextStyle(
                  fontSize: 7,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                firma.name.isEmpty ? '—' : firma.name,
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (zeigeAdresse)
                pw.Text(firma.adresse, style: const pw.TextStyle(fontSize: 8)),
              if (zeigeTelefon)
                pw.Text(
                  'Tel.: ${firma.telefon}',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              if (zeigeEmail)
                pw.Text(firma.email, style: const pw.TextStyle(fontSize: 8)),
              pw.Divider(height: 5, thickness: 0.5, color: PdfColors.grey400),
              pw.Text(
                'Bei Rückfragen:',
                style: const pw.TextStyle(
                  fontSize: 7,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                'Anlage $anlagenNummer',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (hatAnlagenName)
                pw.Text(anlagenName, style: const pw.TextStyle(fontSize: 8)),
              if (hatZusatz) ...[
                pw.SizedBox(height: 3),
                pw.Text(
                  zusatztext,
                  style: const pw.TextStyle(
                    fontSize: 7,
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
