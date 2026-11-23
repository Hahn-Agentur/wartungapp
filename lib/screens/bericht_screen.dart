import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../models/bericht.dart';
import '../models/komponenten_foto.dart';
import '../widgets/bericht_foto_kachel.dart';
import '../widgets/bericht_plan.dart';
import '../widgets/foto_vorschau_dialog.dart';
import '../widgets/status_anzeige.dart';
import '../widgets/status_zaehler.dart';

class BerichtScreen extends StatelessWidget {
  const BerichtScreen({super.key, required this.bericht});

  final Bericht bericht;

  String get _zeitraum {
    final von = bericht.zeitraumVon;
    final bis = bericht.zeitraumBis;

    if (von == null && bis == null) return 'Gesamter Zeitraum';
    if (von != null && bis != null) {
      return '${formatiereZeitpunkt(von)} – ${formatiereZeitpunkt(bis)}';
    }
    if (von != null) return 'ab ${formatiereZeitpunkt(von)}';

    return 'bis ${formatiereZeitpunkt(bis)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wartungsbericht')),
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
                  Text(
                    'Wartungsbericht',
                    style: TextStyle(
                      fontSize: 14,
                      letterSpacing: 1.5,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bericht.kundeName,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bereich: ${bericht.bereichName}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  Text('Zeitraum: $_zeitraum'),
                  Text(
                    'Erstellt am: ${formatiereZeitpunkt(bericht.erstelltAm)}',
                  ),
                  const SizedBox(height: 24),
                  const _Abschnitt(titel: 'Anlagenplan'),
                  const SizedBox(height: 8),
                  if (bericht.planElemente.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('Kein Anlagenplan vorhanden.'),
                    )
                  else
                    BerichtPlan(
                      breite: bericht.planBreite,
                      hoehe: bericht.planHoehe,
                      elemente: bericht.planElemente,
                    ),
                  const SizedBox(height: 28),
                  const _Abschnitt(titel: 'Anlagen'),
                  const SizedBox(height: 8),
                  _AnlagenListe(anlagen: bericht.anlagen),
                  const SizedBox(height: 28),
                  const _Abschnitt(titel: 'Anlagen und Komponenten'),
                  const SizedBox(height: 8),
                  for (final anlage in bericht.anlagen)
                    _AnlageDetails(anlage: anlage),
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
                    '${anlage.nummer} – ${anlage.name}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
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
            '${anlage.nummer} – ${anlage.name}',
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

class _KomponenteZeile extends StatelessWidget {
  const _KomponenteZeile({required this.komponente});

  final BerichtKomponente komponente;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${komponente.nummer} – ${komponente.name} '
                  '(Stückzahl: ${komponente.stueckzahl})',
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
          if (komponente.letzteBemerkung != null)
            Text(
              'Letzte Bemerkung: ${komponente.letzteBemerkung} '
              '(${formatiereZeitpunkt(komponente.letzteBemerkungAm)})',
              style: TextStyle(color: Colors.grey[700], fontSize: 13),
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
                      onOeffnen: () => _zeigeFoto(context, foto),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

Future<void> _zeigeFoto(BuildContext context, BerichtFoto foto) async {
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => FotoVorschauDialog(
      foto: KomponentenFoto(
        komponenteId: '',
        pfad: foto.pfad,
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
