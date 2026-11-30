import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/anlagentyp.dart';
import '../../models/komponenten_vorlage.dart';
import '../../providers/komponentenvorlagen_provider.dart';
import '../../providers/plan_symbole_provider.dart';

class AnlagentypDialog extends ConsumerStatefulWidget {
  const AnlagentypDialog({super.key, this.anlagentyp});

  final Anlagentyp? anlagentyp;

  @override
  ConsumerState<AnlagentypDialog> createState() => _AnlagentypDialogState();
}

class _Zeile {
  _Zeile({
    String name = '',
    String stueckzahl = '1',
    Map<String, dynamic> eigenschaften = const {},
  }) : nameController = TextEditingController(text: name),
       stueckzahlController = TextEditingController(text: stueckzahl),
       eigenschaften = Map.of(eigenschaften);

  final TextEditingController nameController;
  final TextEditingController stueckzahlController;

  /// Aus einer Komponentenvorlage übernommene Felder (nur Info, nicht
  /// bearbeitbar).
  final Map<String, dynamic> eigenschaften;

  void dispose() {
    nameController.dispose();
    stueckzahlController.dispose();
  }
}

class _AnlagentypDialogState extends ConsumerState<AnlagentypDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _beschreibungController;
  late final List<_Zeile> _zeilen;
  String _vorlageId = '';
  bool _ausVorlagen = false;

  @override
  void initState() {
    super.initState();

    final typ = widget.anlagentyp;

    _nameController = TextEditingController(text: typ?.name ?? '');
    _beschreibungController = TextEditingController(
      text: typ?.beschreibung ?? '',
    );
    _vorlageId = typ?.vorlageId ?? '';
    _zeilen = [
      for (final komponente
          in typ?.komponenten ?? const <AnlagentypKomponente>[])
        _Zeile(
          name: komponente.name,
          stueckzahl: komponente.stueckzahl.toString(),
          eigenschaften: komponente.eigenschaften,
        ),
    ];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _beschreibungController.dispose();
    for (final zeile in _zeilen) {
      zeile.dispose();
    }
    super.dispose();
  }

  void _fehler(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _speichern() {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _fehler('Bitte einen Namen für den Anlagentyp eingeben.');
      return;
    }

    final komponenten = <AnlagentypKomponente>[];

    for (final zeile in _zeilen) {
      final komponentenName = zeile.nameController.text.trim();
      if (komponentenName.isEmpty) continue;

      final anzahl = int.tryParse(zeile.stueckzahlController.text.trim()) ?? 1;

      komponenten.add(
        AnlagentypKomponente(
          name: komponentenName,
          stueckzahl: anzahl < 1 ? 1 : anzahl,
          eigenschaften: zeile.eigenschaften,
        ),
      );
    }

    Navigator.of(context).pop(
      Anlagentyp(
        id: widget.anlagentyp?.id,
        revision: widget.anlagentyp?.revision ?? 1,
        name: name,
        beschreibung: _beschreibungController.text.trim(),
        vorlageId: _vorlageId.isEmpty ? null : _vorlageId,
        komponenten: komponenten,
      ),
    );
  }

  /// Fügt eine Standardkomponente mit Name und Stückzahl 1 hinzu. Die Felder
  /// der Vorlage werden als Info-Eigenschaften (Musterwerte) übernommen.
  void _vorlageUebernehmen(KomponentenVorlage vorlage) {
    setState(() {
      _zeilen.add(
        _Zeile(
          name: vorlage.name,
          stueckzahl: '1',
          eigenschaften: {
            for (final feld in vorlage.felder) feld.name: feld.muster,
          },
        ),
      );
    });
  }

  Widget _vorlagenAuswahl() {
    final vorlagen =
        ref.watch(komponentenvorlagenProvider).value ??
        const <KomponentenVorlage>[];

    if (vorlagen.isEmpty) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 8),
        child: Text('Keine Komponentenvorlagen vorhanden.'),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Autocomplete<KomponentenVorlage>(
        displayStringForOption: (vorlage) => vorlage.name,
        optionsBuilder: (wert) {
          final suche = wert.text.toLowerCase().trim();
          if (suche.isEmpty) return vorlagen;
          return vorlagen.where(
            (vorlage) => vorlage.name.toLowerCase().contains(suche),
          );
        },
        onSelected: _vorlageUebernehmen,
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            decoration: const InputDecoration(
              labelText: 'Vorlage suchen',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => onSubmitted(),
          );
        },
      ),
    );
  }

  Widget _eingabe(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final symboleAsync = ref.watch(planSymboleProvider);

    return AlertDialog(
      title: Text(
        widget.anlagentyp == null
            ? 'Neuen Anlagentyp anlegen'
            : 'Anlagentyp bearbeiten',
      ),
      content: SizedBox(
        width: 580,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _eingabe(_nameController, 'Name (z. B. Rollenbahn)'),
              _eingabe(_beschreibungController, 'Beschreibung (optional)'),
              symboleAsync.when(
                data: (symbole) => DropdownButtonFormField<String>(
                  initialValue: _vorlageId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Anlagenvorlage (optional)',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Keine Vorlage'),
                    ),
                    for (final symbol in symbole)
                      if (symbol.id != null)
                        DropdownMenuItem(
                          value: symbol.id!,
                          child: Text(
                            symbol.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                  ],
                  onChanged: (wert) => setState(() => _vorlageId = wert ?? ''),
                ),
                loading: () => const SizedBox(
                  height: 56,
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const SizedBox(height: 56),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Standardkomponenten',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => setState(() => _zeilen.add(_Zeile())),
                    icon: const Icon(Icons.add),
                    label: const Text('Komponente'),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        setState(() => _ausVorlagen = !_ausVorlagen),
                    icon: const Icon(Icons.bookmarks_outlined),
                    label: const Text('Aus Vorlagen wählen'),
                  ),
                ],
              ),
              if (_ausVorlagen) _vorlagenAuswahl(),
              for (var i = 0; i < _zeilen.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _zeilen[i].nameController,
                              decoration: const InputDecoration(
                                labelText: 'Name',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 110,
                            child: TextField(
                              controller: _zeilen[i].stueckzahlController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Stückzahl',
                                isDense: true,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Komponente entfernen',
                            onPressed: () =>
                                setState(() => _zeilen.removeAt(i).dispose()),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                      if (_zeilen[i].eigenschaften.isNotEmpty)
                        _eigenschaftenInfo(_zeilen[i].eigenschaften),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(onPressed: _speichern, child: const Text('Speichern')),
      ],
    );
  }

  /// Zeigt die aus einer Vorlage übernommenen Felder schreibgeschützt an.
  Widget _eigenschaftenInfo(Map<String, dynamic> eigenschaften) {
    final farbe = Theme.of(context).colorScheme.onSurfaceVariant;

    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, size: 14, color: farbe),
              const SizedBox(width: 4),
              Text(
                'Eigenschaften aus Vorlage (nur Info)',
                style: TextStyle(fontSize: 11, color: farbe),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final eintrag in eigenschaften.entries)
                Chip(
                  label: Text('${eintrag.key}: ${eintrag.value}'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  side: BorderSide(color: farbe.withValues(alpha: 0.4)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
