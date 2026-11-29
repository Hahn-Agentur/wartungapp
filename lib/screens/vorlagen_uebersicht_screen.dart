import 'package:material_ui/material_ui.dart';

import 'anlagentypen_screen.dart';
import 'komponentenvorlagen_screen.dart';
import 'vorlagen_screen.dart';

class VorlagenUebersichtScreen extends StatelessWidget {
  const VorlagenUebersichtScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Vorlagen',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            'Anlagenvorlagen und Anlagentypen verwalten',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 18,
            runSpacing: 18,
            children: [
              _Karte(
                titel: 'Anlagenvorlagen',
                hinweis: 'Skizzen für den Anlagenplan',
                icon: Icons.dashboard_customize,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const _AnlagenvorlagenSeite(),
                  ),
                ),
              ),
              _Karte(
                titel: 'Anlagentypen',
                hinweis: 'Standardkomponenten je Typ (z. B. Rollenbahn)',
                icon: Icons.category,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AnlagentypenScreen(),
                  ),
                ),
              ),
              _Karte(
                titel: 'Komponentenvorlagen',
                hinweis: 'Komponenten mit eigenen Feldern',
                icon: Icons.build_circle_outlined,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const KomponentenvorlagenScreen(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnlagenvorlagenSeite extends StatelessWidget {
  const _AnlagenvorlagenSeite();

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(), body: const VorlagenScreen());
  }
}

class _Karte extends StatelessWidget {
  const _Karte({
    required this.titel,
    required this.hinweis,
    required this.icon,
    required this.onTap,
  });

  final String titel;
  final String hinweis;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 300,
      height: 200,
      child: Card(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(icon, color: scheme.primary, size: 32),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
                  ],
                ),
                Text(
                  titel,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(hinweis, style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
