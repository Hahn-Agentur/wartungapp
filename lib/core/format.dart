import '../models/komponenten_status.dart';

String formatiereZeitpunkt(DateTime? zeitpunkt) {
  if (zeitpunkt == null) return '';

  final lokal = zeitpunkt.toLocal();

  String zwei(int wert) => wert.toString().padLeft(2, '0');

  return '${zwei(lokal.day)}.${zwei(lokal.month)}.${lokal.year} '
      '${zwei(lokal.hour)}:${zwei(lokal.minute)}';
}

String formatiereDatum(DateTime? datum) {
  if (datum == null) return '';

  final lokal = datum.toLocal();

  String zwei(int wert) => wert.toString().padLeft(2, '0');

  return '${zwei(lokal.day)}.${zwei(lokal.month)}.${lokal.year}';
}

String komponentenStatusLabel(String apiWert) {
  return switch (apiWert) {
    'inOrdnung' => KomponentenStatus.inOrdnung.label,
    'inBeobachtung' => KomponentenStatus.inBeobachtung.label,
    'nichtInOrdnung' => KomponentenStatus.nichtInOrdnung.label,
    _ => apiWert,
  };
}

KomponentenStatus? komponentenStatusAusApi(String? apiWert) {
  return switch (apiWert) {
    'inOrdnung' => KomponentenStatus.inOrdnung,
    'inBeobachtung' => KomponentenStatus.inBeobachtung,
    'nichtInOrdnung' => KomponentenStatus.nichtInOrdnung,
    _ => null,
  };
}

/// Ob eine Komponente einen problematischen Status hat
/// (in Beobachtung oder nicht in Ordnung).
bool komponenteIstAuffaellig(String status) =>
    status == 'inBeobachtung' || status == 'nichtInOrdnung';
