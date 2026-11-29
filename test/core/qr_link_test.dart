import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/qr/qr_link.dart';

void main() {
  const id = '1ccda9d0-9c80-4ab9-9fa0-a744554e99ae';

  test('baut einen Anlagen-Link und normalisiert Schrägstriche', () {
    expect(
      anlagenQrLink(basisUrl: 'https://wartung.example.com/', anlagenId: id),
      'https://wartung.example.com/anlage/$id',
    );
    expect(
      anlagenQrLink(basisUrl: 'https://wartung.example.com', anlagenId: id),
      'https://wartung.example.com/anlage/$id',
    );
  });

  test('liest die Anlagen-ID aus HTTPS-URL, Query, Pfad und reiner UUID', () {
    expect(anlagenIdAusQr('https://wartung.example.com/anlage/$id'), id);
    expect(anlagenIdAusQr('https://wartung.example.com/x?foo=bar&id=$id'), id);
    expect(anlagenIdAusQr('wartungsapp://anlage/$id'), id);
    expect(anlagenIdAusQr('/anlage/$id'), id);
    expect(anlagenIdAusQr(id), id);
  });

  test('gibt null bei ungültigem Inhalt zurück', () {
    expect(anlagenIdAusQr(''), isNull);
    expect(anlagenIdAusQr('https://wartung.example.com/'), isNull);
    expect(anlagenIdAusQr('irgendwas'), isNull);
  });
}
