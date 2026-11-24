import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/stammdaten_lookup.dart';
import '../models/wartung.dart';
import '../providers/auth_provider.dart';
import '../providers/benutzer_provider.dart';
import '../providers/kunden_provider.dart';
import '../providers/wartungen_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/wartung_dialog.dart';
import 'wartung_details_screen.dart';

class WartungenScreen extends ConsumerWidget {
  const WartungenScreen({super.key});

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
    Wartung? wartung,
  ) async {
    final ergebnis = await showDialog<Wartung>(
      context: context,
      builder: (context) => WartungDialog(wartung: wartung),
    );

    if (!context.mounted || ergebnis == null) return;

    final notifier = ref.read(wartungenProvider.notifier);
    final fehler = wartung == null
        ? await notifier.anlegen(ergebnis)
        : await notifier.bearbeiten(wartung.id!, ergebnis);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Wartung gespeichert.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _loeschen(
    BuildContext context,
    WidgetRef ref,
    Wartung wartung,
  ) async {
    final wartungId = wartung.id;
    if (wartungId == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Wartung löschen?'),
        content: const Text('Möchtest du diese Wartung wirklich löschen?'),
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
        .read(wartungenProvider.notifier)
        .loeschen(wartungId);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Wartung gelöscht.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wartungenAsync = ref.watch(wartungenProvider);
    final kunden = ref.watch(kundenProvider).value ?? const [];
    final istAdmin = ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false;
    final benutzerListe =
        ref.watch(benutzerVerwaltungProvider).value ?? const [];
    final technikerNamen = {
      for (final benutzer in benutzerListe) benutzer.id: benutzer.name,
    };

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Wartungsplaner',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      istAdmin
                          ? 'Wartungen planen und Technikern zuweisen'
                          : 'Deine zugewiesenen Wartungen',
                    ),
                  ],
                ),
              ),
              if (istAdmin)
                FilledButton.icon(
                  onPressed: () => _anzeigen(context, ref, null),
                  icon: const Icon(Icons.add),
                  label: const Text('Wartung hinzufügen'),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: wartungenAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => _Fehler(
                fehler: fehler,
                erneutVersuchen: () =>
                    ref.read(wartungenProvider.notifier).aktualisieren(),
              ),
              data: (wartungen) {
                if (wartungen.isEmpty) {
                  return Center(
                    child: Text(
                      istAdmin
                          ? 'Noch keine Wartungen geplant.'
                          : 'Dir sind aktuell keine Wartungen zugewiesen.',
                      style: const TextStyle(fontSize: 18),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: wartungen.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final wartung = wartungen[index];
                    final kontext = findeBereich(kunden, wartung.bereichId);
                    final technikerName = technikerNamen[wartung.technikerId];
                    final zeit =
                        '${formatiereDatum(wartung.startDatum)} - '
                        '${formatiereDatum(wartung.endDatum)}';

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: const CircleAvatar(child: Icon(Icons.build)),
                        title: Text(
                          wartung.titel.isEmpty ? 'Wartung' : wartung.titel,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                kontext == null
                                    ? 'Bereich nicht gefunden'
                                    : '${kontext.kunde.name} • '
                                          '${kontext.bereich.name}',
                              ),
                              Text(zeit),
                              if (technikerName != null)
                                Text('Techniker: $technikerName'),
                            ],
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _StatusChip(status: wartung.status),
                            if (istAdmin)
                              PopupMenuButton<String>(
                                onSelected: (aktion) {
                                  switch (aktion) {
                                    case 'bearbeiten':
                                      _anzeigen(context, ref, wartung);
                                    case 'loeschen':
                                      _loeschen(context, ref, wartung);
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
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                        onTap: wartung.id == null
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => WartungDetailsScreen(
                                    wartungId: wartung.id!,
                                  ),
                                ),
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final WartungStatus status;

  Color get _farbe {
    return switch (status) {
      WartungStatus.geplant => Colors.blueGrey,
      WartungStatus.inArbeit => Colors.orange,
      WartungStatus.abgeschlossen => Colors.green,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: _farbe.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: _farbe, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _Fehler extends StatelessWidget {
  const _Fehler({required this.fehler, required this.erneutVersuchen});

  final Object fehler;
  final VoidCallback erneutVersuchen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.red),
          const SizedBox(height: 12),
          Text('$fehler', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: erneutVersuchen,
            icon: const Icon(Icons.refresh),
            label: const Text('Erneut versuchen'),
          ),
        ],
      ),
    );
  }
}
