import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/anlagenplan.dart';
import '../models/bereich.dart';
import '../models/bericht.dart';
import '../models/firmendaten.dart';
import '../models/kunde.dart';
import '../models/plan_element.dart';
import '../models/wartungs_historie_eintrag.dart';
import 'master_data_mapper.dart';

class BerichtService {
  const BerichtService();

  Bericht erstelle({
    required Kunde kunde,
    required Bereich bereich,
    required Anlagenplan? plan,
    required List<PlanElement> planElemente,
    required List<WartungsHistorieEintrag> historie,
    DateTime? zeitraumVon,
    DateTime? zeitraumBis,
    bool komponentenAnhaenge = true,
    bool komponentenEigenschaften = true,
    Firmendaten? firma,
  }) {
    final anlagen = [
      for (final anlage in bereich.anlagen)
        _berichtAnlage(
          anlage,
          historie,
          zeitraumVon,
          zeitraumBis,
          komponentenAnhaenge,
          komponentenEigenschaften,
        ),
    ];

    final anlagenProId = {for (final anlage in anlagen) anlage.id: anlage};

    final planSnapshot = [
      for (final element in planElemente)
        if (element.istPfeil || element.anlagenId != null)
          BerichtPlanElement(
            anlagenId: element.anlagenId,
            anlagenNummer: anlagenProId[element.anlagenId]?.nummer ?? '',
            anlagenStatus: anlagenProId[element.anlagenId]?.status ?? '',
            bezeichnung: element.bezeichnung,
            istPfeil: element.istPfeil,
            umgekehrt: element.istUmgekehrt,
            geometrie: element.geometrie,
            x: element.x,
            y: element.y,
            breite: element.breite,
            hoehe: element.hoehe,
            rotation: element.rotation,
            zIndex: element.zIndex,
          ),
    ]..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    return Bericht(
      kundeId: kunde.id,
      kundeName: kunde.name,
      bereichName: bereich.name,
      kundeNummer: kunde.nummer,
      zeitraumVon: zeitraumVon,
      zeitraumBis: zeitraumBis,
      erstelltAm: DateTime.now(),
      firma: firma,
      planBreite: plan?.breite ?? 420,
      planHoehe: plan?.hoehe ?? 297,
      planElemente: planSnapshot,
      anlagen: anlagen,
    );
  }

  BerichtAnlage _berichtAnlage(
    Anlage anlage,
    List<WartungsHistorieEintrag> historie,
    DateTime? von,
    DateTime? bis,
    bool komponentenAnhaenge,
    bool komponentenEigenschaften,
  ) {
    final status = anlage.gesamtStatusOderNull;

    return BerichtAnlage(
      id: anlage.id ?? '',
      name: anlage.name,
      nummer: anlage.nummer,
      typ: anlage.typ,
      status: status == null ? '' : statusZuApi(status),
      komponenten: [
        for (final komponente in anlage.komponenten)
          _berichtKomponente(
            komponente,
            historie,
            von,
            bis,
            komponentenAnhaenge,
            komponentenEigenschaften,
          ),
      ],
    );
  }

  BerichtKomponente _berichtKomponente(
    AnlagenKomponente komponente,
    List<WartungsHistorieEintrag> historie,
    DateTime? von,
    DateTime? bis,
    bool komponentenAnhaenge,
    bool komponentenEigenschaften,
  ) {
    WartungsHistorieEintrag? letzte;

    for (final eintrag in historie) {
      if (eintrag.komponenteId != komponente.id) continue;

      final zeitpunkt = eintrag.ereignetAm;
      if (zeitpunkt == null) continue;
      if (von != null && zeitpunkt.isBefore(von)) continue;
      if (bis != null && zeitpunkt.isAfter(bis)) continue;

      if (letzte == null ||
          (letzte.ereignetAm != null &&
              zeitpunkt.isAfter(letzte.ereignetAm!))) {
        letzte = eintrag;
      }
    }

    final bemerkung = letzte?.bemerkung.trim();

    return BerichtKomponente(
      id: komponente.id ?? '',
      name: komponente.name,
      nummer: komponente.nummer,
      stueckzahl: komponente.stueckzahl,
      beschreibung: komponente.beschreibung,
      status: statusZuApi(komponente.status),
      letzteBemerkung: bemerkung == null || bemerkung.isEmpty
          ? null
          : bemerkung,
      letzteBemerkungAm: letzte?.ereignetAm,
      fotos: komponentenAnhaenge
          ? [
              for (final foto in komponente.fotos)
                BerichtFoto(
                  beschreibung: foto.beschreibung,
                  pfad: foto.pfad,
                  mimeTyp: foto.mimeTyp,
                  serverFotoId: foto.serverFotoId,
                  clientFotoId: foto.clientFotoId,
                  aufgenommenAm: foto.aufgenommenAm,
                ),
            ]
          : const [],
      eigenschaften: komponentenEigenschaften
          ? komponente.eigenschaften
          : const {},
    );
  }
}
