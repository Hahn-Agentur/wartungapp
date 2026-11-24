import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/models/benutzer.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/benutzer_provider.dart';

import '../helpers/fake_api_client.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  ProviderContainer erstelleContainer(Benutzer? benutzer) {
    return ProviderContainer.test(
      overrides: [
        apiClientProvider.overrideWithValue(FakeApiClient()),
        aktuellerBenutzerProvider.overrideWithValue(benutzer),
        appDatabaseProvider.overrideWithValue(
          AppDatabase.forTesting(NativeDatabase.memory()),
        ),
      ],
    );
  }

  const techniker = Benutzer(
    id: 'techniker-1',
    name: 'Test Techniker',
    email: 'techniker@test.local',
    rolle: BenutzerRolle.techniker,
  );

  test('lädt die Benutzerliste für Administratoren', () async {
    final container = erstelleContainer(testBenutzer);

    final benutzer = await container.read(benutzerVerwaltungProvider.future);

    expect(benutzer, hasLength(2));
    expect(benutzer.first.name, 'Test Admin');
    expect(benutzer.first.rolle, BenutzerRolle.admin);
    expect(benutzer.first.aktiv, isTrue);
    expect(benutzer.last.rolle, BenutzerRolle.techniker);
  });

  test('liefert Technikern eine leere Liste', () async {
    final container = erstelleContainer(techniker);

    expect(await container.read(benutzerVerwaltungProvider.future), isEmpty);
  });

  test('legt einen Benutzer an', () async {
    final container = erstelleContainer(testBenutzer);
    final notifier = container.read(benutzerVerwaltungProvider.notifier);

    await container.read(benutzerVerwaltungProvider.future);

    final fehler = await notifier.anlegen(
      name: 'Neuer Prüfer',
      email: 'pruefer@test.local',
      passwort: 'geheim123',
      rolle: BenutzerRolle.techniker,
    );

    expect(fehler, isNull);

    final benutzer = await container.read(benutzerVerwaltungProvider.future);
    expect(benutzer, hasLength(3));
    expect(benutzer.any((b) => b.email == 'pruefer@test.local'), isTrue);
  });

  test('ändert Rolle und Status eines Benutzers', () async {
    final container = erstelleContainer(testBenutzer);
    final notifier = container.read(benutzerVerwaltungProvider.notifier);

    await container.read(benutzerVerwaltungProvider.future);

    final fehler = await notifier.aendern(
      'techniker-1',
      rolle: BenutzerRolle.admin,
      aktiv: false,
    );

    expect(fehler, isNull);

    final benutzer = await container.read(benutzerVerwaltungProvider.future);
    final geaendert = benutzer.firstWhere((b) => b.id == 'techniker-1');

    expect(geaendert.rolle, BenutzerRolle.admin);
    expect(geaendert.aktiv, isFalse);
  });
}
