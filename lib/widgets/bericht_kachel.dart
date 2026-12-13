import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/status_farben.dart';
import '../models/bericht.dart';
import '../providers/bericht_provider.dart';
import '../screens/bericht_screen.dart';

/// Kachel für einen erstellten Bericht in Listenansichten.
///
/// Öffnet den Bericht zur Ansicht und erlaubt das Löschen (mit Rückfrage).
class BerichtKachel extends ConsumerWidget {
  const BerichtKachel({super.key, required this.bericht});

  final Bericht bericht;

  void _anschauen(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => BerichtScreen(bericht: bericht)),
    );
  }

  Future<void> _loeschen(BuildContext context, WidgetRef ref) async {
    final id = bericht.id;
    if (id == null) return;

    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bericht löschen?'),
        content: Text(
          'Möchtest du den Bericht "${bericht.kundeName} - '
          '${bericht.bereichName}" wirklich löschen?',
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

    final fehler = await ref.read(berichteProvider.notifier).loeschen(id);

    if (!context.mounted || fehler == null) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$fehler'), backgroundColor: farbeGefahr),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: const CircleAvatar(child: Icon(Icons.description)),
        title: Text(
          '${bericht.kundeName} - ${bericht.bereichName}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Erstellt am ${formatiereZeitpunkt(bericht.erstelltAm)}'),
            Text('Zeitraum: ${zeitraumText(bericht)}'),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton.icon(
              onPressed: () => _anschauen(context),
              icon: const Icon(Icons.visibility),
              label: const Text('Anschauen'),
            ),
            IconButton(
              tooltip: 'Bericht löschen',
              onPressed: () => _loeschen(context, ref),
              icon: const Icon(Icons.delete_outline, color: farbeGefahr),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zeitraum eines Berichts als Datum (ohne Uhrzeit).
String zeitraumText(Bericht bericht) {
  final von = bericht.zeitraumVon;
  final bis = bericht.zeitraumBis;

  if (von == null && bis == null) return 'Gesamter Zeitraum';
  if (von != null && bis != null) {
    return '${formatiereDatum(von)} – ${formatiereDatum(bis)}';
  }
  if (von != null) return 'ab ${formatiereDatum(von)}';

  return 'bis ${formatiereDatum(bis)}';
}
