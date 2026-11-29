import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/firmendaten.dart';
import '../providers/auth_provider.dart';
import '../providers/firmen_logo_provider.dart';
import '../providers/firmendaten_provider.dart';
import '../providers/qr_einstellungen_provider.dart';
import '../providers/server_provider.dart';
import '../providers/theme_provider.dart';
import '../services/api_client.dart';

class EinstellungenScreen extends ConsumerWidget {
  const EinstellungenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final modus = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    final serverUrl = ref.watch(serverUrlProvider).value ?? apiBasisUrl;
    final istAdmin = ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false;
    final firmaAsync = ref.watch(firmendatenProvider);
    final qrBasis = ref.watch(qrBasisUrlProvider).value ?? qrBasisUrlStandard;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Einstellungen',
            style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Darstellung, Firmendaten und App-Informationen',
            style: TextStyle(fontSize: 16, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 28),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Darstellung',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Hell, dunkel oder wie das Gerät',
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 16),
                        SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              icon: Icon(Icons.brightness_auto),
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              icon: Icon(Icons.light_mode_outlined),
                              label: Text('Hell'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              icon: Icon(Icons.dark_mode_outlined),
                              label: Text('Dunkel'),
                            ),
                          ],
                          selected: {modus},
                          onSelectionChanged: (auswahl) => ref
                              .read(themeModeProvider.notifier)
                              .setze(auswahl.first),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                firmaAsync.when(
                  data: (daten) =>
                      _FirmendatenKarte(daten: daten, darfBearbeiten: istAdmin),
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (fehler, _) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Firmendaten konnten nicht geladen werden: '
                        '$fehler',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _QrKarte(basisUrl: qrBasis, darfBearbeiten: istAdmin),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'App-Info',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              Icons.dns_outlined,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Server-Adresse',
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                  Text(serverUrl),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QrKarte extends ConsumerStatefulWidget {
  const _QrKarte({required this.basisUrl, required this.darfBearbeiten});

  final String basisUrl;
  final bool darfBearbeiten;

  @override
  ConsumerState<_QrKarte> createState() => _QrKarteState();
}

class _QrKarteState extends ConsumerState<_QrKarte> {
  late final TextEditingController _basis;
  bool _speichert = false;

  @override
  void initState() {
    super.initState();
    _basis = TextEditingController(text: widget.basisUrl);
  }

  @override
  void dispose() {
    _basis.dispose();
    super.dispose();
  }

  Future<void> _speichern() async {
    setState(() => _speichert = true);

    final fehler = await ref
        .read(qrBasisUrlProvider.notifier)
        .speichern(_basis.text);

    if (!mounted) return;

    setState(() => _speichert = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          fehler == null
              ? 'QR-Basis-URL gespeichert.'
              : 'Speichern fehlgeschlagen: $fehler',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'QR-Code',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Basis-URL für Anlagen-QR-Codes (pro Gerät gespeichert)',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _basis,
              enabled: widget.darfBearbeiten,
              decoration: const InputDecoration(
                labelText: 'Basis-URL',
                hintText: 'z. B. https://wartung.firma.de',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Beispiel-Link: ${widget.basisUrl}/anlage/<Anlagen-ID>',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            if (widget.darfBearbeiten)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _speichert ? null : _speichern,
                  icon: _speichert
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('Speichern'),
                ),
              )
            else
              Text(
                'Nur Administratoren dürfen die QR-Basis-URL ändern.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
          ],
        ),
      ),
    );
  }
}

class _FirmendatenKarte extends ConsumerStatefulWidget {
  const _FirmendatenKarte({required this.daten, required this.darfBearbeiten});

  final Firmendaten daten;
  final bool darfBearbeiten;

  @override
  ConsumerState<_FirmendatenKarte> createState() => _FirmendatenKarteState();
}

class _FirmendatenKarteState extends ConsumerState<_FirmendatenKarte> {
  final ImagePicker _picker = ImagePicker();

  late final TextEditingController _name;
  late final TextEditingController _adresse;
  late final TextEditingController _telefon;
  late final TextEditingController _email;
  late final TextEditingController _webseite;
  String? _logoPfad;
  bool _speichert = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.daten.name);
    _adresse = TextEditingController(text: widget.daten.adresse);
    _telefon = TextEditingController(text: widget.daten.telefon);
    _email = TextEditingController(text: widget.daten.email);
    _webseite = TextEditingController(text: widget.daten.webseite);
    _logoPfad = widget.daten.logoPfad;
  }

  @override
  void dispose() {
    _name.dispose();
    _adresse.dispose();
    _telefon.dispose();
    _email.dispose();
    _webseite.dispose();
    super.dispose();
  }

  Future<void> _logoWaehlen() async {
    final quelle = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Logo fotografieren'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Logo aus Galerie'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (!mounted || quelle == null) return;

    try {
      final bild = await _picker.pickImage(
        source: quelle,
        imageQuality: 90,
        maxWidth: 1200,
      );

      if (!mounted || bild == null) return;

      final pfad = await ref
          .read(firmenLogoServiceProvider)
          .speichere(bild.path);

      final alter = _logoPfad;
      if (alter != null && alter != pfad) {
        await ref.read(firmenLogoServiceProvider).entferne(alter);
      }

      if (mounted) setState(() => _logoPfad = pfad);
    } on PlatformException catch (fehler) {
      if (mounted) _fehler(fehler.message ?? fehler.code);
    } catch (fehler) {
      if (mounted) _fehler('Logo konnte nicht geladen werden: $fehler');
    }
  }

  Future<void> _logoEntfernen() async {
    await ref.read(firmenLogoServiceProvider).entferne(_logoPfad);
    if (mounted) setState(() => _logoPfad = null);
  }

  void _fehler(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _speichern() async {
    setState(() => _speichert = true);

    final fehler = await ref
        .read(firmendatenProvider.notifier)
        .speichern(
          Firmendaten(
            name: _name.text.trim(),
            adresse: _adresse.text.trim(),
            telefon: _telefon.text.trim(),
            email: _email.text.trim(),
            webseite: _webseite.text.trim(),
            logoPfad: _logoPfad,
          ),
        );

    if (!mounted) return;
    setState(() => _speichert = false);

    if (fehler != null) {
      _fehler('Speichern fehlgeschlagen: $fehler');
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Firmendaten gespeichert.')));
  }

  Widget _eingabe(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        enabled: widget.darfBearbeiten,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final logo = _logoPfad;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Firmendaten',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              widget.darfBearbeiten
                  ? 'Erscheinen im Bericht/PDF'
                  : 'Nur durch Administratoren bearbeitbar',
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 140,
                  height: 90,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: logo == null
                      ? Icon(
                          Icons.image_outlined,
                          color: scheme.onSurfaceVariant,
                        )
                      : Image.file(
                          File(logo),
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.broken_image_outlined,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                ),
                const SizedBox(width: 16),
                if (widget.darfBearbeiten)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _logoWaehlen,
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                          label: const Text('Logo wählen'),
                        ),
                        if (logo != null)
                          TextButton.icon(
                            onPressed: _logoEntfernen,
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Logo entfernen'),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _eingabe(_name, 'Firmenname'),
            _eingabe(_adresse, 'Adresse'),
            _eingabe(_telefon, 'Telefon'),
            _eingabe(_email, 'E-Mail'),
            _eingabe(_webseite, 'Website'),
            if (widget.darfBearbeiten)
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: _speichert ? null : _speichern,
                  icon: _speichert
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: const Text('Speichern'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
