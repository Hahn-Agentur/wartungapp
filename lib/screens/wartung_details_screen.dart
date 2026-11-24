import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/wartung.dart';
import '../models/wartungs_historie_eintrag.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../providers/wartung_pruefungen_provider.dart';
import '../providers/wartungen_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/komponente_dialog.dart';
import '../widgets/dialogs/komponente_status_dialog.dart';
import '../widgets/status_anzeige.dart';

class WartungDetailsScreen extends ConsumerStatefulWidget {
  const WartungDetailsScreen({super.key, required this.wartungId});

  final String wartungId;

  @override
  ConsumerState<WartungDetailsScreen> createState() =>
      _WartungDetailsScreenState();
}

class _WartungDetailsScreenState extends ConsumerState<WartungDetailsScreen> {
  bool _busy = false;

  void _fehlerZeigen(Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: Colors.red),
    );
  }

  Wartung? _geladeneWartung() {
    final alle = ref.watch(wartungenProvider).value ?? const [];

    for (final wartung in alle) {
      if (wartung.id == widget.wartungId) return wartung;
    }

    return null;
  }

  Future<void> _pruefen(AnlagenKomponente komponente) async {
    final komponentenId = komponente.id;
    if (komponentenId == null) return;

    final wechsel = await showDialog<KomponentenStatusWechsel>(
      context: context,
      builder: (context) => KomponenteStatusDialog(
        komponente: komponente,
        erlaubeBestaetigung: true,
      ),
    );

    if (!mounted || wechsel == null) return;

    setState(() => _busy = true);

    Object? fehler;
    try {
      await ref
          .read(kundenProvider.notifier)
          .komponenteStatusAendern(
            komponentenId,
            wechsel.status,
            wechsel.bemerkung,
            wartungId: widget.wartungId,
          );
      ref.invalidate(wartungPruefungenProvider(widget.wartungId));
      await ref.read(wartungenProvider.notifier).aktualisieren();
    } catch (ausnahme) {
      fehler = ausnahme;
    }

    if (!mounted) return;
    setState(() => _busy = false);

    if (fehler != null) _fehlerZeigen(fehler);
  }

  Future<void> _komponenteHinzufuegen(Anlage anlage) async {
    final anlagenId = anlage.id;
    if (anlagenId == null) return;

    final neue = await showDialog<AnlagenKomponente>(
      context: context,
      builder: (context) => const KomponenteDialog(),
    );

    if (!mounted || neue == null) return;

    setState(() => _busy = true);

    try {
      final erstellt = await ref
          .read(kundenProvider.notifier)
          .komponenteHinzufuegen(anlagenId, neue);

      // Neu angelegte Komponente gilt direkt als geprüft.
      if (erstellt.id != null) {
        await ref
            .read(kundenProvider.notifier)
            .komponenteStatusAendern(
              erstellt.id!,
              erstellt.status,
              'Neu angelegt',
              wartungId: widget.wartungId,
            );
      }

      ref.invalidate(wartungPruefungenProvider(widget.wartungId));
      await ref.read(wartungenProvider.notifier).aktualisieren();
    } catch (fehler) {
      if (mounted) _fehlerZeigen(fehler);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _abschliessen() async {
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Wartung abschließen?'),
        content: const Text(
          'Alle Komponenten sind geprüft. Möchtest du die Wartung als '
          'abgeschlossen markieren?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Abschließen'),
          ),
        ],
      ),
    );

    if (!mounted || bestaetigt != true) return;

    setState(() => _busy = true);
    final fehler = await ref
        .read(wartungenProvider.notifier)
        .statusSetzen(widget.wartungId, WartungStatus.abgeschlossen);

    if (!mounted) return;
    setState(() => _busy = false);

    if (fehler != null) {
      _fehlerZeigen(fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Wartung abgeschlossen.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wartung = _geladeneWartung();
    final benutzer = ref.watch(aktuellerBenutzerProvider);
    final kunden = ref.watch(kundenProvider).value ?? const [];
    final pruefungenAsync = ref.watch(
      wartungPruefungenProvider(widget.wartungId),
    );

    if (wartung == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Wartung nicht gefunden.')),
      );
    }

    final kontext = findeBereich(kunden, wartung.bereichId);
    final anlagen = kontext?.bereich.anlagen ?? const <Anlage>[];
    final geprueft = <String>{
      for (final eintrag
          in pruefungenAsync.value ?? const <WartungsHistorieEintrag>[])
        if (eintrag.komponenteId != null) eintrag.komponenteId!,
    };
    final alleKomponenten = [
      for (final anlage in anlagen) ...anlage.komponenten,
    ];
    final gesamt = alleKomponenten.length;
    final geprueftAnzahl = alleKomponenten
        .where((k) => k.id != null && geprueft.contains(k.id))
        .length;
    final vollstaendig = gesamt == 0 || geprueftAnzahl >= gesamt;
    final darfBearbeiten =
        benutzer != null &&
        (benutzer.istAdmin || benutzer.id == wartung.technikerId) &&
        !wartung.istAbgeschlossen;

    return Scaffold(
      appBar: AppBar(
        title: Text(wartung.titel.isEmpty ? 'Wartung' : wartung.titel),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wartung.titel.isEmpty ? 'Wartung' : wartung.titel,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      kontext == null
                          ? 'Bereich nicht gefunden'
                          : '${kontext.kunde.name} • ${kontext.bereich.name}',
                    ),
                    Text(
                      'Zeitraum: ${formatiereDatum(wartung.startDatum)} - '
                      '${formatiereDatum(wartung.endDatum)}',
                    ),
                    const SizedBox(height: 6),
                    Text('Status: ${wartung.status.label}'),
                    if (wartung.beschreibung.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(wartung.beschreibung),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Fortschritt: $geprueftAnzahl von $gesamt Komponenten '
                    'geprüft',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (darfBearbeiten)
                  FilledButton.icon(
                    onPressed: (!vollstaendig || _busy) ? null : _abschliessen,
                    icon: const Icon(Icons.task_alt),
                    label: const Text('Wartung abschließen'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: anlagen.isEmpty
                  ? const Center(
                      child: Text(
                        'Keine Anlagen in diesem Bereich.',
                        style: TextStyle(fontSize: 18),
                      ),
                    )
                  : ListView.separated(
                      itemCount: anlagen.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final anlage = anlagen[index];

                        return _AnlageKarte(
                          anlage: anlage,
                          geprueft: geprueft,
                          darfBearbeiten: darfBearbeiten && !_busy,
                          onPruefen: _pruefen,
                          onKomponenteHinzufuegen: _komponenteHinzufuegen,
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

class _AnlageKarte extends StatelessWidget {
  const _AnlageKarte({
    required this.anlage,
    required this.geprueft,
    required this.darfBearbeiten,
    required this.onPruefen,
    required this.onKomponenteHinzufuegen,
  });

  final Anlage anlage;
  final Set<String> geprueft;
  final bool darfBearbeiten;
  final void Function(AnlagenKomponente komponente) onPruefen;
  final void Function(Anlage anlage) onKomponenteHinzufuegen;

  bool _istGeprueft(AnlagenKomponente komponente) {
    final id = komponente.id;
    return id != null && geprueft.contains(id);
  }

  @override
  Widget build(BuildContext context) {
    final komponenten = anlage.komponenten;
    final anzahlGeprueft = komponenten.where(_istGeprueft).length;
    final alleGeprueft =
        komponenten.isNotEmpty && anzahlGeprueft >= komponenten.length;
    final status = anlage.gesamtStatusOderNull;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CircleAvatar(
          backgroundColor: alleGeprueft ? Colors.green : Colors.blueGrey,
          child: Icon(
            alleGeprueft ? Icons.check : Icons.precision_manufacturing,
            color: Colors.white,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                anlage.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
            if (status == null)
              const KeineKomponentenAnzeige()
            else
              StatusAnzeige(status: status),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            '${anlage.nummer} • ${anlage.typ} • '
            '$anzahlGeprueft/${komponenten.length} geprüft',
          ),
        ),
        children: [
          const Divider(height: 1),
          if (komponenten.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Keine Komponenten vorhanden.'),
              ),
            )
          else
            for (final komponente in komponenten)
              _KomponenteZeile(
                komponente: komponente,
                geprueft: _istGeprueft(komponente),
                darfBearbeiten: darfBearbeiten,
                onPruefen: () => onPruefen(komponente),
              ),
          if (darfBearbeiten)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => onKomponenteHinzufuegen(anlage),
                  icon: const Icon(Icons.add),
                  label: const Text('Komponente hinzufügen'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KomponenteZeile extends StatelessWidget {
  const _KomponenteZeile({
    required this.komponente,
    required this.geprueft,
    required this.darfBearbeiten,
    required this.onPruefen,
  });

  final AnlagenKomponente komponente;
  final bool geprueft;
  final bool darfBearbeiten;
  final VoidCallback onPruefen;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(
        geprueft ? Icons.check_circle : Icons.radio_button_unchecked,
        color: geprueft ? Colors.green : Colors.grey,
      ),
      title: Text('${komponente.name} • ${komponente.nummer}'),
      subtitle: Text('Stückzahl: ${komponente.stueckzahl}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusAnzeige(status: komponente.status),
          if (darfBearbeiten) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onPruefen,
              child: Text(geprueft ? 'Erneut prüfen' : 'Prüfen'),
            ),
          ],
        ],
      ),
    );
  }
}
