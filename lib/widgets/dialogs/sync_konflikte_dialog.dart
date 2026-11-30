import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/app_database.dart';
import '../../core/format.dart';
import '../../providers/sync_konflikte_provider.dart';

/// Zeigt lokal gespeicherte Sync-Konflikte und erlaubt die Auflösung.
class SyncKonflikteDialog extends ConsumerWidget {
  const SyncKonflikteDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final konflikteAsync = ref.watch(syncKonflikteProvider);

    return AlertDialog(
      title: const Text('Sync-Konflikte'),
      content: SizedBox(
        width: 600,
        height: 440,
        child: konflikteAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (fehler, _) => Center(child: Text('$fehler')),
          data: (konflikte) {
            if (konflikte.isEmpty) {
              return const Center(child: Text('Keine Konflikte vorhanden.'));
            }

            return ListView.separated(
              itemCount: konflikte.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) =>
                  _KonfliktKarte(konflikt: konflikte[index]),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Schließen'),
        ),
      ],
    );
  }
}

class _KonfliktKarte extends ConsumerStatefulWidget {
  const _KonfliktKarte({required this.konflikt});

  final SyncConflict konflikt;

  @override
  ConsumerState<_KonfliktKarte> createState() => _KonfliktKarteState();
}

class _KonfliktKarteState extends ConsumerState<_KonfliktKarte> {
  bool _arbeitet = false;

  Future<void> _ausfuehren(Future<Object?> Function() aktion) async {
    if (_arbeitet) return;
    setState(() => _arbeitet = true);

    try {
      final fehler = await aktion();
      if (!mounted) return;

      if (fehler != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$fehler')));
      }
    } catch (fehler) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Fehler: $fehler')));
    } finally {
      if (mounted) setState(() => _arbeitet = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final konflikt = widget.konflikt;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${konflikt.entity} · ${konflikt.entityId}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              formatiereZeitpunkt(konflikt.createdAt),
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            _WertZeile(
              titel: 'Lokal',
              text: _zusammenfassung(konflikt.localPayload),
            ),
            const SizedBox(height: 4),
            _WertZeile(
              titel: 'Server',
              text: _zusammenfassung(konflikt.serverPayload),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _arbeitet
                      ? null
                      : () => _ausfuehren(
                          () => ref
                              .read(syncKonflikteProvider.notifier)
                              .serverUebernehmen(konflikt),
                        ),
                  child: const Text('Server übernehmen'),
                ),
                FilledButton(
                  onPressed: _arbeitet
                      ? null
                      : () => _ausfuehren(
                          () => ref
                              .read(syncKonflikteProvider.notifier)
                              .lokalBehalten(konflikt),
                        ),
                  child: const Text('Lokal behalten'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WertZeile extends StatelessWidget {
  const _WertZeile({required this.titel, required this.text});

  final String titel;
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 60,
          child: Text(
            titel,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    );
  }
}

String _zusammenfassung(String json) {
  final daten = jsonDecode(json);

  if (daten is! Map<String, dynamic> || daten.isEmpty) return '(leer)';

  final teile = <String>[];

  for (final eintrag in daten.entries) {
    if (eintrag.key == 'geometrie' || eintrag.key == 'eigenschaften') continue;

    teile.add('${eintrag.key}: ${eintrag.value}');
    if (teile.length >= 8) break;
  }

  return teile.isEmpty ? '(leer)' : teile.join(' · ');
}
