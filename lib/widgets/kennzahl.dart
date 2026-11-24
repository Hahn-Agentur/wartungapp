import 'package:material_ui/material_ui.dart';

class Kennzahl extends StatelessWidget {
  const Kennzahl({
    super.key,
    required this.titel,
    required this.wert,
    required this.icon,
    required this.farbe,
    this.onTap,
  });

  final String titel;
  final String wert;
  final IconData icon;
  final Color farbe;

  /// Wenn gesetzt, ist die Kachel anklickbar (z. B. Sprung zu einem Tab).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final inhalt = Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: farbe, size: 32),
              const Spacer(),
              if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            ],
          ),
          Text(
            wert,
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          Text(titel, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );

    return Card(
      child: onTap == null ? inhalt : InkWell(onTap: onTap, child: inhalt),
    );
  }
}
