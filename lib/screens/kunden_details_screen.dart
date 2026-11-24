import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../core/stammdaten_lookup.dart';
import '../models/bereich.dart';
import '../models/kunde.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../services/api_client.dart';
import '../widgets/detail_zeile.dart';
import '../widgets/dialogs/bereich_dialog.dart';
import '../widgets/dialogs/kunde_dialog.dart';
import 'bereich_details_screen.dart';

class KundenDetailsScreen extends ConsumerWidget {
  const KundenDetailsScreen({super.key, required this.kundenId});

  final String kundenId;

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

  Future<void> _kundeBearbeiten(
    BuildContext context,
    WidgetRef ref,
    Kunde kunde,
  ) async {
    final geaenderterKunde = await showDialog<Kunde>(
      context: context,
      builder: (context) => KundeDialog(kunde: kunde),
    );

    if (!context.mounted || geaenderterKunde == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .kundeBearbeiten(kundenId, geaenderterKunde);
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
    }
  }

  Future<void> _kundeLoeschen(
    BuildContext context,
    WidgetRef ref,
    Kunde kunde,
  ) async {
    final anzahlBereiche = kunde.bereiche.length;
    final anzahlAnlagen = kunde.bereiche.fold<int>(
      0,
      (summe, bereich) => summe + bereich.anlagen.length,
    );
    final anzahlKomponenten = kunde.bereiche.fold<int>(
      0,
      (summe, bereich) =>
          summe +
          bereich.anlagen.fold<int>(
            0,
            (anzahl, anlage) => anzahl + anlage.komponenten.length,
          ),
    );

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Kunden komplett löschen?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Möchtest du "${kunde.name}" wirklich löschen?'),
              const SizedBox(height: 16),
              Text('Bereiche: $anzahlBereiche'),
              Text('Anlagen: $anzahlAnlagen'),
              Text('Komponenten: $anzahlKomponenten'),
              const SizedBox(height: 16),
              const Text(
                'Alle Bereiche, Anlagen und deren Komponenten werden '
                'gelöscht. Das kann nicht rückgängig gemacht werden.',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: farbeGefahr),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Endgültig löschen'),
            ),
          ],
        );
      },
    );

    if (!context.mounted || bestaetigt != true) return;

    try {
      await ref.read(kundenProvider.notifier).kundeLoeschen(kundenId);
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
      return;
    }

    if (context.mounted) Navigator.of(context).pop();
  }

  Future<void> _bereichBearbeiten(
    BuildContext context,
    WidgetRef ref,
    Bereich bereich,
  ) async {
    final bereichId = bereich.id;

    if (bereichId == null) {
      _fehlerZeigen(
        context,
        const ApiException(0, 'Bereich hat keine Server-ID'),
      );
      return;
    }

    final geaenderterBereich = await showDialog<Bereich>(
      context: context,
      builder: (context) => BereichDialog(bereich: bereich),
    );

    if (!context.mounted || geaenderterBereich == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .bereichBearbeiten(bereichId, geaenderterBereich);
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
    }
  }

  Future<void> _bereichHinzufuegen(BuildContext context, WidgetRef ref) async {
    final neuerBereich = await showDialog<Bereich>(
      context: context,
      builder: (context) => const BereichDialog(),
    );

    if (!context.mounted || neuerBereich == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .bereichHinzufuegen(kundenId, neuerBereich);
    } catch (fehler) {
      if (context.mounted) _fehlerZeigen(context, fehler);
    }
  }

  Future<void> _bereichLoeschen(
    BuildContext context,
    WidgetRef ref,
    Bereich bereich,
  ) async {
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Bereich löschen?'),
          content: Text('Möchtest du "${bereich.name}" wirklich löschen?'),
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
        );
      },
    );

    if (!context.mounted || bestaetigt != true) return;

    final bereichId = bereich.id;

    if (bereichId == null) {
      _fehlerZeigen(
        context,
        const ApiException(0, 'Bereich hat keine Server-ID'),
      );
      return;
    }

    try {
      await ref
          .read(kundenProvider.notifier)
          .bereichLoeschen(kundenId, bereichId);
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
        final kunde = findeKunde(kunden, kundenId);

        if (kunde == null) {
          return const Scaffold(
            body: SafeArea(child: Center(child: Text('Kunde nicht gefunden.'))),
          );
        }

        return _Inhalt(
          kunde: kunde,
          istAdmin: ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false,
          kundeBearbeiten: () => _kundeBearbeiten(context, ref, kunde),
          kundeLoeschen: () => _kundeLoeschen(context, ref, kunde),
          bereichHinzufuegen: () => _bereichHinzufuegen(context, ref),
          bereichBearbeiten: (bereich) =>
              _bereichBearbeiten(context, ref, bereich),
          bereichLoeschen: (bereich) => _bereichLoeschen(context, ref, bereich),
        );
      },
    );
  }
}

