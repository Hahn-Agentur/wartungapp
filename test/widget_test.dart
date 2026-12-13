import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/orientation.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/main.dart';
import 'package:wartungs_app/models/benutzer.dart';
import 'package:wartungs_app/models/bericht.dart';
import 'package:wartungs_app/models/komponenten_foto.dart';
import 'package:wartungs_app/models/komponenten_status.dart';
import 'package:wartungs_app/providers/anlagen_foto_provider.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/komponenten_foto_provider.dart';
import 'package:wartungs_app/providers/server_provider.dart';
import 'package:wartungs_app/screens/alle_berichte_screen.dart';
import 'package:wartungs_app/screens/anlagen_screen.dart';
import 'package:wartungs_app/screens/berichte_screen.dart';
import 'package:wartungs_app/screens/bericht_screen.dart';
import 'package:wartungs_app/screens/dashboard_screen.dart';
import 'package:wartungs_app/screens/einstellungen_screen.dart';
import 'package:wartungs_app/screens/vorlagen_screen.dart';
import 'package:wartungs_app/services/api_client.dart';
import 'package:wartungs_app/widgets/bericht_foto_kachel.dart';
import 'package:wartungs_app/widgets/dialogs/qr_anzeige_dialog.dart';
import 'package:wartungs_app/widgets/dialogs/qr_label_dialog.dart';
import 'package:wartungs_app/widgets/dialogs/text_eingabe_dialog.dart';
import 'package:wartungs_app/widgets/foto_vorschau_dialog.dart';

import 'helpers/fake_anlagen_foto_service.dart';
import 'helpers/fake_api_client.dart';
import 'helpers/fake_komponenten_foto_service.dart';

class _FakeAuthNotifier extends AuthNotifier {
  @override
  Future<Benutzer?> build() async => testBenutzer;
}

class _FakeTechnikerAuthNotifier extends AuthNotifier {
  @override
  Future<Benutzer?> build() async => const Benutzer(
    id: 'techniker-1',
    name: 'Test Techniker',
    email: 'techniker@test.local',
    rolle: BenutzerRolle.techniker,
  );
}

class _FakeFremdTechnikerAuthNotifier extends AuthNotifier {
  @override
  Future<Benutzer?> build() async => const Benutzer(
    id: 'techniker-9',
    name: 'Fremder Techniker',
    email: 'fremd@test.local',
    rolle: BenutzerRolle.techniker,
  );
}

class _FehlschlagenderApiClient extends FakeApiClient {
  @override
  Future<LoginErgebnis> anmelden(String email, String passwort) async {
    throw const ApiException(401, 'E-Mail oder Passwort ist falsch');
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('zeigt ohne Sitzung den Login', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          serverUrlStoreProvider.overrideWithValue(InMemoryServerUrlStore()),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anmelden'), findsWidgets);
    expect(find.text('WARTUNGSMANAGEMENT'), findsOneWidget);
  });

  testWidgets('nutzt deutsche Material-Lokalisierung', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          serverUrlStoreProvider.overrideWithValue(InMemoryServerUrlStore()),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(Scaffold).first);

