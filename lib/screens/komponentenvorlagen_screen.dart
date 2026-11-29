import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/komponenten_vorlage.dart';
import '../providers/komponentenvorlagen_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/komponentenvorlage_dialog.dart';

class KomponentenvorlagenScreen extends ConsumerWidget {
  const KomponentenvorlagenScreen({super.key});

  void _fehlerZeigen(BuildContext context, Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: Colors.red),
    );
  }

  Future<void> _anzeigen(
    BuildContext context,
    WidgetRef ref,
    KomponentenVorlage? vorlage,
  ) async {
    final ergebnis = await showDialog<KomponentenVorlage>(
      context: context,
      builder: (context) => KomponentenvorlageDialog(vorlage: vorlage),
    );

    if (!context.mounted || ergebnis == null) return;

    final fehler = await ref
        .read(komponentenvorlagenProvider.notifier)
        .speichern(ergebnis);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Komponentenvorlage gespeichert.')),
    );
  }

  Future<void> _loeschen(
    BuildContext context,
    WidgetRef ref,
    KomponentenVorlage vorlage,
  ) async {
    final vorlagenId = vorlage.id;
    if (vorlagenId == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Komponentenvorlage löschen?'),
        content: Text(
          'Möchtest du „${vorlage.name}" wirklich löschen?\n\n'
          'Bereits angelegte Komponenten bleiben erhalten.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (!context.mounted || bestaetigt != true) return;

    final fehler = await ref
        .read(komponentenvorlagenProvider.notifier)
        .loeschen(vorlagenId);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Komponentenvorlage gelöscht.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vorlagenAsync = ref.watch(komponentenvorlagenProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Komponentenvorlagen'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => _anzeigen(context, ref, null),
              icon: const Icon(Icons.add),
              label: const Text('Vorlage hinzufügen'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: vorlagenAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (fehler, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                Text('$fehler', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => ref
                      .read(komponentenvorlagenProvider.notifier)
                      .aktualisieren(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Erneut versuchen'),
                ),
              ],
            ),
          ),
          data: (vorlagen) {
            if (vorlagen.isEmpty) {
              return const Center(
                child: Text(
                  'Noch keine Komponentenvorlagen vorhanden.',
                  style: TextStyle(fontSize: 18),
                ),
              );
            }

            return ListView.separated(
              itemCount: vorlagen.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final vorlage = vorlagen[index];
                final felder = vorlage.felder
                    .map((feld) => feld.name)
                    .where((name) => name.isNotEmpty)
                    .join(', ');

                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: const CircleAvatar(
                      child: Icon(Icons.build_circle_outlined),
                    ),
                    title: Text(
                      vorlage.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    subtitle: Text(
                      felder.isEmpty
                          ? 'Keine Felder definiert'
                          : 'Felder: $felder',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (aktion) {
                        switch (aktion) {
                          case 'bearbeiten':
                            _anzeigen(context, ref, vorlage);
                          case 'loeschen':
                            _loeschen(context, ref, vorlage);
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'bearbeiten',
                          child: Text('Bearbeiten'),
                        ),
                        PopupMenuItem(
                          value: 'loeschen',
                          child: Text('Löschen'),
                        ),
                      ],
                    ),
                    onTap: () => _anzeigen(context, ref, vorlage),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
