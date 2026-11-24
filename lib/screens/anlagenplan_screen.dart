import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/komponenten_status.dart';
import '../providers/anlagenplan_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../services/api_client.dart';
import '../widgets/plan/plan_canvas.dart';
import 'anlage_details_screen.dart';
import 'anlagenplan_editor_screen.dart';

class AnlagenplanScreen extends ConsumerStatefulWidget {
  const AnlagenplanScreen({super.key, required this.bereichId});

  final String bereichId;

  @override
  ConsumerState<AnlagenplanScreen> createState() => _AnlagenplanScreenState();
}

class _AnlagenplanScreenState extends ConsumerState<AnlagenplanScreen> {
  bool _laedt = false;
  bool _rasterAnzeigen = false;

  Future<void> _aktualisieren() async {
    if (_laedt) return;

    setState(() => _laedt = true);
    final fehler = await ref
        .read(anlagenplanProvider(widget.bereichId).notifier)
        .aktualisieren();

    if (!mounted) return;
    setState(() => _laedt = false);
    _fehlerZeigen(fehler);
  }

  Future<void> _planAnlegen(String bereichName) async {
    if (_laedt) return;

    setState(() => _laedt = true);
    final fehler = await ref
        .read(anlagenplanProvider(widget.bereichId).notifier)
        .anlegen('$bereichName – Anlagenplan');

    if (!mounted) return;
    setState(() => _laedt = false);
    _fehlerZeigen(fehler);
  }

  void _fehlerZeigen(Object? fehler) {
    if (fehler == null) return;

    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(anlagenplanProvider(widget.bereichId));
    final kundenAsync = ref.watch(kundenProvider);
    final istAdmin = ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Anlagenplan'),
        actions: [
          if (istAdmin && planAsync.value != null)
            IconButton(
              tooltip: 'Plan bearbeiten',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AnlagenplanEditorScreen(bereichId: widget.bereichId),
                  ),
                );
              },
              icon: const Icon(Icons.edit_outlined),
            ),
          IconButton(
            tooltip: _rasterAnzeigen
                ? 'Raster ausblenden'
                : 'Raster einblenden',
            onPressed: () => setState(() => _rasterAnzeigen = !_rasterAnzeigen),
            icon: Icon(_rasterAnzeigen ? Icons.grid_on : Icons.grid_off),
          ),
          IconButton(
            tooltip: 'Plan neu laden',
            onPressed: _laedt ? null : _aktualisieren,
            icon: _laedt
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
        ],
      ),
      body: planAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (fehler, _) =>
            _PlanFehler(fehler: fehler, erneutVersuchen: _aktualisieren),
        data: (daten) {
          if (daten == null) {
            return kundenAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => _PlanFehler(
                fehler: fehler,
                erneutVersuchen: () =>
                    ref.read(kundenProvider.notifier).aktualisieren(),
              ),
              data: (kunden) {
                final eintrag = findeBereich(kunden, widget.bereichId);
                final bereichName = eintrag?.bereich.name ?? 'Dieser Bereich';

                return _KeinPlan(
                  bereichName: bereichName,
                  istAdmin: istAdmin,
                  onAnlegen: () => _planAnlegen(bereichName),
                );
              },
            );
          }

          return kundenAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (fehler, _) => _PlanFehler(
              fehler: fehler,
              erneutVersuchen: () =>
                  ref.read(kundenProvider.notifier).aktualisieren(),
            ),
            data: (kunden) {
              final eintrag = findeBereich(kunden, widget.bereichId);
              final anlagen = <String, Anlage>{};

              for (final anlage in eintrag?.bereich.anlagen ?? const []) {
                final id = anlage.id;
                if (id != null) anlagen[id] = anlage;
              }

              return _PlanInhalt(
                daten: daten,
                bereichName: eintrag?.bereich.name ?? 'Bereich',
                anlagen: anlagen,
                rasterAnzeigen: _rasterAnzeigen,
                onAnlageOeffnen: (anlage) {
                  final anlagenId = anlage.id;
                  if (anlagenId == null) return;

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          AnlageDetailsScreen(anlagenId: anlagenId),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _PlanInhalt extends StatelessWidget {
  const _PlanInhalt({
    required this.daten,
    required this.bereichName,
    required this.anlagen,
    required this.rasterAnzeigen,
    required this.onAnlageOeffnen,
  });

  final AnlagenplanDaten daten;
  final String bereichName;
  final Map<String, Anlage> anlagen;
  final bool rasterAnzeigen;
  final void Function(Anlage anlage) onAnlageOeffnen;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bereichName,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${daten.plan.name} • A3 quer • '
                      '${daten.elemente.length} Element(e)',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              const _Legende(),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4,
              boundaryMargin: const EdgeInsets.all(80),
              child: PlanCanvas(
                plan: daten.plan,
                elemente: daten.elemente,
                anlagen: anlagen,
                rasterAnzeigen: rasterAnzeigen,
                onAnlageOeffnen: onAnlageOeffnen,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Legende extends StatelessWidget {
  const _Legende();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        _LegendenPunkt(
          farbe: statusFarbe(KomponentenStatus.inOrdnung),
          text: 'In Ordnung',
        ),
        _LegendenPunkt(
          farbe: statusFarbe(KomponentenStatus.inBeobachtung),
          text: 'Beobachtung',
        ),
        _LegendenPunkt(
          farbe: statusFarbe(KomponentenStatus.nichtInOrdnung),
          text: 'Störung',
        ),
        _LegendenPunkt(
          farbe: Theme.of(context).colorScheme.onSurfaceVariant,
          text: 'Entwurf / ohne Status',
        ),
      ],
    );
  }
}

class _LegendenPunkt extends StatelessWidget {
  const _LegendenPunkt({required this.farbe, required this.text});

  final Color farbe;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: farbe.withValues(alpha: 0.2),
            border: Border.all(color: farbe, width: 2),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class _KeinPlan extends StatelessWidget {
  const _KeinPlan({
    required this.bereichName,
    required this.istAdmin,
    required this.onAnlegen,
  });

  final String bereichName;
  final bool istAdmin;
  final VoidCallback onAnlegen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.map_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Noch kein Anlagenplan für $bereichName',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Der Plan ist die A3-Grundfläche, auf der später mehrere '
                'Anlagen angeordnet werden.',
                textAlign: TextAlign.center,
              ),
              if (istAdmin) ...[
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onAnlegen,
                  icon: const Icon(Icons.add),
                  label: const Text('Plan anlegen'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanFehler extends StatelessWidget {
  const _PlanFehler({required this.fehler, required this.erneutVersuchen});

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
