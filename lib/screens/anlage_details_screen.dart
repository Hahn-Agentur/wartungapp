import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../core/status_farben.dart';
import '../core/qr/qr_link.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/anlagen_komponente.dart';
import '../models/benutzer.dart';
import '../models/firmendaten.dart';
import '../models/komponenten_foto.dart';
import '../providers/auth_provider.dart';
import '../providers/firmendaten_provider.dart';
import '../providers/kunden_provider.dart';
import '../providers/qr_einstellungen_provider.dart';
import '../providers/wartungshistorie_provider.dart';
import '../services/anlagen_foto_service.dart';
import '../services/api_client.dart';
import '../services/komponenten_foto_service.dart';
import '../widgets/detail_zeile.dart';
import '../widgets/dialogs/komponente_dialog.dart';
import '../widgets/dialogs/komponente_status_dialog.dart';
import '../widgets/dialogs/qr_anzeige_dialog.dart';
import '../widgets/dialogs/qr_label_dialog.dart';
import '../widgets/dialogs/text_eingabe_dialog.dart';
import '../widgets/foto_vorschau_dialog.dart';
import '../widgets/status_anzeige.dart';
import '../widgets/wartungshistorie_bereich.dart';

class AnlageDetailsScreen extends ConsumerStatefulWidget {
  const AnlageDetailsScreen({super.key, required this.anlagenId});

  final String anlagenId;

  @override
  ConsumerState<AnlageDetailsScreen> createState() =>
      _AnlageDetailsScreenState();
}

class _AnlageDetailsScreenState extends ConsumerState<AnlageDetailsScreen> {
  final ImagePicker _fotoPicker = ImagePicker();

  void _fehlerZeigen(Object fehler) {
    if (!mounted) return;

    final nachricht = switch (fehler) {
      ApiException() => fehler.message,
      AnlagenFotoException() => fehler.message,
      KomponentenFotoException() => fehler.message,
      _ => 'Aktion fehlgeschlagen: $fehler',
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
    );
  }

  // ----------------------------------------------------------
  // FOTO (lokale Anzeige; Upload folgt mit der Fotodokumentation)
  // ----------------------------------------------------------

