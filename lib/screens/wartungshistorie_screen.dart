import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../providers/wartungshistorie_provider.dart';
import '../widgets/wartungshistorie_kachel.dart';

class WartungshistorieScreen extends ConsumerStatefulWidget {
  const WartungshistorieScreen({
    super.key,
    required this.anlagenId,
    required this.anlageName,
  });

  final String anlagenId;
  final String anlageName;

  @override
  ConsumerState<WartungshistorieScreen> createState() =>
      _WartungshistorieScreenState();
}

class _WartungshistorieScreenState
    extends ConsumerState<WartungshistorieScreen> {
  String? _komponentenFilter;

  @override
  Widget build(BuildContext context) {
    final historieAsync = ref.watch(wartungshistorieProvider(widget.anlagenId));

    return Scaffold(
      appBar: AppBar(title: Text('Historie – ${widget.anlageName}')),
      body: historieAsync.when(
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
                    .read(wartungshistorieProvider(widget.anlagenId).notifier)
                    .aktualisieren(),
                icon: const Icon(Icons.refresh),
                label: const Text('Erneut versuchen'),
              ),
            ],
          ),
        ),
        data: (eintraege) {
          final komponenten = <String, String>{
            for (final eintrag in eintraege)
              if (eintrag.komponenteId != null)
                eintrag.komponenteId!:
                    '${eintrag.komponenteNummer} – ${eintrag.komponenteName}',
          };

          final gefiltert = _komponentenFilter == null
              ? eintraege
              : [
                  for (final eintrag in eintraege)
                    if (eintrag.komponenteId == _komponentenFilter) eintrag,
                ];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Komponente',
                          border: OutlineInputBorder(),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _komponentenFilter ?? '',
                            isExpanded: true,
                            items: [
                              const DropdownMenuItem(
                                value: '',
                                child: Text('Alle Komponenten'),
                              ),
                              for (final eintrag in komponenten.entries)
                                DropdownMenuItem(
                                  value: eintrag.key,
                                  child: Text(eintrag.value),
                                ),
                            ],
                            onChanged: (wert) => setState(() {
                              _komponentenFilter = wert == null || wert.isEmpty
                                  ? null
                                  : wert;
                            }),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text('${gefiltert.length} Einträge'),
                  ],
                ),
              ),
              Expanded(
                child: gefiltert.isEmpty
                    ? const Center(child: Text('Keine Einträge gefunden.'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                        itemCount: gefiltert.length,
                        itemBuilder: (context, index) =>
                            WartungshistorieKachel(eintrag: gefiltert[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
