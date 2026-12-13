import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_saver/file_saver.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../core/status_farben.dart';
import '../core/format.dart';
import '../models/bericht.dart';
import '../models/firmendaten.dart';
import '../models/komponenten_foto.dart';
import '../providers/bericht_provider.dart';
import '../services/bericht_pdf_service.dart';
import '../widgets/bericht_foto_kachel.dart';
import '../widgets/bericht_plan.dart';
import '../widgets/foto_vorschau_dialog.dart';
import '../widgets/status_anzeige.dart';
import '../widgets/status_zaehler.dart';

class BerichtScreen extends ConsumerStatefulWidget {
  const BerichtScreen({super.key, required this.bericht});

  final Bericht bericht;

  @override
  ConsumerState<BerichtScreen> createState() => _BerichtScreenState();
}

class _BerichtScreenState extends ConsumerState<BerichtScreen> {
  final _planKey = GlobalKey();
  bool _arbeitet = false;

  Bericht get bericht => widget.bericht;

  String get _zeitraum {
    final von = bericht.zeitraumVon;
    final bis = bericht.zeitraumBis;

    if (von == null && bis == null) return 'Gesamter Zeitraum';
    if (von != null && bis != null) {
      return '${formatiereDatum(von)} – ${formatiereDatum(bis)}';
    }
    if (von != null) return 'ab ${formatiereDatum(von)}';

    return 'bis ${formatiereDatum(bis)}';
  }

  Future<Uint8List?> _planBild() async {
    final objekt = _planKey.currentContext?.findRenderObject();

    if (objekt is! RenderRepaintBoundary) return null;

    final bild = await objekt.toImage(pixelRatio: 4);
    final bytes = await bild.toByteData(format: ui.ImageByteFormat.png);

    return bytes?.buffer.asUint8List();
  }

  Future<Uint8List> _pdfBytes() async {
    final planBild = await _planBild();
    final resolver = ref.read(berichtFotoResolverProvider);

    return BerichtPdfService(
      fotoDatei: (foto, komponenteId) =>
          resolver.loese(foto, komponenteId: komponenteId),
    ).erstelle(bericht, planBild: planBild);
  }

