import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/wartungshistorie_provider.dart';
import '../screens/wartungshistorie_screen.dart';
import 'wartungshistorie_kachel.dart';

class WartungshistorieBereich extends ConsumerWidget {
  const WartungshistorieBereich({
    super.key,
    required this.anlagenId,
    required this.anlageName,
  });

  final String anlagenId;
  final String anlageName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historieAsync = ref.watch(wartungshistorieProvider(anlagenId));

    return Card(
      child: ExpansionTile(
        title: const Text(
          'Wartungshistorie',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Letzte 5 Aktionen'),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 280),
            child: SingleChildScrollView(
              child: historieAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(16),
                  child: LinearProgressIndicator(),
                ),
                error: (fehler, _) => Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$fehler'),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(wartungshistorieProvider(anlagenId).notifier)
                            .aktualisieren(),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Erneut versuchen'),
                      ),
                    ],
                  ),
                ),
                data: (eintraege) {
                  if (eintraege.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Noch keine Einträge vorhanden.'),
                    );
                  }

                  final vorschau = eintraege.take(5).toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final eintrag in vorschau)
                        WartungshistorieKachel(eintrag: eintrag, kompakt: true),
                      const SizedBox(height: 4),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => WartungshistorieScreen(
                                anlagenId: anlagenId,
                                anlageName: anlageName,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.history),
                        label: const Text('Gesamte Historie anzeigen'),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
