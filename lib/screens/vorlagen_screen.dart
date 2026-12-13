import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../models/plan_symbol.dart';
import '../providers/plan_symbole_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/vorlage_dialog.dart';
import '../widgets/plan/plan_symbol_painter.dart';

/// Sentinel für „Alle Kategorien" im Filter.
const _alleKategorien = '__alle__';

class VorlagenScreen extends ConsumerStatefulWidget {
  const VorlagenScreen({super.key});

  @override
  ConsumerState<VorlagenScreen> createState() => _VorlagenScreenState();
}

class _VorlagenScreenState extends ConsumerState<VorlagenScreen> {
  String _kategorie = _alleKategorien;

  void _fehlerZeigen(BuildContext context, Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
    );
  }

  void _zuruecksetzen() {
    setState(() => _kategorie = _alleKategorien);
  }

  Future<void> _anzeigen(
    BuildContext context,
    PlanSymbol? vorlage, {
    bool kopie = false,
  }) async {
    final ergebnis = await showDialog<PlanSymbol>(
      context: context,
      builder: (context) => VorlageDialog(vorlage: vorlage, kopie: kopie),
    );

    if (!context.mounted || ergebnis == null) return;

    final fehler = await ref
        .read(planSymboleProvider.notifier)
        .speichern(ergebnis);

    if (!context.mounted || fehler != null) {
      if (context.mounted && fehler != null) _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vorlage gespeichert.'),
        backgroundColor: farbeErfolg,
      ),
    );
  }

  Future<void> _loeschen(BuildContext context, PlanSymbol vorlage) async {
    final vorlagenId = vorlage.id;

    if (vorlagenId == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vorlage löschen?'),
        content: Text(
          'Möchtest du "${vorlage.name}" wirklich löschen?\n\n'
          'Bereits platzierte Elemente behalten ihre Skizze.',
        ),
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
        .read(planSymboleProvider.notifier)
        .loeschen(vorlagenId);

    if (!context.mounted) return;

    if (fehler != null) {
      _fehlerZeigen(context, fehler);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Vorlage gelöscht.'),
        backgroundColor: farbeErfolg,
      ),
    );
  }

  List<String> _kategorien(List<PlanSymbol> symbole) {
    final menge = {for (final vorlage in symbole) vorlage.kategorie};
    return menge.toList()..sort();
  }

  List<PlanSymbol> _gefiltert(List<PlanSymbol> symbole) {
    if (_kategorie == _alleKategorien) return symbole;

    return [
      for (final vorlage in symbole)
        if (vorlage.kategorie == _kategorie) vorlage,
    ];
  }

  Widget _filterzeile(List<PlanSymbol> symbole) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 300,
          child: DropdownButtonFormField<String>(
            key: ValueKey('kategorie-$_kategorie'),
            initialValue: _kategorie,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Kategorie',
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(
                value: _alleKategorien,
                child: Text('Alle Kategorien'),
              ),
              for (final kategorie in _kategorien(symbole))
                DropdownMenuItem(value: kategorie, child: Text(kategorie)),
            ],
            onChanged: (wert) {
              if (wert == null) return;
              setState(() => _kategorie = wert);
            },
          ),
        ),
        OutlinedButton.icon(
          onPressed: _kategorie == _alleKategorien ? null : _zuruecksetzen,
          icon: const Icon(Icons.filter_alt_off_outlined),
          label: const Text('Zurücksetzen'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final symboleAsync = ref.watch(planSymboleProvider);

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
                      'Anlagenvorlagen',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Globale Vorlagen und Anlagentypen für Pläne verwalten',
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _anzeigen(context, null),
                icon: const Icon(Icons.add),
                label: const Text('Vorlage hinzufügen'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Expanded(
            child: symboleAsync.when(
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
                          .read(planSymboleProvider.notifier)
                          .aktualisieren(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Erneut versuchen'),
                    ),
                  ],
                ),
              ),
              data: (symbole) {
                if (symbole.isEmpty) {
                  return const Center(
                    child: Text(
                      'Noch keine Vorlagen vorhanden.',
                      style: TextStyle(fontSize: 18),
                    ),
                  );
                }

                final gefiltert = _gefiltert(symbole);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _filterzeile(symbole),
                    const SizedBox(height: 16),
                    Expanded(
                      child: gefiltert.isEmpty
                          ? const Center(
                              child: Text(
                                'Keine Vorlagen in dieser Kategorie.',
                                style: TextStyle(fontSize: 18),
                              ),
                            )
                          : ListView.separated(
                              itemCount: gefiltert.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final vorlage = gefiltert[index];

                                return Card(
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.all(14),
                                    leading: SizedBox(
                                      width: 76,
                                      height: 50,
                                      child: CustomPaint(
                                        painter: PlanSymbolPainter(
                                          geometrie: vorlage.geometrie,
                                          farbe: Colors.blueGrey,
                                        ),
                                      ),
                                    ),
                                    title: Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            vorlage.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                            ),
                                          ),
                                        ),
                                        if (vorlage.schluessel == null) ...[
                                          const SizedBox(width: 8),
                                          const Tooltip(
                                            message:
                                                'Ohne technischen Schlüssel – '
                                                'erscheint nicht im Plan-Editor.',
                                            child: Icon(
                                              Icons.warning_amber_rounded,
                                              size: 18,
                                              color: farbeWarnung,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    subtitle: Text(
                                      '${vorlage.kategorie} • '
                                      '${vorlage.empfohlenerAnlagentyp ?? 'kein Anlagentyp'} • '
                                      '${vorlage.standardBreite.toStringAsFixed(0)} × '
                                      '${vorlage.standardHoehe.toStringAsFixed(0)}',
                                    ),
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (aktion) {
                                        switch (aktion) {
                                          case 'bearbeiten':
                                            _anzeigen(context, vorlage);
                                          case 'duplizieren':
                                            _anzeigen(
                                              context,
                                              PlanSymbol(
                                                name: '${vorlage.name} (Kopie)',
                                                kategorie: vorlage.kategorie,
                                                geometrie: vorlage.geometrie,
                                                standardBreite:
                                                    vorlage.standardBreite,
                                                standardHoehe:
                                                    vorlage.standardHoehe,
                                                empfohlenerAnlagentyp: vorlage
                                                    .empfohlenerAnlagentyp,
                                                version: vorlage.version,
                                              ),
                                              kopie: true,
                                            );
                                          case 'loeschen':
                                            _loeschen(context, vorlage);
                                        }
                                      },
                                      itemBuilder: (context) => const [
                                        PopupMenuItem(
                                          value: 'bearbeiten',
                                          child: Text('Bearbeiten'),
                                        ),
                                        PopupMenuItem(
                                          value: 'duplizieren',
                                          child: Text('Duplizieren'),
                                        ),
                                        PopupMenuItem(
                                          value: 'loeschen',
                                          child: Text('Löschen'),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
