import 'package:material_ui/material_ui.dart';

import '../models/komponenten_status.dart';
import '../models/wartung.dart';

/// Semantische Farben (unabhängig vom Theme, da sie Bedeutung tragen).
const farbeErfolg = Color(0xFF16A34A);
const farbeWarnung = Color(0xFFF59E0B);
const farbeGefahr = Color(0xFFDC2626);
const farbeNeutral = Color(0xFF64748B);

/// Farbe des Komponenten-Status (grün = in Ordnung, rot = Störung).
Color statusFarbe(KomponentenStatus status) {
  return switch (status) {
    KomponentenStatus.inOrdnung => farbeErfolg,
    KomponentenStatus.inBeobachtung => farbeWarnung,
    KomponentenStatus.nichtInOrdnung => farbeGefahr,
  };
}

/// Farbe des Wartungsstatus (geplant/in Arbeit/abgeschlossen).
Color wartungStatusFarbe(WartungStatus status) {
  return switch (status) {
    WartungStatus.geplant => farbeNeutral,
    WartungStatus.inArbeit => farbeWarnung,
    WartungStatus.abgeschlossen => farbeErfolg,
  };
}
