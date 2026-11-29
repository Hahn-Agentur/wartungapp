import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/orientation.dart';
import '../core/plan/plan_transforms.dart';
import '../core/plan/plan_werkzeuge.dart';
import '../core/stammdaten_lookup.dart';
import '../models/anlage.dart';
import '../models/anlagenplan.dart';
import '../models/plan_element.dart';
import '../models/plan_symbol.dart';
import '../providers/anlagenplan_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/kunden_provider.dart';
import '../providers/plan_editor_provider.dart';
import '../providers/plan_symbole_provider.dart';
import '../services/api_client.dart';
import '../widgets/plan/plan_editor_canvas.dart';
import '../widgets/plan/plan_symbol_painter.dart';
import '../widgets/status_anzeige.dart';
import 'anlage_details_screen.dart';

class AnlagenplanEditorScreen extends ConsumerStatefulWidget {
  const AnlagenplanEditorScreen({super.key, required this.bereichId});

  final String bereichId;

  @override
  ConsumerState<AnlagenplanEditorScreen> createState() =>
      _AnlagenplanEditorScreenState();
}

class _AnlagenplanEditorScreenState
    extends ConsumerState<AnlagenplanEditorScreen> {
  Anlagenplan? _plan;
  List<PlanElement> _original = const [];
  List<PlanElement> _elemente = const [];
  final List<List<PlanElement>> _undo = [];
  final List<List<PlanElement>> _redo = [];

  String? _ausgewaehlt;
  PlanSymbol? _gewaehlteVorlage;
  bool _pfeilWerkzeug = false;
  List<PlanElement>? _dragVorher;

  bool _laedt = true;
  bool _speichert = false;
  bool _rasterAnzeigen = true;
  bool _ausrichtenAn = true;
  bool _verlassenErlaubt = false;
  Object? _ladeFehler;

  @override
  void initState() {
    super.initState();
    // Anlagenplan nur im Querformat bearbeiten (D2).
    unawaited(AppOrientation.erzwingeQuerformat());
    WidgetsBinding.instance.addPostFrameCallback((_) => _laden());
  }

  @override
  void dispose() {
    // Beim Verlassen die freie Drehung wiederherstellen.
    unawaited(AppOrientation.stelleStandardWiederHer());
    super.dispose();
  }

  bool get _schmutzig => !_listenGleich(_elemente, _original);

  Future<void> _laden() async {
    if (!mounted) return;

    setState(() {
      _laedt = true;
      _ladeFehler = null;
    });

    try {
      final daten = await ref.read(
        anlagenplanProvider(widget.bereichId).future,
      );

      if (!mounted) return;

      if (daten == null) {
        setState(() {
          _laedt = false;
          _ladeFehler = const FormatException(
            'Für diesen Bereich existiert noch kein Anlagenplan.',
          );
        });
        return;
      }

      setState(() {
        _plan = daten.plan;
        _original = [...daten.elemente];
        _elemente = [...daten.elemente];
        _undo.clear();
        _redo.clear();
        _ausgewaehlt = null;
        _gewaehlteVorlage = null;
        _laedt = false;
      });
    } catch (fehler) {
      if (!mounted) return;

      setState(() {
        _laedt = false;
        _ladeFehler = fehler;
      });
    }
  }

  void _flaecheTipp(Offset position) {
    if (_pfeilWerkzeug) {
      _pfeilHinzufuegen(position);
      return;
    }

    if (_gewaehlteVorlage == null) {
      setState(() => _ausgewaehlt = null);
      return;
    }

    _elementHinzufuegen(position);
  }

  void _pfeilHinzufuegen(Offset position) {
    final plan = _plan;
    if (plan == null || plan.id == null) return;

    final breite = planPfeilBreite.clamp(10.0, plan.breite).toDouble();
    final hoehe = planPfeilHoehe.clamp(10.0, plan.hoehe).toDouble();
    final maxX = (plan.breite - breite).clamp(0.0, plan.breite).toDouble();
    final maxY = (plan.hoehe - hoehe).clamp(0.0, plan.hoehe).toDouble();
    final x = (position.dx - breite / 2).clamp(0.0, maxX).toDouble();
    final y = (position.dy - hoehe / 2).clamp(0.0, maxY).toDouble();

    final neuesElement = PlanElement(
      lokalId: const Uuid().v4(),
      planId: plan.id,
      geometrie: planPfeilGeometrie,
      x: x,
      y: y,
      breite: breite,
      hoehe: hoehe,
      zIndex: _naechsterZIndex(),
      eigenschaften: const {'art': planPfeilArt},
    );

    _aendereMitUndo(() {
      _elemente = [..._elemente, neuesElement];
      _ausgewaehlt = neuesElement.lokalId;
      _pfeilWerkzeug = false;
    });
  }

  void _elementHinzufuegen(Offset position) {
    final plan = _plan;
    final vorlage = _gewaehlteVorlage;

    if (plan == null || plan.id == null || vorlage == null) return;

    final breite = vorlage.standardBreite.clamp(10.0, plan.breite).toDouble();
    final hoehe = vorlage.standardHoehe.clamp(10.0, plan.hoehe).toDouble();
    final maxX = (plan.breite - breite).clamp(0.0, plan.breite).toDouble();
    final maxY = (plan.hoehe - hoehe).clamp(0.0, plan.hoehe).toDouble();
    final x = (position.dx - breite / 2).clamp(0.0, maxX).toDouble();
    final y = (position.dy - hoehe / 2).clamp(0.0, maxY).toDouble();

    final neuesElement = PlanElement(
      lokalId: const Uuid().v4(),
      planId: plan.id,
      symbolId: vorlage.id,
      geometrie: vorlage.geometrie,
      x: x,
      y: y,
      breite: breite,
      hoehe: hoehe,
      zIndex: _naechsterZIndex(),
    );

    _aendereMitUndo(() {
      _elemente = [..._elemente, neuesElement];
      _ausgewaehlt = neuesElement.lokalId;
      _gewaehlteVorlage = null;
      _pfeilWerkzeug = false;
    });
  }

  int _naechsterZIndex() {
    var max = 0;

    for (final element in _elemente) {
      if (element.zIndex > max) max = element.zIndex;
    }

    return max + 1;
  }

  void _elementAuswaehlen(String lokalId) {
    setState(() {
      _ausgewaehlt = lokalId;
      _gewaehlteVorlage = null;
    });
  }

  void _dragStarten(String lokalId) {
    _dragVorher = [..._elemente];
    setState(() => _ausgewaehlt = lokalId);
  }

  void _elementVerschoben(String lokalId, double x, double y) {
    final vorher = _dragVorher;
    _dragVorher = null;

    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (index < 0) return;

    final element = _elemente[index];
    if (element.x == x && element.y == y) return;

    setState(() {
      _elemente = [..._elemente]..[index] = element.copyWith(x: x, y: y);

      if (vorher != null) {
        _undo.add(vorher);
        if (_undo.length > 50) _undo.removeAt(0);
        _redo.clear();
      }
    });
  }

  void _drehen(String lokalId, double grad) {
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (index < 0) return;

    final gedreht = drehen(_elemente[index], grad);

    _aendereMitUndo(() {
      _elemente = [..._elemente]..[index] = gedreht;
    });
  }

  void _skalieren(String lokalId, double faktor) {
    final plan = _plan;
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (plan == null || index < 0) return;

    final skaliert = skalieren(_elemente[index], faktor, plan);

    _aendereMitUndo(() {
      _elemente = [..._elemente]..[index] = skaliert;
    });
  }

  void _groesseAendern(String lokalId, double breite, double hoehe) {
    final plan = _plan;
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (plan == null || index < 0) return;

    final geaendert = groesseAendern(
      _elemente[index],
      breite: breite,
      hoehe: hoehe,
      plan: plan,
    );

    _aendereMitUndo(() {
      _elemente = [..._elemente]..[index] = geaendert;
    });
  }

  void _bezeichnungAendern(String lokalId, String text) {
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (index < 0) return;

    final aktualisiert = _elemente[index].copyWith(bezeichnung: text);

    _aendereMitUndo(() {
      _elemente = [..._elemente]..[index] = aktualisiert;
    });
  }

  void _umkehrenAendern(String lokalId, bool umgekehrt) {
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (index < 0) return;

    final element = _elemente[index];
    final aktualisiert = element.copyWith(
      eigenschaften: {...element.eigenschaften, 'umgekehrt': umgekehrt},
    );

    _aendereMitUndo(() {
      _elemente = [..._elemente]..[index] = aktualisiert;
    });
  }

  void _kopieren(String lokalId) {
    final plan = _plan;
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (plan == null || index < 0) return;

    final kopie = kopieren(
      _elemente[index],
      neueLokalId: const Uuid().v4(),
      plan: plan,
    ).copyWith(zIndex: _naechsterZIndex());

    _aendereMitUndo(() {
      _elemente = [..._elemente, kopie];
      _ausgewaehlt = kopie.lokalId;
    });
  }

  void _aendereMitUndo(VoidCallback aktion) {
    final vorher = [..._elemente];

    setState(() {
      aktion();
      _undo.add(vorher);
      if (_undo.length > 50) _undo.removeAt(0);
      _redo.clear();
    });
  }

  void _rueckgaengig() {
    if (_undo.isEmpty) return;

    setState(() {
      _redo.add([..._elemente]);
      _elemente = _undo.removeLast();
      _ausgewaehlt = null;
    });
  }

  void _wiederholen() {
    if (_redo.isEmpty) return;

    setState(() {
      _undo.add([..._elemente]);
      _elemente = _redo.removeLast();
      _ausgewaehlt = null;
    });
  }

  void _verknuepfen(String lokalId, String? anlagenId) {
    final index = _elemente.indexWhere((element) => element.lokalId == lokalId);
    if (index < 0) return;

    final aktualisiert = _elemente[index].mitAnlagenId(anlagenId);

    _aendereMitUndo(() {
      _elemente = [..._elemente]..[index] = aktualisiert;
    });
  }

  void _elementLoeschen(String lokalId) {
    _aendereMitUndo(() {
      _elemente = [
        for (final element in _elemente)
          if (element.lokalId != lokalId) element,
      ];
      _ausgewaehlt = null;
    });
  }

  Future<void> _speichern() async {
    final plan = _plan;

    if (plan?.id == null || _speichert) return;

    setState(() => _speichert = true);

    try {
      final ergebnis = await ref
          .read(planEditorServiceProvider)
          .speichern(
            planId: plan!.id!,
            original: _original,
            aktuell: _elemente,
          );

      if (!mounted) return;

      setState(() {
        _elemente = ergebnis.elemente;
        _original = ergebnis.original;
        _speichert = false;

        if (ergebnis.erfolgreich) {
          _undo.clear();
          _redo.clear();
          _ausgewaehlt = null;
        }
      });

      ref.invalidate(anlagenplanProvider(widget.bereichId));

      if (!mounted) return;

      if (ergebnis.konflikte.isNotEmpty) {
        await _konflikteZeigen(ergebnis.konflikte);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Plan gespeichert.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (fehler) {
      if (!mounted) return;

      setState(() => _speichert = false);
      _fehlerZeigen(fehler);
    }
  }

  Future<void> _konflikteZeigen(List<String> konflikte) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Speichern mit Konflikten'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final konflikt in konflikte)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('• $konflikt'),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _fehlerZeigen(Object fehler) {
    final nachricht = fehler is ApiException
        ? fehler.message
        : 'Aktion fehlgeschlagen: $fehler';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(nachricht), backgroundColor: Colors.red),
    );
  }

  Future<void> _verlassenPruefen() async {
    if (_speichert) return;

    if (!_schmutzig) {
      Navigator.of(context).pop();
      return;
    }

    final verlassen = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ungespeicherte Änderungen'),
        content: const Text(
          'Möchtest du die Änderungen verwerfen und den Editor verlassen?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Weiter bearbeiten'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Verwerfen'),
          ),
        ],
      ),
    );

    if (verlassen == true && mounted) {
      setState(() => _verlassenErlaubt = true);
      Navigator.of(context).pop();
    }
  }

  bool _listenGleich(List<PlanElement> a, List<PlanElement> b) {
    if (a.length != b.length) return false;

    final bProLokalId = {for (final element in b) element.lokalId: element};

    for (final element in a) {
      final other = bProLokalId[element.lokalId];
      if (other == null || !_elementGleich(element, other)) return false;
    }

    return true;
  }

  bool _elementGleich(PlanElement a, PlanElement b) {
    return a.anlagenId == b.anlagenId &&
        a.symbolId == b.symbolId &&
        a.komponentenId == b.komponentenId &&
        a.x == b.x &&
        a.y == b.y &&
        a.breite == b.breite &&
        a.hoehe == b.hoehe &&
        a.rotation == b.rotation &&
        a.zIndex == b.zIndex &&
        a.bezeichnung == b.bezeichnung &&
        jsonEncode(a.geometrie) == jsonEncode(b.geometrie) &&
        jsonEncode(a.eigenschaften) == jsonEncode(b.eigenschaften);
  }

  @override
  Widget build(BuildContext context) {
    final istAdmin = ref.watch(aktuellerBenutzerProvider)?.istAdmin ?? false;
    final kundenAsync = ref.watch(kundenProvider);
    final symboleAsync = ref.watch(planSymboleProvider);

    return PopScope<Object?>(
      canPop: _verlassenErlaubt || (!_schmutzig && !_speichert),
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _verlassenPruefen();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Anlagenplan bearbeiten'),
          actions: [
            IconButton(
              tooltip: 'Rückgängig',
              onPressed: _undo.isEmpty ? null : _rueckgaengig,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: 'Wiederholen',
              onPressed: _redo.isEmpty ? null : _wiederholen,
              icon: const Icon(Icons.redo),
            ),
            IconButton(
              tooltip: _rasterAnzeigen
                  ? 'Raster ausblenden'
                  : 'Raster einblenden',
              onPressed: () =>
                  setState(() => _rasterAnzeigen = !_rasterAnzeigen),
              icon: Icon(_rasterAnzeigen ? Icons.grid_on : Icons.grid_off),
            ),
            IconButton(
              tooltip: _ausrichtenAn
                  ? 'Ausrichten ausschalten'
                  : 'Ausrichten einschalten',
              onPressed: () => setState(() => _ausrichtenAn = !_ausrichtenAn),
              color: _ausrichtenAn ? null : Colors.grey,
              icon: const Icon(Icons.straighten),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 8),
              child: FilledButton.icon(
                onPressed: _speichert || !_schmutzig ? null : _speichern,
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
        body: !istAdmin
            ? const Center(
                child: Text(
                  'Nur Administratoren dürfen Anlagenpläne bearbeiten.',
                ),
              )
            : _laedt
            ? const Center(child: CircularProgressIndicator())
            : _ladeFehler != null
            ? _EditorFehler(fehler: _ladeFehler!, erneutVersuchen: _laden)
            : _plan == null
            ? const Center(child: Text('Kein Anlagenplan vorhanden.'))
            : kundenAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (fehler, _) => _EditorFehler(
                  fehler: fehler,
                  erneutVersuchen: () =>
                      ref.read(kundenProvider.notifier).aktualisieren(),
                ),
                data: (kunden) {
                  final eintrag = findeBereich(kunden, widget.bereichId);
                  final anlagenListe = eintrag?.bereich.anlagen ?? const [];
                  final anlagen = <String, Anlage>{};

                  for (final anlage in anlagenListe) {
                    final id = anlage.id;
                    if (id != null) anlagen[id] = anlage;
                  }

                  PlanElement? ausgewaehlt;

                  for (final element in _elemente) {
                    if (element.lokalId == _ausgewaehlt) {
                      ausgewaehlt = element;
                      break;
                    }
                  }

                  return Row(
                    children: [
                      SizedBox(
                        width: 300,
                        child: _VorlagenPalette(
                          symboleAsync: symboleAsync,
                          ausgewaehlt: _gewaehlteVorlage,
                          pfeilAktiv: _pfeilWerkzeug,
                          onPfeilWaehlen: () {
                            setState(() {
                              _pfeilWerkzeug = !_pfeilWerkzeug;
                              if (_pfeilWerkzeug) _gewaehlteVorlage = null;
                              _ausgewaehlt = null;
                            });
                          },
                          onAuswaehlen: (symbol) {
                            setState(() {
                              _pfeilWerkzeug = false;
                              _gewaehlteVorlage =
                                  _gewaehlteVorlage?.id == symbol.id
                                  ? null
                                  : symbol;
                              _ausgewaehlt = null;
                            });
                          },
                          onNeuLaden: () => ref
                              .read(planSymboleProvider.notifier)
                              .aktualisieren(),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${eintrag?.bereich.name ?? 'Bereich'} • '
                                          '${_plan!.name}',
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _gewaehlteVorlage == null
                                              ? 'Vorlage links wählen und '
                                                    'auf die Fläche tippen.'
                                              : 'Vorlage '
                                                    '"${_gewaehlteVorlage!.name}" '
                                                    'ausgewählt – jetzt auf die '
                                                    'Fläche tippen.',
                                          style: const TextStyle(
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    _schmutzig
                                        ? 'Ungespeicherte Änderungen'
                                        : 'Gespeichert',
                                    style: TextStyle(
                                      color: _schmutzig
                                          ? Colors.orange.shade800
                                          : Colors.green.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: PlanEditorCanvas(
                                  key: const ValueKey('plan-editor-canvas'),
                                  plan: _plan!,
                                  elemente: _elemente,
                                  anlagen: anlagen,
                                  ausgewaehltLokalId: _ausgewaehlt,
                                  rasterAnzeigen: _rasterAnzeigen,
                                  ausrichten: _ausrichtenAn,
                                  onFlaecheTipp: _flaecheTipp,
                                  onElementAuswaehlen: _elementAuswaehlen,
                                  onElementDragStart: _dragStarten,
                                  onElementVerschoben: _elementVerschoben,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const VerticalDivider(width: 1),
                      SizedBox(
                        width: 320,
                        child: _Inspector(
                          element: ausgewaehlt,
                          elemente: _elemente,
                          anlagenListe: anlagenListe,
                          anlagen: anlagen,
                          onVerknuepfen: _verknuepfen,
                          onLoeschen: _elementLoeschen,
                          onDrehen: _drehen,
                          onSkalieren: _skalieren,
                          onKopieren: _kopieren,
                          onGroesseAendern: _groesseAendern,
                          onBezeichnungAendern: _bezeichnungAendern,
                          onUmkehrenAendern: _umkehrenAendern,
                          onAnlageOeffnen: (anlagenId) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    AnlageDetailsScreen(anlagenId: anlagenId),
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
    );
  }
}

class _VorlagenPalette extends StatelessWidget {
  const _VorlagenPalette({
    required this.symboleAsync,
    required this.ausgewaehlt,
    required this.pfeilAktiv,
    required this.onPfeilWaehlen,
    required this.onAuswaehlen,
    required this.onNeuLaden,
  });

  final AsyncValue<List<PlanSymbol>> symboleAsync;
  final PlanSymbol? ausgewaehlt;
  final bool pfeilAktiv;
  final VoidCallback onPfeilWaehlen;
  final void Function(PlanSymbol symbol) onAuswaehlen;
  final VoidCallback onNeuLaden;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Werkzeuge',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Card(
            color: pfeilAktiv ? Colors.blue.withValues(alpha: 0.08) : null,
            shape: RoundedRectangleBorder(
              side: BorderSide(
                color: pfeilAktiv ? Colors.blue : Colors.transparent,
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ListTile(
              onTap: onPfeilWaehlen,
              leading: SizedBox(
                width: 58,
                height: 38,
                child: CustomPaint(
                  painter: PlanSymbolPainter(
                    geometrie: planPfeilGeometrie,
                    farbe: pfeilAktiv ? Colors.blue : Colors.blueGrey,
                  ),
                ),
              ),
              title: const Text(
                'Pfeil mit Text',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text('Werkzeug'),
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          const Text(
            'Vorlagen',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Globale Anlagenvorlagen des Administrators.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: symboleAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (fehler, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$fehler', textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: onNeuLaden,
                      child: const Text('Erneut laden'),
                    ),
                  ],
                ),
              ),
              data: (alleSymbole) {
                final symbole = [
                  for (final symbol in alleSymbole)
                    if (symbol.schluessel != null) symbol,
                ];

                if (symbole.isEmpty) {
                  return const Center(child: Text('Keine Vorlagen vorhanden.'));
                }

                return ListView.separated(
                  itemCount: symbole.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final symbol = symbole[index];
                    final gewaehlt = ausgewaehlt?.id == symbol.id;

                    return Card(
                      color: gewaehlt
                          ? Colors.blue.withValues(alpha: 0.08)
                          : null,
                      shape: RoundedRectangleBorder(
                        side: BorderSide(
                          color: gewaehlt ? Colors.blue : Colors.transparent,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        onTap: () => onAuswaehlen(symbol),
                        leading: SizedBox(
                          width: 58,
                          height: 38,
                          child: CustomPaint(
                            painter: PlanSymbolPainter(
                              geometrie: symbol.geometrie,
                              farbe: gewaehlt ? Colors.blue : Colors.blueGrey,
                            ),
                          ),
                        ),
                        title: Text(
                          symbol.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(symbol.kategorie),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Inspector extends StatelessWidget {
  const _Inspector({
    required this.element,
    required this.elemente,
    required this.anlagenListe,
    required this.anlagen,
    required this.onVerknuepfen,
    required this.onLoeschen,
    required this.onDrehen,
    required this.onSkalieren,
    required this.onKopieren,
    required this.onGroesseAendern,
    required this.onBezeichnungAendern,
    required this.onUmkehrenAendern,
    required this.onAnlageOeffnen,
  });

  final PlanElement? element;
  final List<PlanElement> elemente;
  final List<Anlage> anlagenListe;
  final Map<String, Anlage> anlagen;
  final void Function(String lokalId, String? anlagenId) onVerknuepfen;
  final void Function(String lokalId) onLoeschen;
  final void Function(String lokalId, double grad) onDrehen;
  final void Function(String lokalId, double faktor) onSkalieren;
  final void Function(String lokalId) onKopieren;
  final void Function(String lokalId, double breite, double hoehe)
  onGroesseAendern;
  final void Function(String lokalId, String text) onBezeichnungAendern;
  final void Function(String lokalId, bool umgekehrt) onUmkehrenAendern;
  final void Function(String anlagenId) onAnlageOeffnen;

  @override
  Widget build(BuildContext context) {
    final ausgewaehlt = element;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Eigenschaften',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                if (ausgewaehlt != null)
                  IconButton(
                    tooltip: 'Element löschen',
                    onPressed: () => onLoeschen(ausgewaehlt.lokalId),
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (ausgewaehlt == null)
              const Text(
                'Element auswählen oder zuerst eine Vorlage platzieren.',
                style: TextStyle(color: Colors.grey),
              )
            else
              _Eigenschaften(
                element: ausgewaehlt,
                elemente: elemente,
                anlagenListe: anlagenListe,
                anlagen: anlagen,
                onVerknuepfen: onVerknuepfen,
                onDrehen: onDrehen,
                onSkalieren: onSkalieren,
                onKopieren: onKopieren,
                onGroesseAendern: onGroesseAendern,
                onBezeichnungAendern: onBezeichnungAendern,
                onUmkehrenAendern: onUmkehrenAendern,
                onAnlageOeffnen: onAnlageOeffnen,
              ),
          ],
        ),
      ),
    );
  }
}

class _Eigenschaften extends StatelessWidget {
  const _Eigenschaften({
    required this.element,
    required this.elemente,
    required this.anlagenListe,
    required this.anlagen,
    required this.onVerknuepfen,
    required this.onDrehen,
    required this.onSkalieren,
    required this.onKopieren,
    required this.onGroesseAendern,
    required this.onBezeichnungAendern,
    required this.onUmkehrenAendern,
    required this.onAnlageOeffnen,
  });

  final PlanElement element;
  final List<PlanElement> elemente;
  final List<Anlage> anlagenListe;
  final Map<String, Anlage> anlagen;
  final void Function(String lokalId, String? anlagenId) onVerknuepfen;
  final void Function(String lokalId, double grad) onDrehen;
  final void Function(String lokalId, double faktor) onSkalieren;
  final void Function(String lokalId) onKopieren;
  final void Function(String lokalId, double breite, double hoehe)
  onGroesseAendern;
  final void Function(String lokalId, String text) onBezeichnungAendern;
  final void Function(String lokalId, bool umgekehrt) onUmkehrenAendern;
  final void Function(String anlagenId) onAnlageOeffnen;

  @override
  Widget build(BuildContext context) {
    final aktuelleId = element.anlagenId;
    final anlage = anlagen[aktuelleId];

    final belegt = {
      for (final eintrag in elemente)
        if (eintrag.lokalId != element.lokalId && eintrag.anlagenId != null)
          eintrag.anlagenId!,
    };
    final verfuegbar = [
      for (final eintrag in anlagenListe)
        if (eintrag.id != null && !belegt.contains(eintrag.id)) eintrag,
    ];

    final items = <DropdownMenuItem<String>>[
      const DropdownMenuItem(
        value: '',
        child: Text('Nicht verknüpft (Entwurf)'),
      ),
      for (final eintrag in verfuegbar)
        DropdownMenuItem(
          value: eintrag.id!,
          child: Text('${eintrag.nummer} – ${eintrag.name}'),
        ),
      if (aktuelleId != null &&
          !verfuegbar.any((eintrag) => eintrag.id == aktuelleId))
        DropdownMenuItem(
          value: aktuelleId,
          child: const Text('Verknüpfte Anlage (nicht im Bereich)'),
        ),
    ];

    final wert = aktuelleId ?? '';
    final istPfeil = element.istPfeil;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (istPfeil) ...[
          const Text(
            'Pfeil mit Text',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'Beschriftung und Richtung (Drehen) frei wählbar.',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          const Text(
            'Beschriftung',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          _BezeichnungFeld(
            key: ValueKey('bezeichnung-${element.lokalId}'),
            element: element,
            onAendern: (text) => onBezeichnungAendern(element.lokalId, text),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: element.istUmgekehrt,
            onChanged: (wert) =>
                onUmkehrenAendern(element.lokalId, wert ?? false),
            title: const Text('Umkehren'),
            subtitle: const Text(
              'Pfeil zeigt nach links (Text bleibt aufrecht).',
            ),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            dense: true,
          ),
          const SizedBox(height: 12),
        ] else ...[
          Text(
            anlage?.name ?? 'Entwurf',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            anlage?.nummer ?? 'Noch nicht mit einer Anlage verknüpft',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          if (anlage != null)
            anlage.komponenten.isEmpty
                ? const KeineKomponentenAnzeige()
                : StatusAnzeige(status: anlage.gesamtStatus),
          const SizedBox(height: 20),
          InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Verknüpfte Anlage',
              border: OutlineInputBorder(),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: wert,
                isExpanded: true,
                items: items,
                onChanged: (neu) => onVerknuepfen(
                  element.lokalId,
                  neu == null || neu.isEmpty ? null : neu,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        Text(
          'Position: ${element.x.toStringAsFixed(0)} / '
          '${element.y.toStringAsFixed(0)}',
        ),
        const Text('Größe', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        _GroesseFelder(
          key: ValueKey(
            'groesse-${element.lokalId}-${element.breite}-${element.hoehe}',
          ),
          element: element,
          onAendern: (breite, hoehe) =>
              onGroesseAendern(element.lokalId, breite, hoehe),
        ),
        const SizedBox(height: 12),
        Text('Drehung: ${element.rotation.toStringAsFixed(0)}°'),
        const SizedBox(height: 16),
        const Text(
          'Transformieren',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => onDrehen(element.lokalId, -90),
              child: const Text('-90°'),
            ),
            OutlinedButton(
              onPressed: () => onDrehen(element.lokalId, -15),
              child: const Text('-15°'),
            ),
            OutlinedButton(
              onPressed: () => onDrehen(element.lokalId, 15),
              child: const Text('+15°'),
            ),
            OutlinedButton(
              onPressed: () => onDrehen(element.lokalId, 90),
              child: const Text('+90°'),
            ),
            OutlinedButton.icon(
              onPressed: () => onSkalieren(element.lokalId, 0.9),
              icon: const Icon(Icons.remove, size: 18),
              label: const Text('Kleiner'),
            ),
            OutlinedButton.icon(
              onPressed: () => onSkalieren(element.lokalId, 1.1),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Größer'),
            ),
            OutlinedButton.icon(
              onPressed: () => onKopieren(element.lokalId),
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Kopieren'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (aktuelleId != null)
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => onAnlageOeffnen(aktuelleId),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Anlagenseite öffnen'),
            ),
          ),
      ],
    );
  }
}

class _EditorFehler extends StatelessWidget {
  const _EditorFehler({required this.fehler, required this.erneutVersuchen});

  final Object fehler;
  final VoidCallback erneutVersuchen;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off, size: 48, color: Colors.red),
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

class _GroesseFelder extends StatefulWidget {
  const _GroesseFelder({
    super.key,
    required this.element,
    required this.onAendern,
  });

  final PlanElement element;
  final void Function(double breite, double hoehe) onAendern;

  @override
  State<_GroesseFelder> createState() => _GroesseFelderState();
}

class _GroesseFelderState extends State<_GroesseFelder> {
  late final TextEditingController _breite;
  late final TextEditingController _hoehe;

  @override
  void initState() {
    super.initState();
    _breite = TextEditingController(
      text: widget.element.breite.toStringAsFixed(0),
    );
    _hoehe = TextEditingController(
      text: widget.element.hoehe.toStringAsFixed(0),
    );
  }

  @override
  void dispose() {
    _breite.dispose();
    _hoehe.dispose();
    super.dispose();
  }

  void _uebernehmen() {
    final breite = double.tryParse(_breite.text.replaceAll(',', '.'));
    final hoehe = double.tryParse(_hoehe.text.replaceAll(',', '.'));
    if (breite == null || hoehe == null) return;
    widget.onAendern(breite, hoehe);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _breite,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Breite',
                  isDense: true,
                ),
                onSubmitted: (_) => _uebernehmen(),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _hoehe,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Höhe',
                  isDense: true,
                ),
                onSubmitted: (_) => _uebernehmen(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: _uebernehmen, child: const Text('Übernehmen')),
      ],
    );
  }
}

class _BezeichnungFeld extends StatefulWidget {
  const _BezeichnungFeld({
    super.key,
    required this.element,
    required this.onAendern,
  });

  final PlanElement element;
  final void Function(String text) onAendern;

  @override
  State<_BezeichnungFeld> createState() => _BezeichnungFeldState();
}

class _BezeichnungFeldState extends State<_BezeichnungFeld> {
  late final TextEditingController _text;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.element.bezeichnung);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _uebernehmen() {
    widget.onAendern(_text.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _text,
      decoration: const InputDecoration(
        hintText: 'z. B. Produktionslaufrichtung',
        isDense: true,
        border: OutlineInputBorder(),
      ),
      onSubmitted: (_) => _uebernehmen(),
      onTapOutside: (_) => _uebernehmen(),
    );
  }
}
