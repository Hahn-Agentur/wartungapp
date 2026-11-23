import 'package:material_ui/material_ui.dart';

class Kennzahl extends StatelessWidget {
  const Kennzahl({
    super.key,
    required this.titel,
    required this.wert,
    required this.icon,
    required this.farbe,
  });

  final String titel;
  final String wert;
  final IconData icon;
  final Color farbe;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: farbe, size: 32),
            Text(
              wert,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            Text(titel, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
