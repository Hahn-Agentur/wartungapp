import 'package:material_ui/material_ui.dart';

import '../models/komponenten_status.dart';
import 'status_anzeige.dart';

class StatusZaehler extends StatelessWidget {
  const StatusZaehler({
    super.key,
    required this.inOrdnung,
    required this.inBeobachtung,
    required this.nichtInOrdnung,
    this.nurGroesserNull = true,
  });

  final int inOrdnung;
  final int inBeobachtung;
  final int nichtInOrdnung;
  final bool nurGroesserNull;

  int get _gesamt => inOrdnung + inBeobachtung + nichtInOrdnung;

  Widget _zaehler(String text, int anzahl, Color farbe) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$anzahl $text',
        style: TextStyle(
          color: farbe,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_gesamt == 0 && nurGroesserNull) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: scheme.onSurfaceVariant.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Keine Komponenten',
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    }

    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        if (!nurGroesserNull || inOrdnung > 0)
          _zaehler('OK', inOrdnung, statusFarbe(KomponentenStatus.inOrdnung)),
        if (!nurGroesserNull || inBeobachtung > 0)
          _zaehler(
            'Beobachtung',
            inBeobachtung,
            statusFarbe(KomponentenStatus.inBeobachtung),
          ),
        if (!nurGroesserNull || nichtInOrdnung > 0)
          _zaehler(
            'Störung',
            nichtInOrdnung,
            statusFarbe(KomponentenStatus.nichtInOrdnung),
          ),
      ],
    );
  }
}
