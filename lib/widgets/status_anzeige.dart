import 'package:material_ui/material_ui.dart';

import '../models/komponenten_status.dart';

Color statusFarbe(KomponentenStatus status) {
  return switch (status) {
    KomponentenStatus.inOrdnung => Colors.green,
    KomponentenStatus.inBeobachtung => Colors.orange,
    KomponentenStatus.nichtInOrdnung => Colors.red,
  };
}

class KeineKomponentenAnzeige extends StatelessWidget {
  const KeineKomponentenAnzeige({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Keine Komponenten',
        style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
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
