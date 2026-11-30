import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/models/anlagen_komponente.dart';
import 'package:wartungs_app/models/komponenten_status.dart';
import 'package:wartungs_app/services/master_data_mapper.dart';

void main() {
  test('Komponenten-Patch enthält den Status nicht', () {
    final json = komponentePatchZuApi(
      const AnlagenKomponente(
        name: 'Motor',
        nummer: 'M-1',
        beschreibung: '',
        status: KomponentenStatus.nichtInOrdnung,
        revision: 3,
      ),
    );

    expect(json.containsKey('status'), isFalse);
    expect(json['baseRevision'], 3);
  });

  test('Statuswechsel-Mapper liefert neuerStatus und Bemerkung', () {
    final json = statusWechselZuApi(KomponentenStatus.inBeobachtung, 'Prüfen');

    expect(json, {'neuerStatus': 'inBeobachtung', 'bemerkung': 'Prüfen'});
  });

  test('Anlage liest das Server-Foto als serverFotoPfad', () {
    final anlage = anlageAusApi(const {
      'id': 'a-1',
      'bereicheId': 'b-1',
      'name': 'Presse',
      'nummer': 'A-1',
      'typ': 'Presse',
      'beschreibung': '',
      'revision': 2,
      'fotoPfad': 'fotos/abc.png',
    });

    expect(anlage.serverFotoPfad, 'fotos/abc.png');
    expect(anlage.fotoPfad, isNull);
  });
}
