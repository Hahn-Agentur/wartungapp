import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stabile Kennung der Haupt-Tabs (unabhängig von der Sichtbarkeit je Rolle).
enum HauptTab {
  dashboard,
  kunden,
  anlagen,
  wartungen,
  berichte,
  vorlagen,
  benutzer,
  einstellungen,
}

final hauptTabProvider = NotifierProvider<HauptTabNotifier, HauptTab>(
  HauptTabNotifier.new,
);

/// Aktuell ausgewählter Haupt-Tab. Wird von `Hauptseite` und dem Dashboard
/// gemeinsam genutzt, damit Kacheln auf andere Seiten wechseln können.
class HauptTabNotifier extends Notifier<HauptTab> {
  @override
  HauptTab build() => HauptTab.dashboard;

  void setze(HauptTab tab) => state = tab;
}
