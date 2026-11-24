import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../models/kunde.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/kunde_dialog.dart';
import 'kunden_details_screen.dart';

class KundenScreen extends ConsumerStatefulWidget {
  const KundenScreen({super.key});

  @override
  ConsumerState<KundenScreen> createState() => _KundenScreenState();
}

class _KundenScreenState extends ConsumerState<KundenScreen> {
  final _sucheController = TextEditingController();

  @override
  void dispose() {
    _sucheController.dispose();
    super.dispose();
  }

  void _fehlerZeigen(Object fehler) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          fehler is ApiException
              ? fehler.message
              : 'Aktion fehlgeschlagen: $fehler',
        ),
        backgroundColor: farbeGefahr,
      ),
    );
  }

  Future<void> _kundeHinzufuegen() async {
    final neuerKunde = await showDialog<Kunde>(
      context: context,
      builder: (context) => const KundeDialog(),
    );

    if (!mounted || neuerKunde == null) return;

    try {
      await ref.read(kundenProvider.notifier).kundeHinzufuegen(neuerKunde);
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _kundeBearbeiten(Kunde kunde) async {
    final kundenId = kunde.id;

    if (kundenId == null) {
      _fehlerZeigen(const ApiException(0, 'Kunde hat keine Server-ID'));
      return;
    }

    final geaenderterKunde = await showDialog<Kunde>(
      context: context,
      builder: (context) => KundeDialog(kunde: kunde),
    );

    if (!mounted || geaenderterKunde == null) return;

    try {
      await ref
          .read(kundenProvider.notifier)
          .kundeBearbeiten(kundenId, geaenderterKunde);
    } catch (fehler) {
      _fehlerZeigen(fehler);
    }
  }

  void _kundeOeffnen(String kundenId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => KundenDetailsScreen(kundenId: kundenId),
      ),
    );
  }

  List<Kunde> _gefilterteKunden(List<Kunde> kunden) {
    final suchtext = _sucheController.text.toLowerCase().trim();

    return [
      for (final kunde in kunden)
        if (kunde.name.toLowerCase().contains(suchtext) ||
            kunde.nummer.toLowerCase().contains(suchtext))
          kunde,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final kundenAsync = ref.watch(kundenProvider);
    final istAdmin = ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false;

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
                      'Kundenverwaltung',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text('Alle Kunden und Kontaktdaten verwalten'),
                  ],
                ),
              ),
              if (istAdmin)
                FilledButton.icon(
                  onPressed: _kundeHinzufuegen,
                  icon: const Icon(Icons.add),
                  label: const Text('Kunde hinzufügen'),
                ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 450,
            child: TextField(
              controller: _sucheController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Kunde oder Kundennummer suchen ...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: kundenAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => _KundenFehler(
                fehler: fehler,
                erneutVersuchen: () =>
                    ref.read(kundenProvider.notifier).aktualisieren(),
              ),
              data: (kunden) => _KundenListe(
                liste: _gefilterteKunden(kunden),
                istAdmin: istAdmin,
                onOeffnen: _kundeOeffnen,
                onBearbeiten: _kundeBearbeiten,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KundenListe extends StatelessWidget {
  const _KundenListe({
    required this.liste,
    required this.istAdmin,
    required this.onOeffnen,
    required this.onBearbeiten,
  });

  final List<Kunde> liste;
  final bool istAdmin;
  final void Function(String kundenId) onOeffnen;
  final void Function(Kunde kunde) onBearbeiten;

  @override
  Widget build(BuildContext context) {
    if (liste.isEmpty) {
      return const Center(
        child: Text('Keine Kunden gefunden.', style: TextStyle(fontSize: 18)),
      );
    }

    return ListView.separated(
      itemCount: liste.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, listenIndex) {
        final kunde = liste[listenIndex];
        final kundenId = kunde.id;

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: const CircleAvatar(
              radius: 26,
              child: Icon(Icons.business),
            ),
            title: Text(
              kunde.name,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            subtitle: Text('${kunde.nummer}  •  ${kunde.adresse}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (istAdmin)
                  IconButton(
                    tooltip: 'Kunde bearbeiten',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: kundenId == null
                        ? null
                        : () => onBearbeiten(kunde),
                  ),
                const Icon(Icons.arrow_forward_ios),
              ],
            ),
            onTap: kundenId == null ? null : () => onOeffnen(kundenId),
          ),
        );
      },
    );
  }
}

class _KundenFehler extends StatelessWidget {
  const _KundenFehler({required this.fehler, required this.erneutVersuchen});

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
