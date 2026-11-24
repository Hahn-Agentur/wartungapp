import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../models/benutzer.dart';
import '../providers/auth_provider.dart';
import '../providers/benutzer_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/benutzer_dialog.dart';

class BenutzerScreen extends ConsumerWidget {
  const BenutzerScreen({super.key});

  void _fehlerZeigen(BuildContext context, Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
    );
  }

  void _erfolgZeigen(BuildContext context, String nachricht) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeErfolg),
    );
  }

  Future<void> _anlegen(BuildContext context, WidgetRef ref) async {
    final ergebnis = await showDialog<BenutzerFormular>(
      context: context,
      builder: (context) => const BenutzerDialog(),
    );

    if (!context.mounted || ergebnis == null) return;

    final fehler = await ref
        .read(benutzerVerwaltungProvider.notifier)
        .anlegen(
          name: ergebnis.name,
          email: ergebnis.email,
          passwort: ergebnis.passwort,
          rolle: ergebnis.rolle,
        );

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    _erfolgZeigen(context, 'Benutzer angelegt.');
  }

  Future<void> _bearbeiten(
    BuildContext context,
    WidgetRef ref,
    Benutzer benutzer,
    String? eigeneId,
  ) async {
    final ergebnis = await showDialog<BenutzerFormular>(
      context: context,
      builder: (context) => BenutzerDialog(benutzer: benutzer),
    );

    if (!context.mounted || ergebnis == null) return;

    if (benutzer.id == eigeneId && ergebnis.rolle != benutzer.rolle) {
      _fehlerZeigen(
        context,
        const ApiException(0, 'Die eigene Rolle kann nicht geändert werden.'),
      );
      return;
    }

    final fehler = await ref
        .read(benutzerVerwaltungProvider.notifier)
        .aendern(
          benutzer.id,
          name: ergebnis.name,
          passwort: ergebnis.passwort.isEmpty ? null : ergebnis.passwort,
          rolle: ergebnis.rolle,
        );

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    _erfolgZeigen(context, 'Benutzer gespeichert.');
  }

  Future<void> _aktivSetzen(
    BuildContext context,
    WidgetRef ref,
    Benutzer benutzer,
    bool aktiv,
    String? eigeneId,
  ) async {
    if (benutzer.id == eigeneId && !aktiv) {
      _fehlerZeigen(
        context,
        const ApiException(
          0,
          'Das eigene Konto kann nicht deaktiviert werden.',
        ),
      );
      return;
    }

    final fehler = await ref
        .read(benutzerVerwaltungProvider.notifier)
        .aendern(benutzer.id, aktiv: aktiv);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    _erfolgZeigen(
      context,
      aktiv ? 'Benutzer aktiviert.' : 'Benutzer deaktiviert.',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final benutzerAsync = ref.watch(benutzerVerwaltungProvider);
    final eigeneId = ref.watch(aktuellerBenutzerProvider)?.id;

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
                      'Benutzerverwaltung',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('Konten anlegen, Rollen und Status verwalten'),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _anlegen(context, ref),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Benutzer hinzufügen'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: benutzerAsync.when(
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
                          .read(benutzerVerwaltungProvider.notifier)
                          .aktualisieren(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Erneut versuchen'),
                    ),
                  ],
                ),
              ),
              data: (benutzer) {
                if (benutzer.isEmpty) {
                  return const Center(
                    child: Text(
                      'Keine Benutzer vorhanden.',
                      style: TextStyle(fontSize: 18),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: benutzer.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final eintrag = benutzer[index];

                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(14),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: eintrag.aktiv
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                          child: Icon(
                            Icons.person,
                            color: eintrag.aktiv
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                eintrag.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            if (!eintrag.aktiv) ...[
                              const SizedBox(width: 8),
                              const Chip(
                                label: Text('Inaktiv'),
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${eintrag.email} • ${eintrag.rolle.label}',
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (aktion) {
                            switch (aktion) {
                              case 'bearbeiten':
                                _bearbeiten(context, ref, eintrag, eigeneId);
                              case 'aktivieren':
                                _aktivSetzen(
                                  context,
                                  ref,
                                  eintrag,
                                  true,
                                  eigeneId,
                                );
                              case 'deaktivieren':
                                _aktivSetzen(
                                  context,
                                  ref,
                                  eintrag,
                                  false,
                                  eigeneId,
                                );
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'bearbeiten',
                              child: Text('Bearbeiten'),
                            ),
                            PopupMenuItem(
                              value: eintrag.aktiv
                                  ? 'deaktivieren'
                                  : 'aktivieren',
                              child: Text(
                                eintrag.aktiv ? 'Deaktivieren' : 'Aktivieren',
                              ),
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
