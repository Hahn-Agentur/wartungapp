import 'package:material_ui/material_ui.dart';

import '../models/komponenten_status.dart';

/// Semantische Statusfarben (unabhängig vom Theme).
///
/// Diese Farben tragen Bedeutung (grün = in Ordnung, rot = Störung) und
/// werden bewusst nicht aus dem ColorScheme abgeleitet.
Color statusFarbe(KomponentenStatus status) {
  return switch (status) {
    KomponentenStatus.inOrdnung => const Color(0xFF16A34A),
    KomponentenStatus.inBeobachtung => const Color(0xFFF59E0B),
    KomponentenStatus.nichtInOrdnung => const Color(0xFFDC2626),
  };
}