  void _fehlerZeigen(Object fehler) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('PDF konnte nicht erstellt werden: $fehler'),
        backgroundColor: farbeGefahr,
      ),
    );
  }

  Future<void> _pdfTeilen() async {
    if (_arbeitet) return;

    setState(() => _arbeitet = true);

    try {
      final bytes = await _pdfBytes();

      if (!mounted) return;

      await Printing.sharePdf(bytes: bytes, filename: 'wartungsbericht.pdf');
    } catch (fehler) {
      if (!mounted) return;
      _fehlerZeigen(fehler);
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  Future<void> _pdfSpeichern() async {
    if (_arbeitet) return;

    setState(() => _arbeitet = true);

    try {
      final bytes = await _pdfBytes();
      final pfad = await FileSaver.instance.saveAs(
        name: 'wartungsbericht',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
        dialogTitle: 'PDF speichern',
        initialDirectory: '/storage/emulated/0/Download',
      );

      if (!mounted || pfad == null) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF gespeichert: $pfad'),
          backgroundColor: farbeErfolg,
        ),
      );
    } catch (fehler) {
      if (!mounted) return;
      _fehlerZeigen(fehler);
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wartungsbericht'),
        actions: [
          if (_arbeitet)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            IconButton(
              tooltip: 'PDF speichern',
              onPressed: _pdfSpeichern,
              icon: const Icon(Icons.save_alt),
            ),
            IconButton(
              tooltip: 'Als PDF teilen',
              onPressed: _pdfTeilen,
              icon: const Icon(Icons.picture_as_pdf),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 794),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bericht.firma != null && !bericht.firma!.istLeer) ...[
                    _FirmenKopf(firma: bericht.firma!),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                  ],
                  Text(
                    'Wartungsbericht - ${bericht.kundeName}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Kundennummer: ${bericht.kundeNummer}'),
                  Text('Bereich: ${bericht.bereichName}'),
                  Text('Zeitraum: $_zeitraum'),
                  const SizedBox(height: 24),
                  const _Abschnitt(titel: 'Anlagenplan'),
                  const SizedBox(height: 8),
                  if (bericht.planElemente.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('Kein Anlagenplan vorhanden.'),
                    )
                  else
                    RepaintBoundary(
                      key: _planKey,
                      child: BerichtPlan(
                        breite: bericht.planBreite,
                        hoehe: bericht.planHoehe,
                        elemente: bericht.planElemente,
                      ),
                    ),
                  const SizedBox(height: 28),
                  const _Abschnitt(titel: 'Anlagen'),
                  const SizedBox(height: 8),
                  _AnlagenListe(anlagen: bericht.anlagen),
                  const SizedBox(height: 28),
                  const _Abschnitt(titel: 'Anlagen und Komponenten'),
                  const SizedBox(height: 8),
                  for (var i = 0; i < bericht.anlagen.length; i++) ...[
                    if (i > 0)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Divider(height: 1, thickness: 1),
                      ),
                    _AnlageDetails(anlage: bericht.anlagen[i]),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Abschnitt extends StatelessWidget {
  const _Abschnitt({required this.titel});

  final String titel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      color: Colors.blueGrey.withValues(alpha: 0.1),
      child: Text(
        titel,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _AnlagenListe extends StatelessWidget {
  const _AnlagenListe({required this.anlagen});

  final List<BerichtAnlage> anlagen;

  @override
  Widget build(BuildContext context) {
    if (anlagen.isEmpty) {
      return const Text('Keine Anlagen vorhanden.');
    }

    return Column(
      children: [
        for (final anlage in anlagen)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${anlage.nummer} - ${anlage.name}',
                    style: const TextStyle(fontWeight: FontWeight.w400),
                  ),
                ),
                StatusZaehler(
                  inOrdnung: anlage.anzahlInOrdnung,
                  inBeobachtung: anlage.anzahlInBeobachtung,
                  nichtInOrdnung: anlage.anzahlNichtInOrdnung,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AnlageDetails extends StatelessWidget {
  const _AnlageDetails({required this.anlage});

  final BerichtAnlage anlage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${anlage.nummer} - ${anlage.name}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          if (anlage.komponenten.isEmpty)
            const Text('Keine Komponenten vorhanden.')
          else
            for (final komponente in anlage.komponenten)
              _KomponenteZeile(komponente: komponente),
        ],
      ),
    );
  }
}

class _KomponenteZeile extends ConsumerWidget {
  const _KomponenteZeile({required this.komponente});

  final BerichtKomponente komponente;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${komponente.nummer} - ${komponente.name} '
                  '(Stückzahl: ${komponente.stueckzahl})',
                  style: const TextStyle(fontWeight: FontWeight.w400),
                ),
              ),
              _StatusChip(status: komponente.status),
            ],
          ),
          if (komponente.beschreibung.isNotEmpty)
            Text(
              komponente.beschreibung,
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          if (komponente.eigenschaften.isNotEmpty)
            Text(
              komponente.eigenschaften.entries
                  .map((eintrag) => '${eintrag.key}: ${eintrag.value}')
                  .join(' · '),
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
            ),
          if (komponente.letzteBemerkung != null &&
              komponenteIstAuffaellig(komponente.status))
            Text(
              'Letzte Bemerkung: ${komponente.letzteBemerkung} '
              '(${formatiereZeitpunkt(komponente.letzteBemerkungAm)})',
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          if (komponente.fotos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final foto in komponente.fotos)
                    BerichtFotoKachel(
                      foto: foto,
                      komponenteId: komponente.id,
                      onOeffnen: () =>
                          _zeigeFoto(context, ref, foto, komponente.id),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _zeigeFoto(
  BuildContext context,
  WidgetRef ref,
  BerichtFoto foto,
  String komponenteId,
) async {
  final datei = await ref
      .read(berichtFotoResolverProvider)
      .loese(foto, komponenteId: komponenteId);

  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => FotoVorschauDialog(
      foto: KomponentenFoto(
        komponenteId: komponenteId,
        pfad: datei?.path ?? '',
        beschreibung: foto.beschreibung,
        mimeTyp: foto.mimeTyp,
        aufgenommenAm: foto.aufgenommenAm,
      ),
      onBeschreibungAendern: (beschreibung) async => null,
      onLoeschen: () async => null,
      bearbeitbar: false,
    ),
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final komponentenStatus = komponentenStatusAusApi(status);

    if (komponentenStatus == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.grey.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'Keine Komponenten',
          style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
        ),
      );
    }

    return StatusAnzeige(status: komponentenStatus);
  }
}

class _FirmenKopf extends StatelessWidget {
  const _FirmenKopf({required this.firma});

  final Firmendaten firma;

  @override
  Widget build(BuildContext context) {
    final logo = firma.logoPfad;
    final kontakt = <String>[
      if (firma.adresse.isNotEmpty) firma.adresse,
      if (firma.telefon.isNotEmpty) 'Tel.: ${firma.telefon}',
      if (firma.email.isNotEmpty) firma.email,
    ];

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 2,
            child: logo == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: Alignment.topLeft,
                    child: Image.file(
                      File(logo),
                      height: 80,
                      fit: BoxFit.contain,
                      alignment: Alignment.topLeft,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (firma.name.isNotEmpty)
                  Text(
                    firma.name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                for (final zeile in kontakt)
                  Text(
                    zeile,
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
