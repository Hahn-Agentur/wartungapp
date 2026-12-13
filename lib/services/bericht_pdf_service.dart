import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/format.dart';
import '../models/bericht.dart';
import '../models/firmendaten.dart';

class BerichtPdfService {
  const BerichtPdfService({this.fotoDatei});

  /// Löst ein Berichtsfoto zu einer lokalen Datei auf (optional). Ohne Angabe
  /// wird der im Bericht gespeicherte Pfad verwendet.
  final Future<File?> Function(BerichtFoto foto, String komponenteId)?
  fotoDatei;

  Future<Uint8List> erstelle(Bericht bericht, {Uint8List? planBild}) async {
    final dokument = pw.Document();
    final fotoBytes = await _ladeFotoBytes(bericht);
    final logoBytes = await _ladeLogoBytes(bericht.firma?.logoPfad);
    final planBreite = PdfPageFormat.a4.width - 64;
    final planVerhaeltnis = bericht.planBreite <= 0
        ? 1.0
        : bericht.planHoehe / bericht.planBreite;

    dokument.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Seite ${context.pageNumber} von ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
        ),
        build: (context) => [
          _kopf(bericht, logoBytes),
          pw.SizedBox(height: 16),
          if (planBild != null) ...[
            _abschnitt('Anlagenplan'),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Image(
                pw.MemoryImage(planBild),
                width: planBreite,
                height: planBreite * planVerhaeltnis,
                fit: pw.BoxFit.fill,
              ),
            ),
            pw.SizedBox(height: 20),
          ],
          _abschnitt('Anlagen'),
          pw.SizedBox(height: 8),
          _anlagenTabelle(bericht),
          pw.SizedBox(height: 20),
          _abschnitt('Anlagen und Komponenten'),
          pw.SizedBox(height: 8),
          for (final anlage in bericht.anlagen) ...[
            _anlageDetails(anlage, fotoBytes),
            pw.SizedBox(height: 12),
          ],
        ],
      ),
    );

    return dokument.save();
  }

  pw.Widget _kopf(Bericht bericht, Uint8List? logoBytes) {
    final firma = bericht.firma;
    final hatFirma = firma != null && !firma.istLeer;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        if (hatFirma || logoBytes != null) ...[
          _firmaKopf(firma, logoBytes),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey400, height: 1),
          pw.SizedBox(height: 12),
        ],
        pw.Text(
          'Wartungsbericht - ${bericht.kundeName}',
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        if (bericht.kundeNummer.isNotEmpty)
          pw.Text(
            'Kundennummer: ${bericht.kundeNummer}',
            style: const pw.TextStyle(fontSize: 10),
          ),
        pw.Text(
          'Bereich: ${bericht.bereichName}',
          style: const pw.TextStyle(fontSize: 10),
        ),
        pw.Text(
          'Zeitraum: ${_zeitraum(bericht)}',
          style: const pw.TextStyle(fontSize: 10),
        ),
      ],
    );
  }

  pw.Widget _firmaKopf(Firmendaten? firma, Uint8List? logo) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 2,
          child: logo == null
              ? pw.SizedBox()
              : pw.Image(
                  pw.MemoryImage(logo),
                  height: 50,
                  fit: pw.BoxFit.contain,
                  alignment: pw.Alignment.centerLeft,
                ),
        ),
        pw.SizedBox(width: 40),
        pw.Expanded(
          flex: 1,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (firma != null && firma.name.isNotEmpty)
                pw.Text(
                  firma.name,
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              if (firma != null && firma.adresse.isNotEmpty)
                pw.Text(
                  firma.adresse,
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
              if (firma != null && firma.telefon.isNotEmpty)
                pw.Text(
                  'Tel.: ${firma.telefon}',
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
              if (firma != null && firma.email.isNotEmpty)
                pw.Text(
                  firma.email,
                  style: const pw.TextStyle(
                    fontSize: 9,
                    color: PdfColors.grey700,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _abschnitt(String titel) {
    return pw.Container(
      width: double.infinity,
      color: PdfColors.grey300,
      padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
      child: pw.Text(
        titel,
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _anlagenTabelle(Bericht bericht) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
      columnWidths: const {0: pw.FlexColumnWidth(3), 1: pw.FlexColumnWidth(2)},
      children: [
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            _tabellenZelle('Anlage', kopf: true),
            _tabellenZelle('Komponenten Status', kopf: true),
          ],
        ),
        for (final anlage in bericht.anlagen)
          pw.TableRow(
            children: [
              _tabellenZelle('${anlage.nummer} - ${anlage.name}'),
              _tabellenZelle(_zaehlerText(anlage)),
            ],
          ),
      ],
    );
  }

  pw.Widget _tabellenZelle(String text, {bool kopf = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 10,
          fontWeight: kopf ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  String _zaehlerText(BerichtAnlage anlage) {
    final teile = <String>[];

    if (anlage.anzahlInOrdnung > 0) {
      teile.add('${anlage.anzahlInOrdnung} OK');
    }
    if (anlage.anzahlInBeobachtung > 0) {
      teile.add('${anlage.anzahlInBeobachtung} Beobachtung');
    }
    if (anlage.anzahlNichtInOrdnung > 0) {
      teile.add('${anlage.anzahlNichtInOrdnung} Störung');
    }

    return teile.isEmpty ? 'Keine Komponenten' : teile.join(', ');
  }

  pw.Widget _anlageDetails(
    BerichtAnlage anlage,
    Map<String, Uint8List> fotoBytes,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          '${anlage.nummer} - ${anlage.name}',
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 4),
        if (anlage.komponenten.isEmpty)
          pw.Text(
            'Keine Komponenten vorhanden.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          )
        else
          for (final komponente in anlage.komponenten)
            _komponente(komponente, fotoBytes),
      ],
    );
  }

  pw.Widget _komponente(
    BerichtKomponente komponente,
    Map<String, Uint8List> fotoBytes,
  ) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 6),
      padding: const pw.EdgeInsets.all(6),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  '${komponente.nummer} - ${komponente.name} '
                  '(Stückzahl: ${komponente.stueckzahl})',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.normal,
                  ),
                ),
              ),
              pw.Text(
                komponentenStatusLabel(komponente.status),
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: _statusPdfFarbe(komponente.status),
                ),
              ),
            ],
          ),
          if (komponente.beschreibung.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                komponente.beschreibung,
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ),
          if (komponente.eigenschaften.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                komponente.eigenschaften.entries
                    .map((eintrag) => '${eintrag.key}: ${eintrag.value}')
                    .join(' · '),
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ),
          if (komponente.letzteBemerkung != null &&
              komponenteIstAuffaellig(komponente.status))
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 2),
              child: pw.Text(
                'Letzte Bemerkung: ${komponente.letzteBemerkung} '
                '(${formatiereZeitpunkt(komponente.letzteBemerkungAm)})',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                  fontStyle: pw.FontStyle.italic,
                ),
              ),
            ),
          if (komponente.fotos.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: pw.Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final foto in komponente.fotos) _foto(foto, fotoBytes),
                ],
              ),
            ),
        ],
      ),
    );
  }

  pw.Widget _foto(BerichtFoto foto, Map<String, Uint8List> fotoBytes) {
    final bytes = fotoBytes[foto.pfad];

    return pw.Container(
      padding: const pw.EdgeInsets.all(3),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (bytes != null)
            pw.Image(
              pw.MemoryImage(bytes),
              width: 48,
              height: 48,
              fit: pw.BoxFit.cover,
            )
          else
            pw.SizedBox(
              width: 48,
              height: 48,
              child: pw.Center(
                child: pw.Text(
                  'Bild n/v',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            ),
          pw.SizedBox(width: 6),
          pw.SizedBox(
            width: 90,
            child: pw.Text(
              foto.beschreibung.isEmpty ? 'Foto' : foto.beschreibung,
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
    );
  }

  Future<Map<String, Uint8List>> _ladeFotoBytes(Bericht bericht) async {
    final ergebnis = <String, Uint8List>{};

    for (final anlage in bericht.anlagen) {
      for (final komponente in anlage.komponenten) {
        for (final foto in komponente.fotos) {
          if (ergebnis.containsKey(foto.pfad)) continue;

          try {
            final datei = fotoDatei == null
                ? File(foto.pfad)
                : await fotoDatei!(foto, komponente.id);
            if (datei != null && await datei.exists()) {
              ergebnis[foto.pfad] = await datei.readAsBytes();
            }
          } catch (_) {
            // Fehlende Bilder werden im PDF übersprungen.
          }
        }
      }
    }

    return ergebnis;
  }

  Future<Uint8List?> _ladeLogoBytes(String? pfad) async {
    if (pfad == null || pfad.isEmpty) return null;

    try {
      final datei = File(pfad);
      if (!await datei.exists()) return null;

      final bytes = await datei.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } catch (_) {
      return null;
    }
  }

  String _zeitraum(Bericht bericht) {
    final von = bericht.zeitraumVon;
    final bis = bericht.zeitraumBis;

    if (von == null && bis == null) return 'Gesamter Zeitraum';
    if (von != null && bis != null) {
      return 'von ${formatiereDatum(von)} bis ${formatiereDatum(bis)}';
    }
    if (von != null) return 'ab ${formatiereDatum(von)}';

    return 'bis ${formatiereDatum(bis)}';
  }

  PdfColor _statusPdfFarbe(String status) {
    return switch (status) {
      'inOrdnung' => PdfColors.green700,
      'inBeobachtung' => PdfColors.orange700,
      'nichtInOrdnung' => PdfColors.red700,
      _ => PdfColors.grey600,
    };
  }
}
