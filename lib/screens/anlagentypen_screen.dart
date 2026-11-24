import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/anlagentyp.dart';
import '../providers/anlagentypen_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/anlagentyp_dialog.dart';

class AnlagentypenScreen extends ConsumerWidget {
  const AnlagentypenScreen({super.key});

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
    Anlagentyp? anlagentyp,
  ) async {
    final ergebnis = await showDialog<Anlagentyp>(
      context: context,
      builder: (context) => AnlagentypDialog(anlagentyp: anlagentyp),
    );

    if (!context.mounted || ergebnis == null) return;

    final fehler = await ref
        .read(anlagentypenProvider.notifier)
        .speichern(ergebnis);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Anlagentyp gespeichert.')));
  }

  Future<void> _loeschen(
    BuildContext context,
    WidgetRef ref,
    Anlagentyp anlagentyp,
  ) async {
    final typId = anlagentyp.id;
    if (typId == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Anlagentyp löschen?'),
        content: Text(
          'Möchtest du „${anlagentyp.name}" wirklich löschen?\n\n'
          'Bereits angelegte Anlagen und Komponenten bleiben erhalten.',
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
        .read(anlagentypenProvider.notifier)
        .loeschen(typId);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Anlagentyp gelöscht.')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typenAsync = ref.watch(anlagentypenProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anlagentypen'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => _anzeigen(context, ref, null),
              icon: const Icon(Icons.add),
              label: const Text('Anlagentyp hinzufügen'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: typenAsync.when(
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
                  onPressed: () =>
                      ref.read(anlagentypenProvider.notifier).aktualisieren(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Erneut versuchen'),
                ),
              ],
            ),
          ),
          data: (typen) {
            if (typen.isEmpty) {
              return const Center(
                child: Text(
                  'Noch keine Anlagentypen vorhanden.',
                  style: TextStyle(fontSize: 18),
                ),
              );
            }

            return ListView.separated(
              itemCount: typen.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final typ = typen[index];
                final anzahl = typ.komponenten.length;

                return Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: const CircleAvatar(child: Icon(Icons.category)),
                    title: Text(
                      typ.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    subtitle: Text(
                      typ.beschreibung.isEmpty
                          ? '$anzahl Standardkomponente(n)'
                          : '${typ.beschreibung} • $anzahl Standardkomponente(n)',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (aktion) {
                        switch (aktion) {
                          case 'bearbeiten':
                            _anzeigen(context, ref, typ);
                          case 'loeschen':
                            _loeschen(context, ref, typ);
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
                    onTap: () => _anzeigen(context, ref, typ),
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