  Future<void> _fotoAuswaehlen(ImageSource quelle) async {
    try {
      final foto = await _fotoPicker.pickImage(
        source: quelle,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (!mounted || foto == null) return;

      await ref
          .read(kundenProvider.notifier)
          .anlageFotoUebernehmen(widget.anlagenId, foto.path);
    } on PlatformException catch (fehler) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Foto konnte nicht geladen werden: ${fehler.message ?? fehler.code}',
          ),
        ),
      );
    } on Exception catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _fotoEntfernen() async {
    try {
      await ref
          .read(kundenProvider.notifier)
          .anlageFotoEntfernen(widget.anlagenId);
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _fotoMenueOeffnen() async {
    final anlage = _aktuelleAnlage();
    if (anlage == null) return;

    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Foto aufnehmen'),
              onTap: () {
                Navigator.pop(sheetContext);
                _fotoAuswaehlen(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Aus Galerie auswählen'),
              onTap: () {
                Navigator.pop(sheetContext);
                _fotoAuswaehlen(ImageSource.gallery);
              },
            ),
            if (anlage.fotoPfad != null)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: farbeGefahr),
                title: const Text('Foto entfernen'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _fotoEntfernen();
                },
              ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // KOMPONENTEN
  // ----------------------------------------------------------

  Future<void> _komponenteHinzufuegen() async {
    final neueKomponente = await showDialog<AnlagenKomponente>(
      context: context,
      builder: (context) => const KomponenteDialog(),
    );

    if (!mounted || neueKomponente == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .komponenteHinzufuegen(widget.anlagenId, neueKomponente);
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _komponenteBearbeiten(AnlagenKomponente komponente) async {
    final komponentenId = komponente.id;

    if (komponentenId == null) {
      _fehlerZeigen(const ApiException(0, 'Komponente hat keine Server-ID'));
      return;
    }

    final geaenderteKomponente = await showDialog<AnlagenKomponente>(
      context: context,
      builder: (context) => KomponenteDialog(komponente: komponente),
    );

    if (!mounted || geaenderteKomponente == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .komponenteBearbeiten(komponentenId, geaenderteKomponente);
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _komponenteStatusAendern(AnlagenKomponente komponente) async {
    final komponentenId = komponente.id;

    if (komponentenId == null) {
      _fehlerZeigen(const ApiException(0, 'Komponente hat keine Server-ID'));
      return;
    }

    final wechsel = await showDialog<KomponentenStatusWechsel>(
      context: context,
      builder: (context) => KomponenteStatusDialog(komponente: komponente),
    );

    if (!mounted || wechsel == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .komponenteStatusAendern(
            komponentenId,
            wechsel.status,
            wechsel.bemerkung,
          );

      ref.invalidate(wartungshistorieProvider(widget.anlagenId));
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _komponenteLoeschen(AnlagenKomponente komponente) async {
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Komponente löschen?'),
        content: Text('Möchtest du "${komponente.name}" wirklich löschen?'),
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

    if (!mounted || bestaetigt != true) return;

    final komponentenId = komponente.id;

    if (komponentenId == null) {
      _fehlerZeigen(const ApiException(0, 'Komponente hat keine Server-ID'));
      return;
    }

    try {
      await ref.read(kundenProvider.notifier).komponenteLoeschen(komponentenId);
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _fotoHinzufuegen(AnlagenKomponente komponente) async {
    final komponentenId = komponente.id;

    if (komponentenId == null) {
      _fehlerZeigen(const ApiException(0, 'Komponente hat keine Server-ID'));
      return;
    }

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
      if (!mounted) return;
      _fehlerZeigen(fehler.message ?? fehler.code);
    } catch (fehler) {
      _fehlerZeigen(fehler);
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

  // ----------------------------------------------------------
  // HILFSMETHODEN
  // ----------------------------------------------------------

  Anlage? _aktuelleAnlage() {
    final kunden = ref.read(kundenProvider).value;

    if (kunden == null) return null;

    return findeAnlage(kunden, widget.anlagenId)?.anlage;
  }

  Widget _fotoPlatzhalter() {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.add_a_photo_outlined,
          size: 42,
          color: scheme.onSurfaceVariant,
        ),
        const SizedBox(height: 10),
        const Text(
          'Anlagenfoto hinzufügen',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 5),
        Text(
          'Kamera oder Galerie',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _anlagenFoto(Anlage anlage) {
    final fotoPfad = anlage.fotoPfad;
    final scheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTap: _fotoMenueOeffnen,
      child: Container(
        height: 190,
        width: double.infinity,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: fotoPfad == null
            ? _fotoPlatzhalter()
            : ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: Image.file(
                  File(fotoPfad),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _fotoPlatzhalter(),
                ),
              ),
      ),
    );
  }

  // ----------------------------------------------------------
  // OBERFLÄCHE
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);
    final benutzer = ref.watch(aktuellerBenutzerProvider);
    final qrBasisUrl =
        ref.watch(qrBasisUrlProvider).value ?? qrBasisUrlStandard;
    final firma = ref.watch(firmendatenProvider).value ?? const Firmendaten();
    final istAdmin = benutzer?.istAdmin ?? false;
    final istTechniker = benutzer?.rolle == BenutzerRolle.techniker;
    final darfBearbeiten = istAdmin || istTechniker;
    final benutzerId = benutzer?.id;

    return kundenAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(child: Center(child: CircularProgressIndicator())),
      ),
      error: (fehler, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Fehler: $fehler')),
      ),
      data: (kunden) {
        final eintrag = findeAnlage(kunden, widget.anlagenId);

        if (eintrag == null) {
          return const Scaffold(
            body: SafeArea(
              child: Center(child: Text('Anlage nicht gefunden.')),
            ),
          );
        }

        return _Inhalt(
          anlage: eintrag.anlage,
          qrBasisUrl: qrBasisUrl,
          firma: firma,
          darfBearbeiten: darfBearbeiten,
          darfLoeschen: (komponente) =>
              istAdmin ||
              (istTechniker && komponente.erstelltVon == benutzerId),
          anlagenFoto: _anlagenFoto,
          komponenteHinzufuegen: _komponenteHinzufuegen,
          komponenteBearbeiten: _komponenteBearbeiten,
          komponenteStatusAendern: _komponenteStatusAendern,
          komponenteLoeschen: _komponenteLoeschen,
          komponenteFotoHinzufuegen: _fotoHinzufuegen,
          komponenteFotoOeffnen: _fotoOeffnen,
        );
      },
    );
  }
}

class _Inhalt extends StatelessWidget {
  const _Inhalt({
    required this.anlage,
    required this.qrBasisUrl,
    required this.firma,
    required this.darfBearbeiten,
    required this.darfLoeschen,
    required this.anlagenFoto,
    required this.komponenteHinzufuegen,
    required this.komponenteBearbeiten,
    required this.komponenteStatusAendern,
    required this.komponenteLoeschen,
    required this.komponenteFotoHinzufuegen,
    required this.komponenteFotoOeffnen,
  });

  final Anlage anlage;
  final bool darfBearbeiten;
  final bool Function(AnlagenKomponente komponente) darfLoeschen;
  final Widget Function(Anlage anlage) anlagenFoto;
  final String qrBasisUrl;
  final Firmendaten firma;
  final VoidCallback komponenteHinzufuegen;
  final void Function(AnlagenKomponente komponente) komponenteBearbeiten;
  final void Function(AnlagenKomponente komponente) komponenteStatusAendern;
  final void Function(AnlagenKomponente komponente) komponenteLoeschen;
  final void Function(AnlagenKomponente komponente) komponenteFotoHinzufuegen;
  final void Function(AnlagenKomponente komponente, KomponentenFoto foto)
  komponenteFotoOeffnen;

  void _qrCodeAnzeigen(BuildContext context) {
    final id = anlage.id;

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR-Code nicht möglich: Anlage ohne ID.')),
      );
      return;
    }

    final link = anlagenQrLink(basisUrl: qrBasisUrl, anlagenId: id);

    showDialog<void>(
      context: context,
      builder: (context) => QrAnzeigeDialog(
        titel: anlage.name,
        untertitel: anlage.nummer,
        link: link,
        onEtikettDrucken: () => _etikettDrucken(context, link),
      ),
    );
  }

  void _etikettDrucken(BuildContext context, String link) {
    showDialog<void>(
      context: context,
      builder: (context) => QrLabelDialog(
        firma: firma,
        anlagenNummer: anlage.nummer,
        anlagenName: anlage.name,
        qrLink: link,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(anlage.name),
        actions: [
          IconButton(
            tooltip: 'QR-Code',
            icon: const Icon(Icons.qr_code_2),
            onPressed: () => _qrCodeAnzeigen(context),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    anlage.name,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                FilledButton.tonalIcon(
                  onPressed: () => _qrCodeAnzeigen(context),
                  icon: const Icon(Icons.qr_code_2),
                  label: const Text('QR-Code anzeigen'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DetailZeile(
                            titel: 'Anlagennummer',
                            wert: anlage.nummer,
                          ),
                          DetailZeile(titel: 'Anlagentyp', wert: anlage.typ),
                          DetailZeile(
                            titel: 'Beschreibung',
                            wert: anlage.beschreibung,
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const SizedBox(
                                width: 170,
                                child: Text(
                                  'Anlagenstatus',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              if (anlage.komponenten.isEmpty)
                                const KeineKomponentenAnzeige()
                              else
                                StatusAnzeige(status: anlage.gesamtStatus),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(flex: 1, child: anlagenFoto(anlage)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (anlage.id != null)
              WartungshistorieBereich(
                anlagenId: anlage.id!,
                anlageName: anlage.name,
              ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Anlagenkomponenten (${anlage.komponenten.length})',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (darfBearbeiten)
                  FilledButton.icon(
                    onPressed: komponenteHinzufuegen,
                    icon: const Icon(Icons.add),
                    label: const Text('Komponente hinzufügen'),
                  ),
              ],
            ),
            const SizedBox(height: 15),
            Expanded(
              child: anlage.komponenten.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.settings_outlined,
                            size: 55,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Noch keine Komponenten vorhanden',
                            style: TextStyle(fontSize: 18),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: anlage.komponenten.length,
                      itemBuilder: (context, index) {
                        final komponente = anlage.komponenten[index];

                        return Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                contentPadding: const EdgeInsets.all(14),
                                leading: const CircleAvatar(
                                  child: Icon(Icons.settings),
                                ),
                                title: Text(
                                  komponente.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 17,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('Nr.: ${komponente.nummer}'),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Stückzahl: ${komponente.stueckzahl}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                      ),
                                      if (komponente
                                          .eigenschaften
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            for (final eintrag
                                                in komponente
                                                    .eigenschaften
                                                    .entries)
                                              Chip(
                                                label: Text(
                                                  '${eintrag.key}: '
                                                  '${eintrag.value}',
                                                ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    StatusAnzeige(status: komponente.status),
                                    if (darfBearbeiten ||
                                        darfLoeschen(komponente)) ...[
                                      const SizedBox(width: 25),
                                      PopupMenuButton<String>(
                                        onSelected: (aktion) {
                                          if (aktion == 'status') {
                                            komponenteStatusAendern(komponente);
                                          } else if (aktion == 'bearbeiten') {
                                            komponenteBearbeiten(komponente);
                                          } else if (aktion == 'loeschen') {
                                            komponenteLoeschen(komponente);
                                          } else if (aktion == 'foto') {
                                            komponenteFotoHinzufuegen(
                                              komponente,
                                            );
                                          }
                                        },
                                        itemBuilder: (context) => [
                                          const PopupMenuItem(
                                            value: 'status',
                                            child: Text('Status ändern'),
                                          ),
                                          const PopupMenuItem(
                                            value: 'bearbeiten',
                                            child: Text('Bearbeiten'),
                                          ),
                                          const PopupMenuItem(
                                            value: 'foto',
                                            child: Text('Foto anhängen'),
                                          ),
                                          if (darfLoeschen(komponente))
                                            const PopupMenuItem(
                                              value: 'loeschen',
                                              child: Text('Löschen'),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              if (komponente.fotos.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    0,
                                    14,
                                    12,
                                  ),
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final foto in komponente.fotos)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.image_outlined,
                                            size: 18,
                                          ),
                                          label: Text(
                                            foto.beschreibung.isEmpty
                                                ? 'Foto'
                                                : foto.beschreibung,
                                          ),
                                          onPressed: () =>
                                              komponenteFotoOeffnen(
                                                komponente,
                                                foto,
                                              ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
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
