import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../models/plan_symbol.dart';
import '../providers/plan_symbole_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/vorlage_dialog.dart';
import '../widgets/plan/plan_symbol_painter.dart';

class VorlagenScreen extends ConsumerWidget {
  const VorlagenScreen({super.key});

  void _fehlerZeigen(BuildContext context, Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
    );
  }

  Future<void> _anzeigen(
    BuildContext context,
    WidgetRef ref,
    PlanSymbol? vorlage, {
    bool kopie = false,
  }) async {
    final ergebnis = await showDialog<PlanSymbol>(
      context: context,
      builder: (context) => VorlageDialog(vorlage: vorlage, kopie: kopie),
    );

    if (!context.mounted || ergebnis == null) return;

    final fehler = await ref
        .read(planSymboleProvider.notifier)
        .speichern(ergebnis);

    if (!context.mounted || fehler != null) {
      if (context.mounted && fehler != null) _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vorlage gespeichert.'),
        backgroundColor: farbeErfolg,
      ),
    );
  }

  Future<void> _loeschen(
    BuildContext context,
    WidgetRef ref,
    PlanSymbol vorlage,
  ) async {
    final vorlagenId = vorlage.id;

    if (vorlagenId == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vorlage löschen?'),
        content: Text(
          'Möchtest du "${vorlage.name}" wirklich löschen?\n\n'
          'Bereits platzierte Elemente behalten ihre Skizze.',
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
        .read(planSymboleProvider.notifier)
        .loeschen(vorlagenId);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vorlage gelöscht.'),
        backgroundColor: farbeErfolg,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final symboleAsync = ref.watch(planSymboleProvider);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Anlagenvorlagen',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Globale Vorlagen und Anlagentypen für Pläne verwalten',
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _anzeigen(context, ref, null),
                icon: const Icon(Icons.add),
                label: const Text('Vorlage hinzufügen'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: symboleAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48, color: farbeGefahr),
                    const SizedBox(height: 12),
                    Text('$fehler', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => ref
                          .read(planSymboleProvider.notifier)
                          .aktualisieren(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Erneut versuchen'),
                    ),
                  ],
                ),
              ),
              data: (symbole) {
                if (symbole.isEmpty) {
                  return const Center(
                    child: Text(
                      'Noch keine Vorlagen vorhanden.',
                      style: TextStyle(fontSize: 18),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: symbole.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final vorlage = symbole[index];

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: SizedBox(
                          width: 76,
                          height: 50,
                          child: CustomPaint(
                            painter: PlanSymbolPainter(
                              geometrie: vorlage.geometrie,
                              farbe: Colors.blueGrey,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                vorlage.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            if (vorlage.schluessel == null) ...[
                              const SizedBox(width: 8),
                              const Tooltip(
                                message:
                                    'Ohne technischen Schlüssel – erscheint '
                                    'nicht im Plan-Editor.',
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 18,
                                  color: farbeWarnung,
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${vorlage.kategorie} • '
                          '${vorlage.empfohlenerAnlagentyp ?? 'kein Anlagentyp'} • '
                          '${vorlage.standardBreite.toStringAsFixed(0)} × '
                          '${vorlage.standardHoehe.toStringAsFixed(0)}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (aktion) {
                            switch (aktion) {
                              case 'bearbeiten':
                                _anzeigen(context, ref, vorlage);
                              case 'duplizieren':
                                _anzeigen(
                                  context,
                                  ref,
                                  PlanSymbol(
                                    name: '${vorlage.name} (Kopie)',
                                    kategorie: vorlage.kategorie,
                                    geometrie: vorlage.geometrie,
                                    standardBreite: vorlage.standardBreite,
                                    standardHoehe: vorlage.standardHoehe,
                                    empfohlenerAnlagentyp:
                                        vorlage.empfohlenerAnlagentyp,
                                    version: vorlage.version,
                                  ),
                                  kopie: true,
                                );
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
                              value: 'duplizieren',
                              child: Text('Duplizieren'),
                            ),
                            PopupMenuItem(
                              value: 'loeschen',
                              child: Text('Löschen'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
