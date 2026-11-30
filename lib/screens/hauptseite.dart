import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/status_farben.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/statistik_provider.dart';
import '../providers/sync_konflikte_provider.dart';
import '../providers/sync_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/sync_konflikte_dialog.dart';
import 'anlagen_screen.dart';
import 'berichte_screen.dart';
import 'benutzer_screen.dart';
import 'dashboard_screen.dart';
import 'einstellungen_screen.dart';
import 'kunden_screen.dart';
import 'vorlagen_uebersicht_screen.dart';
import 'wartungen_screen.dart';

class Hauptseite extends ConsumerWidget {
  const Hauptseite({super.key});

  static const _tabs = <_Tab>[
    _Tab(
      titel: 'Dashboard',
      symbol: Icons.dashboard,
      id: HauptTab.dashboard,
      seite: DashboardScreen(),
    ),
    _Tab(
      titel: 'Kunden',
      symbol: Icons.business,
      id: HauptTab.kunden,
      seite: KundenScreen(),
    ),
    _Tab(
      titel: 'Anlagen',
      symbol: Icons.precision_manufacturing,
      id: HauptTab.anlagen,
      seite: AnlagenScreen(),
    ),
    _Tab(
      titel: 'Wartungen',
      symbol: Icons.build,
      id: HauptTab.wartungen,
      seite: WartungenScreen(),
    ),
    _Tab(
      titel: 'Berichte',
      symbol: Icons.assessment,
      id: HauptTab.berichte,
      seite: BerichteScreen(),
    ),
    _Tab(
      titel: 'Vorlagen',
      symbol: Icons.dashboard_customize,
      id: HauptTab.vorlagen,
      seite: VorlagenUebersichtScreen(),
      nurAdmin: true,
    ),
    _Tab(
      titel: 'Benutzer',
      symbol: Icons.manage_accounts,
      id: HauptTab.benutzer,
      seite: BenutzerScreen(),
      nurAdmin: true,
    ),
    _Tab(
      titel: 'Einstellungen',
      symbol: Icons.settings,
      id: HauptTab.einstellungen,
      seite: EinstellungenScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final istAdmin = ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false;
    final tabs = [
      for (final tab in _tabs)
        if (!tab.nurAdmin || istAdmin) tab,
    ];
    final ausgewaehlt = ref.watch(hauptTabProvider);
    final index = tabs.indexWhere((tab) => tab.id == ausgewaehlt);
    // Falls der Tab für die Rolle unsichtbar ist (z. B. Admin-Tab beim
    // Techniker), auf das Dashboard zurückfallen.
    final sicherIndex = index >= 0 ? index : 0;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: sicherIndex,
              onDestinationSelected: (neuerIndex) => ref
                  .read(hauptTabProvider.notifier)
                  .setze(tabs[neuerIndex].id),
              labelType: NavigationRailLabelType.all,
              minWidth: 90,
              destinations: [
                for (final tab in tabs)
                  NavigationRailDestination(
                    icon: Icon(tab.symbol),
                    label: Text(tab.titel),
                  ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  const _Kopfzeile(),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      // IndexedStack erhält den State aller Seiten beim
                      // Tab-Wechsel (z. B. neu angelegte Kunden).
                      child: IndexedStack(
                        index: sicherIndex,
                        children: [for (final tab in tabs) tab.seite],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab {
  const _Tab({
    required this.titel,
    required this.symbol,
    required this.id,
    required this.seite,
    this.nurAdmin = false,
  });

  final String titel;
  final IconData symbol;
  final HauptTab id;
  final Widget seite;
  final bool nurAdmin;
}

class _Kopfzeile extends ConsumerStatefulWidget {
  const _Kopfzeile();

  @override
  ConsumerState<_Kopfzeile> createState() => _KopfzeileState();
}

class _KopfzeileState extends ConsumerState<_Kopfzeile> {
  bool _laedt = false;

  Future<void> _aktualisieren() async {
    if (_laedt) return;

    setState(() => _laedt = true);
    final fehler = await ref.read(kundenProvider.notifier).aktualisieren();
    ref.invalidate(statistikProvider);
    ref.invalidate(syncKonflikteProvider);
    await ref.read(syncStatusProvider.notifier).aktualisieren();

    if (!mounted) return;
    setState(() => _laedt = false);

    if (fehler == null) return;

    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktualisieren fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: farbeGefahr),
    );
  }

  Future<void> _abmelden() async {
    final bestaetigt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Abmelden?'),
        content: const Text('Möchtest du dich wirklich abmelden?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Abmelden'),
          ),
        ],
      ),
    );

    if (bestaetigt != true) return;

    await ref.read(authProvider.notifier).abmelden();
  }

  @override
  Widget build(BuildContext context) {
    final benutzer = ref.watch(aktuellerBenutzerProvider);
    final syncStand = ref.watch(syncStatusProvider).value;
    final ausstehend = syncStand?.ausstehend ?? 0;
    final offline = syncStand?.offline ?? false;
    final konflikte = ref.watch(syncKonflikteProvider).value?.length ?? 0;

    return Container(
      height: 75,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      color: Theme.of(context).colorScheme.surface,
      child: Row(
        children: [
          const Text(
            'WARTUNGSMANAGEMENT',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const Spacer(),
          if (konflikte > 0)
            IconButton(
              tooltip: '$konflikte Sync-Konflikt(e)',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const SyncKonflikteDialog(),
              ),
              icon: Badge.count(
                count: konflikte,
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange,
                ),
              ),
            ),
          Badge.count(
            count: ausstehend,
            isLabelVisible: ausstehend > 0,
            child: IconButton(
              tooltip: offline
                  ? 'Offline – ausstehende Änderungen werden nachgereicht'
                  : 'Daten neu laden',
              onPressed: _laedt ? null : _aktualisieren,
              icon: _laedt
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(offline ? Icons.cloud_off : Icons.sync),
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.account_circle, size: 32),
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                benutzer?.name ?? 'Unbekannt',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                benutzer?.rolle.label ?? '',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          IconButton(
            tooltip: 'Abmelden',
            onPressed: _abmelden,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
    );
  }
}
