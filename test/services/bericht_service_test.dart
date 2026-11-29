import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/anlage.dart';
import 'package:wartungs_app/models/anlagen_komponente.dart';
import 'package:wartungs_app/models/anlagenplan.dart';
import 'package:wartungs_app/models/bereich.dart';
import 'package:wartungs_app/models/bericht.dart';
import 'package:wartungs_app/models/komponenten_foto.dart';
import 'package:wartungs_app/models/komponenten_status.dart';
import 'package:wartungs_app/models/kunde.dart';
import 'package:wartungs_app/models/plan_element.dart';
import 'package:wartungs_app/models/wartungs_historie_eintrag.dart';
import 'package:wartungs_app/services/bericht_service.dart';

void main() {
  final kunde = Kunde(
    id: 'kunde-1',
    name: 'Muster GmbH',
    nummer: 'K-1',
    adresse: '',
    ansprechpartner: '',
    telefon: '',
    email: '',
    bereiche: [
      Bereich(
        id: 'bereich-1',
        kundenId: 'kunde-1',
        name: 'Produktion',
        beschreibung: '',
        anlagen: [
          Anlage(
            id: 'anlage-1',
            bereicheId: 'bereich-1',
            name: 'Presse',
            nummer: 'A-1',
            typ: 'Presse',
            beschreibung: '',
            komponenten: [
              const AnlagenKomponente(
                id: 'k-1',
                anlagenId: 'anlage-1',
                name: 'Pumpe',
                nummer: 'K-01',
                beschreibung: '',
                fotos: [
                  KomponentenFoto(
                    id: 1,
                    komponenteId: 'k-1',
                    pfad: '/tmp/defekt.jpg',
                    beschreibung: 'Defekt Antrieb',
                    mimeTyp: 'image/jpeg',
                  ),
                ],
              ),
              const AnlagenKomponente(
                id: 'k-2',
                anlagenId: 'anlage-1',
                name: 'Sensor',
                nummer: 'K-02',
                beschreibung: '',
                status: KomponentenStatus.inBeobachtung,
              ),
            ],
          ),
        ],
      ),
    ],
  );

  final bereich = kunde.bereiche.single;

  const plan = Anlagenplan(
    id: 'plan-1',
    bereichId: 'bereich-1',
    name: 'Plan',
    breite: 420,
    hoehe: 297,
  );

  WartungsHistorieEintrag historie({
    required String id,
    required String komponenteId,
    required String bemerkung,
    required DateTime ereignetAm,
  }) {
    return WartungsHistorieEintrag(
      id: id,
      kundenId: 'kunde-1',
      bereichId: 'bereich-1',
      anlageId: 'anlage-1',
      komponenteId: komponenteId,
      alterStatus: 'inOrdnung',
      neuerStatus: 'inBeobachtung',
      bemerkung: bemerkung,
      ereignetAm: ereignetAm,
      kundeName: 'Muster GmbH',
      bereichName: 'Produktion',
      anlageName: 'Presse',
      elementBezeichnung: '',
      komponenteName: 'Pumpe',
      komponenteNummer: 'K-01',
    );
  }

  test('erstellt Bericht mit letztem Eintrag im Zeitraum', () {
    final bericht = const BerichtService().erstelle(
      kunde: kunde,
      bereich: bereich,
      plan: plan,
      planElemente: const [
        PlanElement(
          lokalId: 'e1',
          planId: 'plan-1',
          anlagenId: 'anlage-1',
          x: 10,
          y: 10,
          breite: 40,
          hoehe: 20,
        ),
        PlanElement(lokalId: 'e2', planId: 'plan-1', x: 50, y: 50),
      ],
      historie: [
        historie(
          id: 'h2',
          komponenteId: 'k-1',
          bemerkung: 'Neuer Eintrag',
          ereignetAm: DateTime(2026, 2, 1),
        ),
        historie(
          id: 'h1',
          komponenteId: 'k-1',
          bemerkung: 'Alter Eintrag',
          ereignetAm: DateTime(2026, 1, 1),
        ),
        historie(
          id: 'h3',
          komponenteId: 'k-2',
          bemerkung: 'Außerhalb',
          ereignetAm: DateTime(2025, 1, 1),
        ),
      ],
      zeitraumVon: DateTime(2026, 1, 1),
      zeitraumBis: DateTime(2026, 12, 31),
    );

    expect(bericht.kundeName, 'Muster GmbH');
    expect(bericht.bereichName, 'Produktion');
    expect(bericht.planElemente, hasLength(1));
    expect(bericht.planElemente.single.anlagenNummer, 'A-1');

    final ankle = bericht.anlagen.single;
    expect(ankle.nummer, 'A-1');
    expect(ankle.status, 'inBeobachtung');
    expect(ankle.komponenten, hasLength(2));
    expect(ankle.anzahlInOrdnung, 1);
    expect(ankle.anzahlInBeobachtung, 1);
    expect(ankle.anzahlNichtInOrdnung, 0);

    final pumpe = ankle.komponenten.first;
    expect(pumpe.letzteBemerkung, 'Neuer Eintrag');
    expect(pumpe.letzteBemerkungAm, DateTime(2026, 2, 1));
    expect(pumpe.fotos, hasLength(1));
    expect(pumpe.fotos.single.beschreibung, 'Defekt Antrieb');

    final sensor = ankle.komponenten.last;
    expect(sensor.letzteBemerkung, isNull);

    final wieder = Bericht.ausJson(
      kundeName: bericht.kundeName,
      bereichName: bericht.bereichName,
      erstelltAm: bericht.erstelltAm,
      daten: bericht.toJson(),
    );

    expect(
      wieder.anlagen.single.komponenten.first.fotos.single.beschreibung,
      'Defekt Antrieb',
    );
  });

  test('übernimmt Komponentenanhänge nur bei Bedarf', () {
    final bericht = const BerichtService().erstelle(
      kunde: kunde,
      bereich: bereich,
      plan: plan,
      planElemente: const [],
      historie: const [],
      komponentenAnhaenge: false,
    );

    expect(bericht.anlagen.single.komponenten.first.fotos, isEmpty);
  });

  test('übernimmt Komponenteneigenschaften nur bei Bedarf', () {
    final kundeMitEigenschaften = Kunde(
      id: 'kunde-1',
      name: 'Muster GmbH',
      nummer: 'K-1',
      adresse: '',
      ansprechpartner: '',
      telefon: '',
      email: '',
      bereiche: [
        Bereich(
          id: 'bereich-1',
          kundenId: 'kunde-1',
          name: 'Produktion',
          beschreibung: '',
          anlagen: [
            Anlage(
              id: 'anlage-1',
              bereicheId: 'bereich-1',
              name: 'Presse',
              nummer: 'A-1',
              typ: 'Presse',
              beschreibung: '',
              komponenten: const [
                AnlagenKomponente(
                  id: 'k-1',
                  anlagenId: 'anlage-1',
                  name: 'Welle',
                  nummer: 'K-01',
                  beschreibung: '',
                  eigenschaften: {'Länge': '500', 'Durchmesser': '40'},
                ),
              ],
            ),
          ],
        ),
      ],
    );

    final mit = const BerichtService().erstelle(
      kunde: kundeMitEigenschaften,
      bereich: kundeMitEigenschaften.bereiche.single,
      plan: plan,
      planElemente: const [],
      historie: const [],
    );

    expect(mit.anlagen.single.komponenten.single.eigenschaften, {
      'Länge': '500',
      'Durchmesser': '40',
    });

    final wieder = Bericht.ausJson(
      kundeName: mit.kundeName,
      bereichName: mit.bereichName,
      erstelltAm: mit.erstelltAm,
      daten: mit.toJson(),
    );

    expect(wieder.anlagen.single.komponenten.single.eigenschaften, {
      'Länge': '500',
      'Durchmesser': '40',
    });

    final ohne = const BerichtService().erstelle(
      kunde: kundeMitEigenschaften,
      bereich: kundeMitEigenschaften.bereiche.single,
      plan: plan,
      planElemente: const [],
      historie: const [],
      komponentenEigenschaften: false,
    );

    expect(ohne.anlagen.single.komponenten.single.eigenschaften, isEmpty);
  });
}