class _Inhalt extends StatelessWidget {
  const _Inhalt({
    required this.kunde,
    required this.istAdmin,
    required this.kundeBearbeiten,
    required this.kundeLoeschen,
    required this.bereichHinzufuegen,
    required this.bereichBearbeiten,
    required this.bereichLoeschen,
  });

  final Kunde kunde;
  final bool istAdmin;
  final VoidCallback kundeBearbeiten;
  final VoidCallback kundeLoeschen;
  final VoidCallback bereichHinzufuegen;
  final void Function(Bereich bereich) bereichBearbeiten;
  final void Function(Bereich bereich) bereichLoeschen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(kunde.name),
        actions: [
          if (istAdmin)
            IconButton(
              tooltip: 'Kunde bearbeiten',
              icon: const Icon(Icons.edit_outlined),
              onPressed: kundeBearbeiten,
            ),
          if (istAdmin)
            IconButton(
              tooltip: 'Kunde löschen',
              icon: const Icon(Icons.delete_outline, color: farbeGefahr),
              onPressed: kundeLoeschen,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kundendetails',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DetailZeile(titel: 'Kundennummer', wert: kunde.nummer),
                    DetailZeile(titel: 'Firma', wert: kunde.name),
                    DetailZeile(titel: 'Anschrift', wert: kunde.adresse),
                    DetailZeile(
                      titel: 'Ansprechpartner',
                      wert: kunde.ansprechpartner,
                    ),
                    DetailZeile(titel: 'Telefon', wert: kunde.telefon),
                    DetailZeile(titel: 'E-Mail', wert: kunde.email),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Kundenbereiche',
                    style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
                  ),
                ),
                if (istAdmin)
                  FilledButton.icon(
                    onPressed: bereichHinzufuegen,
                    icon: const Icon(Icons.add),
                    label: const Text('Bereich hinzufügen'),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: kunde.bereiche.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.factory_outlined,
                            size: 55,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Noch keine Bereiche vorhanden',
                            style: TextStyle(fontSize: 18),
                          ),
                          Text(
                            'Lege den ersten Produktionsbereich an.',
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
                      itemCount: kunde.bereiche.length,
                      itemBuilder: (context, index) {
                        final bereich = kunde.bereiche[index];

                        return Card(
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(14),
                            leading: const CircleAvatar(
                              child: Icon(Icons.factory),
                            ),
                            title: Text(
                              bereich.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                            subtitle: Text(
                              bereich.beschreibung.isEmpty
                                  ? 'Keine Beschreibung'
                                  : bereich.beschreibung,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (istAdmin)
                                  IconButton(
                                    tooltip: 'Bereich bearbeiten',
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () => bereichBearbeiten(bereich),
                                  ),
                                if (istAdmin)
                                  IconButton(
                                    tooltip: 'Bereich löschen',
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: farbeGefahr,
                                    ),
                                    onPressed: () => bereichLoeschen(bereich),
                                  ),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: bereich.id == null
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            BereichDetailsScreen(
                                              bereichId: bereich.id!,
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
