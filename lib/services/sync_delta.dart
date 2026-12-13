/// Reine Logik für den Delta-Sync (`/api/sync/changes`).
///
/// Ordnet die Entitäten des Änderungsprotokolls den Listen im Snapshot zu.
/// Nur diese Entitäten werden vom Client zwischengespeichert; andere
/// (z. B. `anlagentyp`, `komponentenvorlage`) werden bewusst ignoriert.
const Map<String, String> snapshotSchluessel = {
  'kunde': 'kunden',
  'bereich': 'bereiche',
  'anlage': 'anlagen',
  'komponente': 'komponenten',
  'foto': 'fotos',
};

/// Ob die Änderungen eine Löschung einer vom Client gecachten Entität enthalten.
///
/// Der Server protokolliert kaskadierte Löschungen (z. B. beim Löschen eines
/// Kunden) nicht einzeln. Enthält ein Delta also eine Löschung, lädt der Client
/// Sicherheitshalber den vollständigen Snapshot neu.
bool enthaeltLoeschung(Iterable<Object?> changes) {
  for (final change in changes) {
    if (change is! Map<String, dynamic>) continue;
    if (change['operation'] != 'delete') continue;
    if (snapshotSchluessel.containsKey(change['entity'])) return true;
  }

  return false;
}

/// Wendet Änderungen aus `/api/sync/changes` auf einen Snapshot an.
///
/// `upsert` ersetzt den Eintrag mit gleicher `id` (oder fügt ihn neu ein),
/// `delete` entfernt ihn. Andere Entitäten werden ignoriert. Der übergebene
/// Snapshot wird nicht verändert.
Map<String, dynamic> wendeAenderungenAn(
  Map<String, dynamic> snapshot,
  Iterable<Object?> changes,
) {
  final daten = <String, dynamic>{...snapshot};

  for (final key in snapshotSchluessel.values) {
    daten[key] = _kopiereListe(daten[key]);
  }

  for (final change in changes) {
    if (change is! Map<String, dynamic>) continue;

    final key = snapshotSchluessel[change['entity']];
    if (key == null) continue;

    final entityId = change['entityId'];
    if (entityId is! String) continue;

    final liste = daten[key] as List<Map<String, dynamic>>;

    if (change['operation'] == 'delete') {
      liste.removeWhere((eintrag) => eintrag['id'] == entityId);
      continue;
    }

    final payload = change['payload'];
    if (payload is! Map<String, dynamic>) continue;

    final index = liste.indexWhere((eintrag) => eintrag['id'] == entityId);

    if (index >= 0) {
      liste[index] = payload;
    } else {
      liste.add(payload);
    }
  }

  return daten;
}

List<Map<String, dynamic>> _kopiereListe(Object? roh) {
  if (roh is! List) return [];

  return [
    for (final eintrag in roh)
      if (eintrag is Map<String, dynamic>) {...eintrag},
  ];
}