    expect(Localizations.localeOf(context).languageCode, 'de');
    expect(MaterialLocalizations.of(context).cancelButtonLabel, 'Abbrechen');
  });

  testWidgets('AppOrientation steuert den Plattformkanal', (tester) async {
    final aufrufe = <List<String>>[];

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          aufrufe.add((call.arguments as List).cast<String>());
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await AppOrientation.erzwingeQuerformat();
    await AppOrientation.stelleStandardWiederHer();

    expect(aufrufe, hasLength(2));
    expect(aufrufe.first, hasLength(2));
    expect(
      aufrufe.first.every((wert) => wert.toLowerCase().contains('landscape')),
      isTrue,
    );
    expect(aufrufe.last, hasLength(4));
  });

  testWidgets('bleibt bei fehlgeschlagener Anmeldung auf dem Login', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(_FehlschlagenderApiClient()),
          tokenStoreProvider.overrideWithValue(InMemoryTokenStore()),
          serverUrlStoreProvider.overrideWithValue(InMemoryServerUrlStore()),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'admin@wartung.local',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'falsch');
    await tester.tap(find.widgetWithText(FilledButton, 'Anmelden'));
    await tester.pumpAndSettle();

    expect(find.text('Anmelden'), findsWidgets);
    expect(find.text('E-Mail oder Passwort ist falsch'), findsOneWidget);
  });

  testWidgets('App startet angemeldet mit Dashboard und Navigation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('WARTUNGSMANAGEMENT'), findsOneWidget);
    expect(find.text('Dashboard'), findsWidgets);
    expect(
      find.text('Überblick über Kunden, Anlagen und Wartungen'),
      findsOneWidget,
    );
    expect(find.text('Test Admin'), findsOneWidget);
  });

  testWidgets('Dashboard-Kacheln wechseln zu Kunden und Wartungen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Infotafel'), findsOneWidget);

    int? gewaehlterTab() => tester
        .widget<NavigationRail>(find.byType(NavigationRail))
        .selectedIndex;

    expect(gewaehlterTab(), 0);

    await tester.tap(
      find.descendant(
        of: find.byType(DashboardScreen),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();
    expect(gewaehlterTab(), 1);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Dashboard'),
      ),
    );
    await tester.pumpAndSettle();
    expect(gewaehlterTab(), 0);

    await tester.tap(find.text('Geplante Wartungen'));
    await tester.pumpAndSettle();
    expect(gewaehlterTab(), 3);
  });

  testWidgets('navigiert per ID vom Kunden bis zur Anlage', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kundenverwaltung'), findsOneWidget);

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    expect(find.text('Kundendetails'), findsOneWidget);

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    expect(find.text('Anlagen in diesem Bereich'), findsOneWidget);

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Anlagenkomponenten'), findsOneWidget);
  });

  testWidgets('zeigt den QR-Code einer Anlage', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'QR-Code anzeigen'));
    await tester.pumpAndSettle();

    expect(find.byType(QrAnzeigeDialog), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);

    // Etikett-Dialog öffnen
    await tester.tap(find.widgetWithText(OutlinedButton, 'Etikett drucken'));
    await tester.pumpAndSettle();

    expect(find.byType(QrLabelDialog), findsOneWidget);
    expect(find.text('Betreut von'), findsOneWidget);
  });

  testWidgets('Komponente aus Vorlage übernehmen und Eigenschaften anzeigen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    // Eigenschaften der vorhandenen Komponente werden angezeigt.
    expect(find.textContaining('Innendurchmesser'), findsOneWidget);

    // Neue Komponente aus Vorlage.
    await tester.tap(find.text('Komponente hinzufügen'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Aus Vorlage auswählen'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Antrieb');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Antriebswelle').last);
    await tester.pumpAndSettle();

    // Felder der Vorlage erscheinen (mit Musterwerten).
    expect(find.text('Länge'), findsOneWidget);
    expect(find.text('Durchmesser'), findsOneWidget);
    expect(find.text('Werkstoff'), findsOneWidget);
  });

  testWidgets('Bericht zeigt letzte Bemerkung nur bei Beobachtung/Störung', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    BerichtKomponente komp(String status) => BerichtKomponente(
      id: 'k-$status',
      name: 'Welle',
      nummer: 'K-1',
      stueckzahl: 1,
      beschreibung: '',
      status: status,
      letzteBemerkung: 'Defekt',
      letzteBemerkungAm: DateTime(2026, 1, 1),
    );

    final bericht = Bericht(
      kundeName: 'Kunde',
      bereichName: 'Bereich',
      erstelltAm: DateTime(2026, 1, 1),
      anlagen: [
        BerichtAnlage(
          id: 'a-1',
          name: 'Presse',
          nummer: 'A-1',
          typ: 'Presse',
          status: 'nichtInOrdnung',
          komponenten: [komp('inOrdnung'), komp('nichtInOrdnung')],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
          komponentenFotoServiceProvider.overrideWithValue(
            FakeKomponentenFotoService(),
          ),
        ],
        child: MaterialApp(home: BerichtScreen(bericht: bericht)),
      ),
    );
    await tester.pumpAndSettle();

    // Nur die problematische Komponente zeigt die letzte Bemerkung.
    expect(find.textContaining('Letzte Bemerkung'), findsOneWidget);
  });

  testWidgets('Admin bearbeitet eine Anlage über den Dialog', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Anlage bearbeiten'));
    await tester.pumpAndSettle();

    expect(find.text('Anlage bearbeiten'), findsOneWidget);

    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first,
      'Neue Presse',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Neue Presse'), findsOneWidget);
  });

  testWidgets('Admin bearbeitet Kunde und Bereich über die Dialoge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Kunde bearbeiten').first);
    await tester.pumpAndSettle();

    expect(find.text('Kunde bearbeiten'), findsOneWidget);

    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first,
      'Neue Firma',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Neue Firma'), findsOneWidget);

    await tester.tap(find.text('Neue Firma'));
    await tester.pumpAndSettle();

    expect(find.text('Kundendetails'), findsOneWidget);

    await tester.tap(find.byTooltip('Bereich bearbeiten'));
    await tester.pumpAndSettle();

    expect(find.text('Bereich bearbeiten'), findsOneWidget);

    await tester.enterText(
      find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          )
          .first,
      'Neue Halle',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Neue Halle'), findsOneWidget);
  });

  testWidgets('öffnet den Anlagenplan und springt zur Anlage', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anlagenplan'));
    await tester.pumpAndSettle();

    expect(find.text('Anlagenplan'), findsOneWidget);
    expect(find.text('A-100'), findsOneWidget);

    await tester.tap(find.text('A-100'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Anlagenkomponenten'), findsOneWidget);
  });

  testWidgets('platziert eine Vorlage, nutzt Undo/Redo und speichert', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anlagenplan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Plan bearbeiten'));
    await tester.pumpAndSettle();

    expect(find.text('Anlagenplan bearbeiten'), findsOneWidget);

    await tester.tap(find.text('Rollenbahn'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('plan-editor-canvas')));
    await tester.pumpAndSettle();

    expect(find.text('Entwurf'), findsWidgets);
    expect(find.textContaining('Ungespeicherte Änderungen'), findsOneWidget);

    await tester.tap(find.byTooltip('Rückgängig'));
    await tester.pumpAndSettle();

    expect(find.text('Entwurf'), findsNothing);

    await tester.tap(find.byTooltip('Wiederholen'));
    await tester.pumpAndSettle();

    expect(find.text('Entwurf'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Plan gespeichert.'), findsOneWidget);
    expect(find.textContaining('Gespeichert'), findsWidgets);
  });

  testWidgets('gedrehte Elemente verschieben sich in die richtige Richtung', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anlagenplan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Plan bearbeiten'));
    await tester.pumpAndSettle();

    final elementFinder = find.byKey(
      const ValueKey('plan-element-planelement-1'),
    );

    expect(elementFinder, findsOneWidget);

    await tester.tap(elementFinder);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, '+90°'));
    await tester.pumpAndSettle();

    final vorher = tester.getCenter(elementFinder);

    await tester.drag(elementFinder, const Offset(-60, 0));
    await tester.pumpAndSettle();

    final nachher = tester.getCenter(elementFinder);

    expect(nachher.dx, lessThan(vorher.dx - 10));
    expect((nachher.dy - vorher.dy).abs(), lessThan(10));
  });

  testWidgets('Admin löscht einen Kunden samt Baum', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    expect(find.text('Kundendetails'), findsOneWidget);

    await tester.tap(find.byTooltip('Kunde löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Kunden komplett löschen?'), findsOneWidget);
    expect(find.text('Bereiche: 1'), findsOneWidget);
    expect(find.text('Anlagen: 1'), findsOneWidget);
    expect(find.text('Komponenten: 1'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Endgültig löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Muster Industrie GmbH'), findsNothing);
  });

  testWidgets('Admin plant und prüft eine Wartung', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Wartungen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Wartungsplaner'), findsOneWidget);
    expect(find.text('Jahreswartung'), findsOneWidget);

    await tester.tap(find.text('Jahreswartung'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Fortschritt: 0 von 1'), findsOneWidget);

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hydraulikpumpe'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Prüfen'));
    await tester.pumpAndSettle();

    expect(find.text('Status erfassen'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Übernehmen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Fortschritt: 1 von 1'), findsOneWidget);
  });

  testWidgets('Wartung zeigt Komponentenfoto und Prüf-Beschreibung', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datenbank = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(datenbank.close);

    await datenbank.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: 'komponente-1',
        pfad: '/tmp/defekt.jpg',
        beschreibung: 'Defekt',
        mimeTyp: 'image/jpeg',
        aufgenommenAm: DateTime(2026, 1, 1),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(datenbank),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Wartungen'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Jahreswartung'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.text('Defekt'), findsOneWidget);
    expect(find.text('Foto'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Prüfen'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Antrieb geprüft',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Übernehmen'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Antrieb geprüft'), findsOneWidget);
  });

  testWidgets('Techniker sieht zugewiesene Wartung ohne Admin-Aktionen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeTechnikerAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Wartungen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jahreswartung'), findsOneWidget);
    expect(find.text('Wartung hinzufügen'), findsNothing);
  });

  testWidgets('Fremder Techniker sieht keine Wartung', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeFremdTechnikerAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Wartungen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Dir sind aktuell keine Wartungen zugewiesen.'),
      findsOneWidget,
    );
  });

  testWidgets('Einstellungen schalten das Theme um', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Einstellungen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Darstellung'), findsOneWidget);

    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });

  testWidgets('Admin öffnet Vorlagen und Anlagentypen', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Vorlagen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anlagenvorlagen'), findsOneWidget);
    expect(find.text('Anlagentypen'), findsOneWidget);

    await tester.tap(find.text('Anlagentypen'));
    await tester.pumpAndSettle();

    expect(find.text('Anlagentyp hinzufügen'), findsOneWidget);
    expect(find.text('Rollenbahn'), findsOneWidget);
  });

  testWidgets('Anlagenvorlagen lassen sich nach Kategorie filtern', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeApiClient();
    api.planSymboleAntwort = [
      {
        'id': 'symbol-1',
        'schluessel': 'rollenbahn',
        'name': 'Rollenbahn',
        'kategorie': 'Fördertechnik',
        'geometrie': const {'primitive': <Object>[]},
        'standardBreite': 50,
        'standardHoehe': 30,
        'empfohlenerAnlagentyp': 'Rollenbahn',
        'revision': 1,
      },
      {
        'id': 'symbol-2',
        'schluessel': 'drehtisch',
        'name': 'Drehtisch',
        'kategorie': 'Antrieb',
        'geometrie': const {'primitive': <Object>[]},
        'standardBreite': 50,
        'standardHoehe': 30,
        'revision': 1,
      },
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: VorlagenScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rollenbahn'), findsOneWidget);
    expect(find.text('Drehtisch'), findsOneWidget);

    // Nach Kategorie „Antrieb" filtern.
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Antrieb').last);
    await tester.pumpAndSettle();

    expect(find.text('Rollenbahn'), findsNothing);
    expect(find.text('Drehtisch'), findsOneWidget);
  });

  testWidgets('Anlage mit Standardkomponenten aus Anlagentyp anlegen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anlage hinzufügen'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    final felder = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );
    await tester.enterText(felder.at(0), 'Testpresse');
    await tester.enterText(felder.at(1), 'A-900');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rollenbahn').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Komponenten aus Anlagentyp übernehmen'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Testpresse'), findsOneWidget);

    await tester.tap(find.text('Testpresse'));
    await tester.pumpAndSettle();

    expect(find.text('Komponente hinzufügen'), findsOneWidget);
    expect(find.textContaining('Motor'), findsWidgets);
    expect(find.textContaining('Antriebskette'), findsWidgets);
  });

  testWidgets('Admin speichert Firmendaten in den Einstellungen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Einstellungen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Firmendaten'), findsOneWidget);

    final felder = find.descendant(
      of: find.byType(EinstellungenScreen),
      matching: find.byType(TextField),
    );

    await tester.enterText(felder.at(0), 'Muster GmbH');

    final firmaKarte = find.ancestor(
      of: find.text('Firmendaten'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(
        of: firmaKarte,
        matching: find.widgetWithText(FilledButton, 'Speichern'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Firmendaten gespeichert.'), findsOneWidget);
  });

  testWidgets('Admin sieht den Vorlagen-Tab', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Vorlagen'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Techniker sieht den Vorlagen-Tab nicht', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeTechnikerAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Vorlagen'),
      ),
      findsNothing,
    );
  });

  testWidgets('Admin sieht den Benutzer-Tab', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Benutzer'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Techniker sieht den Benutzer-Tab nicht', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeTechnikerAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Benutzer'),
      ),
      findsNothing,
    );
  });

  testWidgets('Admin legt einen Benutzer an', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Benutzer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Benutzerverwaltung'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Benutzer hinzufügen'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    final felder = find.descendant(
      of: dialog,
      matching: find.byType(TextField),
    );

    await tester.enterText(felder.at(0), 'Neuer Prüfer');
    await tester.enterText(felder.at(1), 'pruefer@test.local');
    await tester.enterText(felder.at(2), 'geheim123');

    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Neuer Prüfer'), findsOneWidget);
  });

  testWidgets('Anlagentyp ist ein Dropdown aus den Vorlagen', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anlage hinzufügen'));
    await tester.pumpAndSettle();

    expect(find.text('Neue Anlage anlegen'), findsOneWidget);

    final anlagentypDropdown = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(DropdownButton<String>),
    );

    expect(anlagentypDropdown, findsOneWidget);

    await tester.tap(anlagentypDropdown);
    await tester.pumpAndSettle();

    expect(find.text('Rollenbahn'), findsOneWidget);

    await tester.tap(find.text('Rollenbahn'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Abbrechen'));
    await tester.pumpAndSettle();
  });

  testWidgets('Anlagensuche findet Anlage und Komponenten', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Anlagen'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Anlagensuche'), findsOneWidget);
    expect(find.text('Bitte einen Kunden auswählen.'), findsOneWidget);

    final kundenDropdown = find.descendant(
      of: find.byType(AnlagenScreen),
      matching: find.byType(DropdownButtonFormField<String>),
    );

    await tester.tap(kundenDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muster Industrie GmbH (K-1001)').last);
    await tester.pumpAndSettle();

    final suchfeld = find.descendant(
      of: find.byType(AnlagenScreen),
      matching: find.byType(TextField),
    );

    await tester.enterText(suchfeld, 'A-100');
    await tester.pumpAndSettle();

    expect(find.text('Hydraulikpresse'), findsOneWidget);
    expect(find.text('Gabelstapler'), findsNothing);

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hydraulikpumpe'), findsOneWidget);
    expect(find.text('Anlage öffnen'), findsOneWidget);
  });

  testWidgets('Techniker darf Komponenten bearbeiten und Status ändern', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeTechnikerAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.text('Komponente hinzufügen'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();

    expect(find.text('Status ändern'), findsOneWidget);
    expect(find.text('Bearbeiten'), findsOneWidget);
    expect(find.text('Löschen'), findsNothing);

    await tester.tap(find.text('Status ändern'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<KomponentenStatus>));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nicht in Ordnung').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Übernehmen'));
    await tester.pumpAndSettle();

    expect(find.text('Nicht in Ordnung'), findsWidgets);
  });

  testWidgets('Anlage zeigt Historie und öffnet die Gesamtansicht', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.text('Wartungshistorie'), findsOneWidget);

    await tester.tap(find.text('Wartungshistorie'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Leckage festgestellt'), findsOneWidget);

    await tester.tap(find.text('Gesamte Historie anzeigen'));
    await tester.pumpAndSettle();

    expect(find.text('Historie – Hydraulikpresse'), findsOneWidget);
    expect(find.textContaining('Leckage festgestellt'), findsWidgets);
  });

  testWidgets('Berichte-Tab erstellt, zeigt und löscht einen Bericht', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Berichte'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bericht erzeugen'), findsOneWidget);

    final berichtDropdowns = find.descendant(
      of: find.byType(BerichteScreen),
      matching: find.byType(DropdownButtonFormField<String>),
    );

    await tester.tap(berichtDropdowns.at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muster Industrie GmbH').last);
    await tester.pumpAndSettle();

    await tester.tap(berichtDropdowns.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produktion').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Bericht erstellen'));
    await tester.pumpAndSettle();

    expect(find.text('Bericht erstellt.'), findsOneWidget);
    expect(
      find.textContaining('Muster Industrie GmbH - Produktion'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(TextButton, 'Anschauen'));
    await tester.pumpAndSettle();

    expect(find.text('Wartungsbericht'), findsWidgets);
    expect(find.textContaining('A-100'), findsWidgets);
    expect(find.text('1 OK'), findsOneWidget);
    expect(find.byTooltip('PDF speichern'), findsOneWidget);
    expect(find.byTooltip('Als PDF teilen'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bericht löschen'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Noch keine Berichte erstellt.'), findsOneWidget);
  });

  testWidgets('Bericht suchen öffnet die Suche mit dem erstellten Bericht', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Berichte'),
      ),
    );
    await tester.pumpAndSettle();

    final berichtDropdowns = find.descendant(
      of: find.byType(BerichteScreen),
      matching: find.byType(DropdownButtonFormField<String>),
    );

    await tester.tap(berichtDropdowns.at(0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Muster Industrie GmbH').last);
    await tester.pumpAndSettle();

    await tester.tap(berichtDropdowns.at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Produktion').last);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Bericht erstellen'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Bericht suchen'));
    await tester.pumpAndSettle();

    expect(find.byType(AlleBerichteScreen), findsOneWidget);
    expect(
      find.textContaining('Muster Industrie GmbH - Produktion'),
      findsOneWidget,
    );
  });

  testWidgets('Bericht suchen filtert nach Erstellmonat', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeApiClient();
    final jetzt = DateTime.now();
    final vormonat = DateTime(jetzt.year, jetzt.month - 1, 15);

    api.seedBericht({
      'id': 'bericht-jetzt',
      'kundeId': 'kunde-1',
      'kundeName': 'Muster Industrie GmbH',
      'bereichName': 'Produktion',
      'kundeNummer': 'K-1001',
      'erstelltAm': jetzt.toUtc().toIso8601String(),
      'daten': const <String, dynamic>{},
    });
    api.seedBericht({
      'id': 'bericht-alt',
      'kundeId': 'kunde-2',
      'kundeName': 'Technik Beispiel GmbH',
      'bereichName': 'Lager',
      'kundeNummer': 'K-1002',
      'erstelltAm': vormonat.toUtc().toIso8601String(),
      'daten': const <String, dynamic>{},
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const MaterialApp(home: AlleBerichteScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Standard = aktueller Monat: nur der aktuelle Bericht.
    expect(find.textContaining('Muster Industrie GmbH'), findsOneWidget);
    expect(find.textContaining('Technik Beispiel GmbH'), findsNothing);
  });

  testWidgets('Berichte-Übersicht zeigt nur die letzten 10 Berichte', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final api = FakeApiClient();

    for (var i = 1; i <= 11; i++) {
      api.seedBericht({
        'id': 'bericht-$i',
        'kundeName': 'Kunde ${i.toString().padLeft(2, '0')}',
        'bereichName': 'Bereich',
        'kundeNummer': '',
        'erstelltAm': DateTime(2026, 1, i).toIso8601String(),
        'daten': const <String, dynamic>{},
      });
    }

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(
            AppDatabase.forTesting(NativeDatabase.memory()),
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: BerichteScreen())),
      ),
    );
    await tester.pumpAndSettle();

    // Die 10 neuesten Berichte sind sichtbar, der älteste nicht.
    expect(find.textContaining('Kunde 11'), findsOneWidget);
    expect(find.textContaining('Kunde 02'), findsOneWidget);
    expect(find.textContaining('Kunde 01'), findsNothing);
  });

  testWidgets('Komponentenfoto als Anhang und Vorschau', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final datenbank = AppDatabase.forTesting(NativeDatabase.memory());

    await datenbank.komponentenFotoSpeichern(
      KomponentenFotosCompanion.insert(
        komponenteId: 'komponente-1',
        pfad: '/nicht/vorhanden.png',
        beschreibung: 'Defekt Antrieb',
        mimeTyp: 'image/png',
        aufgenommenAm: DateTime(2026, 1, 1),
      ),
    );

    addTearDown(datenbank.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(FakeApiClient()),
          authProvider.overrideWith(_FakeAuthNotifier.new),
          anlagenFotoServiceProvider.overrideWithValue(
            FakeAnlagenFotoService(),
          ),
          appDatabaseProvider.overrideWithValue(datenbank),
          komponentenFotoServiceProvider.overrideWithValue(
            FakeKomponentenFotoService(),
          ),
        ],
        child: const WartungsApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationRail),
        matching: find.text('Kunden'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Muster Industrie GmbH'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Produktion'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hydraulikpresse'));
    await tester.pumpAndSettle();

    expect(find.text('Defekt Antrieb'), findsOneWidget);

    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();

    expect(find.text('Foto anhängen'), findsOneWidget);
  });

  testWidgets('FotoVorschauDialog zeigt Zoom-Ansicht und Aktionen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final bildBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8z8BQDwAEhQGA'
      'hKmMIQAAAABJRU5ErkJggg==',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FotoVorschauDialog(
          foto: const KomponentenFoto(
            id: 1,
            komponenteId: 'komponente-1',
            pfad: '/nicht/vorhanden.png',
            beschreibung: 'Defekt Antrieb',
            mimeTyp: 'image/png',
          ),
          bild: MemoryImage(bildBytes),
          onBeschreibungAendern: (beschreibung) async => null,
          onLoeschen: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Defekt Antrieb'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byTooltip('Foto löschen'), findsOneWidget);
    expect(find.byTooltip('Beschreibung bearbeiten'), findsOneWidget);
  });

  testWidgets('TextEingabeDialog übernimmt Starttext und liefert Eingabe', (
    tester,
  ) async {
    String? ergebnis;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              ergebnis = await showDialog<String>(
                context: context,
                builder: (dialogContext) => const TextEingabeDialog(
                  titel: 'Test',
                  label: 'Beschreibung',
                  initialText: 'Defekt',
                ),
              );
            },
            child: const Text('Öffnen'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Öffnen'));
    await tester.pumpAndSettle();

    expect(find.text('Defekt'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Defekt Antrieb');
    await tester.tap(find.widgetWithText(FilledButton, 'Speichern'));
    await tester.pumpAndSettle();

    expect(ergebnis, 'Defekt Antrieb');
  });

  testWidgets('BerichtFotoKachel zeigt Bild und Beschreibung', (tester) async {
    final bildBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8z8BQDwAEhQGA'
      'hKmMIQAAAABJRU5ErkJggg==',
    );

    var geoeffnet = false;

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: BerichtFotoKachel(
              foto: const BerichtFoto(
                beschreibung: 'Defekt Antrieb',
                pfad: '/nicht/vorhanden.png',
                mimeTyp: 'image/png',
              ),
              bild: MemoryImage(bildBytes),
              onOeffnen: () => geoeffnet = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Defekt Antrieb'), findsOneWidget);

    await tester.tap(find.byType(BerichtFotoKachel));
    await tester.pumpAndSettle();

    expect(geoeffnet, isTrue);
  });

  testWidgets('FotoVorschauDialog ist schreibgeschützt ohne Aktionen', (
    tester,
  ) async {
    final bildBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8z8BQDwAEhQGA'
      'hKmMIQAAAABJRU5ErkJggg==',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: FotoVorschauDialog(
          foto: const KomponentenFoto(
            id: 1,
            komponenteId: 'k-1',
            pfad: '/nicht/vorhanden.png',
            beschreibung: 'Defekt Antrieb',
            mimeTyp: 'image/png',
          ),
          bild: MemoryImage(bildBytes),
          bearbeitbar: false,
          onBeschreibungAendern: (beschreibung) async => null,
          onLoeschen: () async => null,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Foto löschen'), findsNothing);
    expect(find.byTooltip('Beschreibung bearbeiten'), findsNothing);
    expect(find.byTooltip('Schließen'), findsOneWidget);
  });
}
