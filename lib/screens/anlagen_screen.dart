import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/bereich.dart';
import '../models/kunde.dart';
import '../providers/kunden_provider.dart';
import '../widgets/status_anzeige.dart';
import 'anlage_details_screen.dart';
import 'qr_scanner_screen.dart';

/// Ein Suchtreffer: Anlage samt zugehörigem Kunden und Bereich.
typedef AnlagenTreffer = ({Kunde kunde, Bereich bereich, Anlage anlage});

class AnlagenScreen extends ConsumerStatefulWidget {
  const AnlagenScreen({super.key});

  @override
  ConsumerState<AnlagenScreen> createState() => _AnlagenScreenState();
}

class _AnlagenScreenState extends ConsumerState<AnlagenScreen> {
  final TextEditingController _nummerController = TextEditingController();
  String? _kundenId;

  @override
  void dispose() {
    _nummerController.dispose();
    super.dispose();
  }

  void _zuruecksetzen() {
    setState(() {
      _kundenId = null;
      _nummerController.clear();
    });
  }

  List<AnlagenTreffer> _treffer(List<Kunde> kunden) {
    final kundenId = _kundenId;
    if (kundenId == null) return const [];

    final text = _nummerController.text.toLowerCase().trim();
    final treffer = <AnlagenTreffer>[];

    for (final kunde in kunden) {
      if (kunde.id != kundenId) continue;

      for (final bereich in kunde.bereiche) {
        for (final anlage in bereich.anlagen) {
          if (text.isNotEmpty &&
              !anlage.nummer.toLowerCase().contains(text) &&
              !anlage.name.toLowerCase().contains(text)) {
            continue;
          }

          treffer.add((kunde: kunde, bereich: bereich, anlage: anlage));
        }
      }
    }

    return treffer;
  }

  void _anlageOeffnen(String anlagenId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AnlageDetailsScreen(anlagenId: anlagenId),
      ),
    );
  }

  Future<void> _qrScannen() async {
    final id = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (context) => const QrScannerScreen()),
    );

    if (!mounted || id == null) return;

    final kunden = ref.read(kundenProvider).value ?? const <Kunde>[];

    if (findeAnlage(kunden, id) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keine passende Anlage gefunden.')),
      );
      return;
    }

    _anlageOeffnen(id);
  }

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Anlagensuche',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('Anlagen nach Kunde und Anlagennummer finden'),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _qrScannen,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('QR-Code scannen'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 300,
                child: kundenAsync.when(
                  data: (kunden) => DropdownButtonFormField<String>(
                    key: ValueKey(_kundenId ?? 'leer'),
                    initialValue: _kundenId,
                    isExpanded: true,
                    hint: const Text('Kunde auswählen'),
                    decoration: const InputDecoration(
                      labelText: 'Kunde',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      for (final kunde in kunden)
                        if (kunde.id != null)
                          DropdownMenuItem(
                            value: kunde.id!,
                            child: Text(
                              '${kunde.name} (${kunde.nummer})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                    ],
                    onChanged: (wert) => setState(() => _kundenId = wert),
                  ),
                  loading: () => const SizedBox(
                    height: 56,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const SizedBox(height: 56),
                ),
              ),
              SizedBox(
                width: 340,
                child: TextField(
                  controller: _nummerController,
                  enabled: _kundenId != null,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Anlagennummer oder -name',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: _nummerController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Eingabe löschen',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _nummerController.clear();
                              setState(() {});
                            },
                          ),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _zuruecksetzen,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Zurücksetzen'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: kundenAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => _Fehler(
                fehler: fehler,
                erneutVersuchen: () =>
                    ref.read(kundenProvider.notifier).aktualisieren(),
              ),
              data: (kunden) {
                if (_kundenId == null) {
                  return const Center(
                    child: Text(
                      'Bitte einen Kunden auswählen.',
                      style: TextStyle(fontSize: 18),
                    ),
                  );
                }

                return _TrefferListe(
                  treffer: _treffer(kunden),
                  onOeffnen: _anlageOeffnen,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TrefferListe extends StatelessWidget {
  const _TrefferListe({required this.treffer, required this.onOeffnen});

  final List<AnlagenTreffer> treffer;
  final void Function(String anlagenId) onOeffnen;

  @override
  Widget build(BuildContext context) {
    if (treffer.isEmpty) {
      return const Center(
        child: Text('Keine Anlagen gefunden.', style: TextStyle(fontSize: 18)),
      );
    }

    return ListView.separated(
      itemCount: treffer.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) =>
          _AnlageKarte(treffer: treffer[index], onOeffnen: onOeffnen),
    );
  }
}

class _AnlageKarte extends StatelessWidget {
  const _AnlageKarte({required this.treffer, required this.onOeffnen});

  final AnlagenTreffer treffer;
  final void Function(String anlagenId) onOeffnen;

  @override
  Widget build(BuildContext context) {
    final anlage = treffer.anlage;
    final status = anlage.gesamtStatusOderNull;
    final anlagenId = anlage.id;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: const CircleAvatar(child: Icon(Icons.precision_manufacturing)),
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
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${anlage.nummer} • ${anlage.typ}'),
              const SizedBox(height: 2),
              Text(
                '${treffer.kunde.name} • ${treffer.bereich.name}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        children: [
          const Divider(height: 1),
          if (anlage.komponenten.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Keine Komponenten vorhanden.'),
              ),
            )
          else
            for (final komponente in anlage.komponenten)
              ListTile(
                dense: true,
                leading: const Icon(Icons.settings, size: 20),
                title: Text('${komponente.name} • ${komponente.nummer}'),
                subtitle: Text('Stückzahl: ${komponente.stueckzahl}'),
                trailing: StatusAnzeige(status: komponente.status),
              ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: anlagenId == null
                    ? null
                    : () => onOeffnen(anlagenId),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Anlage öffnen'),
              ),
            ),
          ),
        ],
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
          const Icon(Icons.cloud_off, size: 48, color: farbeGefahr),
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
