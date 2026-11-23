import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/services/historie_mapper.dart';

void main() {
  test('wandelt einen Historieneintrag um', () {
    final eintrag = historieAusApi({
      'id': 'historie-1',
      'kundenId': 'kunde-1',
      'bereichId': 'bereich-1',
      'anlageId': 'anlage-1',
      'komponenteId': 'komponente-1',
      'alterStatus': 'inOrdnung',
      'neuerStatus': 'nichtInOrdnung',
      'technikerId': 'benutzer-1',
      'technikerName': 'Test Admin',
      'bemerkung': 'Leckage',
      'ereignetAm': '2026-11-23T10:00:00.000Z',
      'erstelltAm': '2026-11-23T10:00:00.000Z',
      'kundeName': 'Muster GmbH',
      'bereichName': 'Produktion',
      'anlageName': 'Presse',
      'elementBezeichnung': '',
      'komponenteName': 'Pumpe',
      'komponenteNummer': 'K-01',
    });

    expect(eintrag.id, 'historie-1');
    expect(eintrag.alterStatus, 'inOrdnung');
    expect(eintrag.neuerStatus, 'nichtInOrdnung');
    expect(eintrag.technikerName, 'Test Admin');
    expect(eintrag.bemerkung, 'Leckage');
    expect(eintrag.ereignetAm, isNotNull);
    expect(eintrag.komponenteName, 'Pumpe');
  });
}
