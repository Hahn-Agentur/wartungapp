import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/bereich.dart';
import '../models/komponenten_status.dart';
import '../providers/anlagentypen_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/anlage_dialog.dart';
import '../widgets/status_zaehler.dart';
import 'anlage_details_screen.dart';
import 'anlagenplan_screen.dart';

class BereichDetailsScreen extends ConsumerWidget {
  const BereichDetailsScreen({super.key, required this.bereichId});

  final String bereichId;

  void _fehlerZeigen(BuildContext context, Object fehler) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          fehler is ApiException
              ? fehler.message
              : 'Aktion fehlgeschlagen: $fehler',
        ),
        backgroundColor: farbeGefahr,
      ),
    );
  }

  Future<void> _anlageHinzufuegen(BuildContext context, WidgetRef ref) async {
    final ergebnis = await showDialog<AnlageDialogErgebnis>(
      context: context,
      builder: (context) => const AnlageDialog(),
    );

    if (!context.mounted || ergebnis == null) return;

    try {
      final notifier = ref.read(kundenProvider.notifier);
      final neueAnlage = await notifier.anlageHinzufuegen(
        bereichId,
        ergebnis.anlage,
      );

      if (ergebnis.komponentenUebernehmen && ergebnis.anlagentypId != null) {
        final anlagenId = neueAnlage.id;

        if (anlagenId != null) {
          final typen = ref.read(anlagentypenProvider).value ?? const [];
          final typ = typen.where((t) => t.id == ergebnis.anlagentypId);

          if (typ.isNotEmpty) {
            for (final komponente in typ.first.komponenten) {
              await notifier.komponenteHinzufuegen(
                anlagenId,
                AnlagenKomponente(
                  name: komponente.name,
                  nummer: komponente.nummer,
                  stueckzahl: komponente.stueckzahl,
                  beschreibung: komponente.beschreibung,
                  eigenschaften: komponente.eigenschaften,
                ),
              );
            }
          }
        }
      }
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
    }
  }

  Future<void> _anlageLoeschen(
    BuildContext context,
    WidgetRef ref,
    Anlage anlage,
  ) async {
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Anlage löschen?'),
        content: Text('Möchtest du "${anlage.name}" wirklich löschen?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (!context.mounted || bestaetigt != true) return;

    final anlagenId = anlage.id;

    if (anlagenId == null) {
      _fehlerZeigen(
        context,
        const ApiException(0, 'Anlage hat keine Server-ID'),
      );
      return;
    }

    try {
      await ref.read(kundenProvider.notifier).anlageLoeschen(anlagenId);
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
    }
  }

  Future<void> _anlageBearbeiten(
    BuildContext context,
    WidgetRef ref,
    Anlage anlage,
  ) async {
    final anlagenId = anlage.id;

    if (anlagenId == null) {
      _fehlerZeigen(
        context,
        const ApiException(0, 'Anlage hat keine Server-ID'),
      );
      return;
    }

    final ergebnis = await showDialog<AnlageDialogErgebnis>(
      context: context,
      builder: (context) => AnlageDialog(anlage: anlage),
    );

    if (!context.mounted || ergebnis == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .anlageBearbeiten(anlagenId, ergebnis.anlage);
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kundenAsync = ref.watch(kundenProvider);

    return kundenAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      ),
      error: (fehler, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Fehler: $fehler')),
      ),
      data: (kunden) {
        final eintrag = findeBereich(kunden, bereichId);

        if (eintrag == null) {
          return const Scaffold(
            body: SafeArea(
              child: Center(child: Text('Bereich nicht gefunden.')),
            ),
          );
        }

        return _Inhalt(
          bereich: eintrag.bereich,
          istAdmin: ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false,
          anlageHinzufuegen: () => _anlageHinzufuegen(context, ref),
          anlageBearbeiten: (anlage) => _anlageBearbeiten(context, ref, anlage),
          anlageLoeschen: (anlage) => _anlageLoeschen(context, ref, anlage),
          anlagenplanOeffnen: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AnlagenplanScreen(bereichId: bereichId),
              ),
            );
          },
        );
      },
    );
  }
}

class _Inhalt extends StatelessWidget {
  const _Inhalt({
    required this.bereich,
    required this.istAdmin,
    required this.anlageHinzufuegen,
    required this.anlageBearbeiten,
    required this.anlageLoeschen,
    required this.anlagenplanOeffnen,
  });

  final Bereich bereich;
  final bool istAdmin;
  final VoidCallback anlageHinzufuegen;
  final void Function(Anlage anlage) anlageBearbeiten;
  final void Function(Anlage anlage) anlageLoeschen;
  final VoidCallback anlagenplanOeffnen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(bereich.name)),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              bereich.name,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              bereich.beschreibung.isEmpty
                  ? 'Keine Beschreibung vorhanden'
                  : bereich.beschreibung,
            ),
            const SizedBox(height: 30),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Anlagen in diesem Bereich',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: anlagenplanOeffnen,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Anlagenplan'),
                ),
                const SizedBox(width: 12),
                if (istAdmin)
                  FilledButton.icon(
                    onPressed: anlageHinzufuegen,
                    icon: const Icon(Icons.add),
                    label: const Text('Anlage hinzufügen'),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: bereich.anlagen.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.precision_manufacturing,
                            size: 55,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Noch keine Anlagen vorhanden',
                            style: TextStyle(fontSize: 18),
                          ),
                          Text(
                            'Lege die erste Anlage an.',
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: bereich.anlagen.length,
                      itemBuilder: (context, index) {
                        final anlage = bereich.anlagen[index];

                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: const CircleAvatar(
                              child: Icon(Icons.precision_manufacturing),
                            ),
                            title: Text(
                              anlage.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            subtitle: Text('${anlage.nummer} • ${anlage.typ}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                KomponentenZaehler(anlage: anlage),
                                const SizedBox(width: 12),
                                if (istAdmin)
                                  IconButton(
                                    tooltip: 'Anlage bearbeiten',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => anlageBearbeiten(anlage),
                                  ),
                                if (istAdmin)
                                  IconButton(
                                    tooltip: 'Anlage löschen',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: farbeGefahr,
                                    ),
                                    onPressed: () => anlageLoeschen(anlage),
                                  ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: anlage.id == null
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            AnlageDetailsScreen(
                                              anlagenId: anlage.id!,
                                            ),
                                      ),
                                    );
                                  },
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class KomponentenZaehler extends StatelessWidget {
  const KomponentenZaehler({super.key, required this.anlage});

  final Anlage anlage;

  int _anzahl(KomponentenStatus status) {
    return anlage.komponenten.where((k) => k.status == status).length;
  }

  @override
  Widget build(BuildContext context) {
    return StatusZaehler(
      inOrdnung: _anzahl(KomponentenStatus.inOrdnung),
      inBeobachtung: _anzahl(KomponentenStatus.inBeobachtung),
      nichtInOrdnung: _anzahl(KomponentenStatus.nichtInOrdnung),
      nurGroesserNull: false,
    );
  }
}
