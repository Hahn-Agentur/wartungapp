import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../models/wartungs_historie_eintrag.dart';
import 'status_anzeige.dart';

class WartungshistorieKachel extends StatelessWidget {
  const WartungshistorieKachel({
    super.key,
    required this.eintrag,
    this.kompakt = false,
  });

  final WartungsHistorieEintrag eintrag;
  final bool kompakt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final neuerStatus = komponentenStatusAusApi(eintrag.neuerStatus);
    final farbe = neuerStatus == null
        ? scheme.onSurfaceVariant
        : statusFarbe(neuerStatus);

    return Card(
      margin: EdgeInsets.only(bottom: kompakt ? 6 : 8),
      child: Padding(
        padding: EdgeInsets.all(kompakt ? 10 : 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 4, right: 10),
              decoration: BoxDecoration(color: farbe, shape: BoxShape.circle),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${komponentenStatusLabel(eintrag.alterStatus)} → '
                    '${komponentenStatusLabel(eintrag.neuerStatus)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${eintrag.komponenteNummer} – '
                    '${eintrag.komponenteName}',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    '${formatiereZeitpunkt(eintrag.ereignetAm)} • '
                    '${eintrag.technikerName ?? 'Unbekannt'}',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                  if (eintrag.bemerkung.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(eintrag.bemerkung),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
