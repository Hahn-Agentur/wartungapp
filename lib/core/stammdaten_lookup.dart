import '../models/anlage.dart';
import '../models/bereich.dart';
import '../models/kunde.dart';

/// Sucht einen Kunden anhand seiner Server-ID.
Kunde? findeKunde(List<Kunde> kunden, String id) {
  for (final kunde in kunden) {
    if (kunde.id == id) return kunde;
  }

  return null;
}

/// Sucht einen Bereich samt zugehörigem Kunden anhand der Bereichs-ID.
({Kunde kunde, Bereich bereich})? findeBereich(List<Kunde> kunden, String id) {
  for (final kunde in kunden) {
    for (final bereich in kunde.bereiche) {
      if (bereich.id == id) {
        return (kunde: kunde, bereich: bereich);
      }
    }
  }

  return null;
}

/// Sucht eine Anlage samt Kunde und Bereich anhand der Anlagen-ID.
({Kunde kunde, Bereich bereich, Anlage anlage})? findeAnlage(
  List<Kunde> kunden,
  String id,
) {
  for (final kunde in kunden) {
    for (final bereich in kunde.bereiche) {
      for (final anlage in bereich.anlagen) {
        if (anlage.id == id) {
          return (kunde: kunde, bereich: bereich, anlage: anlage);
        }
      }
    }
  }

  return null;
}
