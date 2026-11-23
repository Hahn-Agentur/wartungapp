import 'package:material_ui/material_ui.dart';

class DetailZeile extends StatelessWidget {
  const DetailZeile({super.key, required this.titel, required this.wert});

  final String titel;
  final String wert;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 180,
            child: Text(
              titel,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(wert)),
        ],
      ),
    );
  }
}
