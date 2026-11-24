import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/status_farben.dart';
import '../core/format.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/komponenten_foto.dart';
import '../models/wartung.dart';
import '../models/wartungs_historie_eintrag.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../providers/wartung_pruefungen_provider.dart';
import '../providers/wartungen_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/komponente_dialog.dart';
import '../widgets/dialogs/komponente_status_dialog.dart';
import '../widgets/dialogs/text_eingabe_dialog.dart';
import '../widgets/foto_vorschau_dialog.dart';
import '../widgets/status_anzeige.dart';

/// Zeitpunkt eines Historieneintrags (Ereignis, sonst Erfassung).
DateTime? _zeitpunkt(WartungsHistorieEintrag eintrag) =>
    eintrag.ereignetAm ?? eintrag.erstelltAm;

class WartungDetailsScreen extends ConsumerStatefulWidget {
  const WartungDetailsScreen({super.key, required this.wartungId});

  final String wartungId;

  @override
  ConsumerState<WartungDetailsScreen> createState() =>
      _WartungDetailsScreenState();
}

class _WartungDetailsScreenState extends ConsumerState<WartungDetailsScreen> {
  final ImagePicker _fotoPicker = ImagePicker();

  bool _busy = false;

  void _fehlerZeigen(Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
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

  Future<void> _fotoHinzufuegen(AnlagenKomponente komponente) async {
    final komponentenId = komponente.id;
    if (komponentenId == null) return;

    final quelle = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Foto aufnehmen'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Aus Galerie auswählen'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (!mounted || quelle == null) return;

    try {
      final foto = await _fotoPicker.pickImage(
        source: quelle,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (!mounted || foto == null) return;

      final beschreibung = await _beschreibungErfassen();

      if (!mounted || beschreibung == null) return;

      await ref
          .read(kundenProvider.notifier)
          .fotoHinzufuegen(komponentenId, foto.path, beschreibung);
    } on PlatformException catch (fehler) {
      if (mounted) _fehlerZeigen(fehler.message ?? fehler.code);
    } catch (fehler) {
      if (mounted) _fehlerZeigen(fehler);
    }
  }

  Future<String?> _beschreibungErfassen() async {
    final ergebnis = await showDialog<String>(
      context: context,
      builder: (dialogContext) => const TextEingabeDialog(
        titel: 'Foto anhängen',
        label: 'Kurze Beschreibung',
        initialText: 'Defekt',
      ),
    );

    final text = ergebnis?.trim();
    if (text == null || text.isEmpty) return null;

    return text;
  }

  Future<void> _fotoOeffnen(
    AnlagenKomponente komponente,
    KomponentenFoto foto,
  ) async {
    final fotoId = foto.id;
    if (fotoId == null) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => FotoVorschauDialog(
        foto: foto,
        onBeschreibungAendern: (beschreibung) => ref
            .read(kundenProvider.notifier)
            .fotoBeschreibungAendern(fotoId, beschreibung),
        onLoeschen: () =>
            ref.read(kundenProvider.notifier).fotoLoeschen(fotoId),
      ),
    );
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
        backgroundColor: farbeErfolg,
      ),
    );
  }

  Map<String, WartungsHistorieEintrag> _letztePruefungen(
    List<WartungsHistorieEintrag> eintraege,
  ) {
    final ergebnis = <String, WartungsHistorieEintrag>{};

    for (final eintrag in eintraege) {
      final komponentenId = eintrag.komponenteId;
      if (komponentenId == null) continue;

      final vorhanden = ergebnis[komponentenId];
      final neu = _zeitpunkt(eintrag);
      final alt = vorhanden == null ? null : _zeitpunkt(vorhanden);

      if (vorhanden == null ||
          (neu != null && (alt == null || neu.isAfter(alt)))) {
        ergebnis[komponentenId] = eintrag;
      }
    }

    return ergebnis;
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
    final letztePruefung = _letztePruefungen(
      pruefungenAsync.value ?? const <WartungsHistorieEintrag>[],
    );
    final alleKomponenten = [
      for (final anlage in anlagen) ...anlage.komponenten,
    ];
    final gesamt = alleKomponenten.length;
    final geprueftAnzahl = alleKomponenten
        .where((k) => k.id != null && letztePruefung.containsKey(k.id))
        .length;
    final vollstaendig = gesamt == 0 || geprueftAnzahl >= gesamt;

    final istZugewiesen =
        benutzer != null &&
        (benutzer.istAdmin || benutzer.id == wartung.technikerId);
    final darfBearbeiten = istZugewiesen && !wartung.istAbgeschlossen;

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
                          letztePruefung: letztePruefung,
                          darfPruefen: darfBearbeiten && !_busy,
                          darfFotos: istZugewiesen && !_busy,
                          onPruefen: _pruefen,
                          onKomponenteHinzufuegen: _komponenteHinzufuegen,
                          onFotoHinzufuegen: _fotoHinzufuegen,
                          onFotoOeffnen: _fotoOeffnen,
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
    required this.letztePruefung,
    required this.darfPruefen,
    required this.darfFotos,
    required this.onPruefen,
    required this.onKomponenteHinzufuegen,
    required this.onFotoHinzufuegen,
    required this.onFotoOeffnen,
  });

  final Anlage anlage;
  final Map<String, WartungsHistorieEintrag> letztePruefung;
  final bool darfPruefen;
  final bool darfFotos;
  final void Function(AnlagenKomponente komponente) onPruefen;
  final void Function(Anlage anlage) onKomponenteHinzufuegen;
  final void Function(AnlagenKomponente komponente) onFotoHinzufuegen;
  final void Function(AnlagenKomponente komponente, KomponentenFoto foto)
  onFotoOeffnen;

  WartungsHistorieEintrag? _pruefung(AnlagenKomponente komponente) {
    final id = komponente.id;
    return id == null ? null : letztePruefung[id];
  }

  bool _istGeprueft(AnlagenKomponente komponente) =>
      _pruefung(komponente) != null;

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
          backgroundColor: alleGeprueft
              ? farbeErfolg
              : Theme.of(context).colorScheme.primary,
          child: Icon(
            alleGeprueft ? Icons.check : Icons.precision_manufacturing,
            color: Theme.of(context).colorScheme.onPrimary,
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
                pruefung: _pruefung(komponente),
                darfPruefen: darfPruefen,
                darfFotos: darfFotos,
                onPruefen: () => onPruefen(komponente),
                onFotoHinzufuegen: () => onFotoHinzufuegen(komponente),
                onFotoOeffnen: (foto) => onFotoOeffnen(komponente, foto),
              ),
          if (darfPruefen)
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
    required this.pruefung,
    required this.darfPruefen,
    required this.darfFotos,
    required this.onPruefen,
    required this.onFotoHinzufuegen,
    required this.onFotoOeffnen,
  });

  final AnlagenKomponente komponente;
  final WartungsHistorieEintrag? pruefung;
  final bool darfPruefen;
  final bool darfFotos;
  final VoidCallback onPruefen;
  final VoidCallback onFotoHinzufuegen;
  final void Function(KomponentenFoto foto) onFotoOeffnen;

  @override
  Widget build(BuildContext context) {
    final aktuell = pruefung;
    final geprueft = aktuell != null;
    final bemerkung = aktuell?.bemerkung.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          dense: true,
          leading: Icon(
            geprueft ? Icons.check_circle : Icons.radio_button_unchecked,
            color: geprueft
                ? farbeErfolg
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          title: Text('${komponente.name} • ${komponente.nummer}'),
          subtitle: Text('Stückzahl: ${komponente.stueckzahl}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              StatusAnzeige(status: komponente.status),
              if (darfPruefen) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onPruefen,
                  child: Text(geprueft ? 'Erneut prüfen' : 'Prüfen'),
                ),
              ],
            ],
          ),
        ),
        if (aktuell != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Geprüft am ${formatiereZeitpunkt(_zeitpunkt(aktuell))}'
                  ' · ${komponentenStatusLabel(aktuell.neuerStatus)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (bemerkung.isNotEmpty)
                  Text(
                    '„$bemerkung“',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
              ],
            ),
          ),
        if (komponente.fotos.isNotEmpty || darfFotos)
          Padding(
            padding: const EdgeInsets.fromLTRB(56, 0, 14, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final foto in komponente.fotos)
                  ActionChip(
                    avatar: const Icon(Icons.image_outlined, size: 18),
                    label: Text(
                      foto.beschreibung.isEmpty ? 'Foto' : foto.beschreibung,
                    ),
                    onPressed: () => onFotoOeffnen(foto),
                  ),
                if (darfFotos)
                  ActionChip(
                    avatar: const Icon(Icons.add_a_photo_outlined, size: 18),
                    label: const Text('Foto'),
                    onPressed: onFotoHinzufuegen,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
