import 'package:material_ui/material_ui.dart';

import '../core/status_farben.dart';
import '../models/komponenten_status.dart';

export '../core/status_farben.dart' show statusFarbe;

class KeineKomponentenAnzeige extends StatelessWidget {
  const KeineKomponentenAnzeige({super.key});

  @override
  Widget build(BuildContext context) {
    final farbe = Theme.of(context).colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'Keine Komponenten',
        style: TextStyle(color: farbe, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class StatusAnzeige extends StatelessWidget {
  const StatusAnzeige({super.key, required this.status});

  final KomponentenStatus status;

  @override
  Widget build(BuildContext context) {
    final farbe = statusFarbe(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: farbe, fontWeight: FontWeight.bold),
      ),
    );
  }
}
