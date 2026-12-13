import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/format.dart';

String _zwei(int wert) => wert.toString().padLeft(2, '0');

void main() {
  test('formatiereDatum gibt für null einen leeren String', () {
    expect(formatiereDatum(null), '');
  });

  test('formatiereDatum zeigt bei UTC-Zeit den lokalen Kalendertag', () {
    // 05.12.2026 23:00 UTC ist z. B. in Mitteleuropa bereits der 06.12.2026.
    final utc = DateTime.utc(2026, 12, 5, 23);
    final lokal = utc.toLocal();

    expect(
      formatiereDatum(utc),
      '${_zwei(lokal.day)}.${_zwei(lokal.month)}.${lokal.year}',
    );
  });
}
