import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/database/app_database.dart';
import 'package:wartungs_app/core/database/database_provider.dart';
import 'package:wartungs_app/models/benutzer.dart';
import 'package:wartungs_app/models/wartung.dart';
import 'package:wartungs_app/providers/auth_provider.dart';
import 'package:wartungs_app/providers/wartungen_provider.dart';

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

  const fremderTechniker = Benutzer(
    id: 'techniker-9',
    name: 'Fremder Techniker',
    email: 'fremd@test.local',
    rolle: BenutzerRolle.techniker,
  );

  test('Administrator sieht alle Wartungen', () async {
    final container = erstelleContainer(testBenutzer);

    final wartungen = await container.read(wartungenProvider.future);

    expect(wartungen, hasLength(1));
    expect(wartungen.single.titel, 'Jahreswartung');
    expect(wartungen.single.status, WartungStatus.geplant);
  });

  test('Techniker sieht nur zugewiesene Wartungen', () async {
    final zugewiesen = erstelleContainer(techniker);
    expect(await zugewiesen.read(wartungenProvider.future), hasLength(1));

    final fremd = erstelleContainer(fremderTechniker);
    expect(await fremd.read(wartungenProvider.future), isEmpty);
  });

  test('legt eine Wartung an und schließt sie ab', () async {
    final container = erstelleContainer(testBenutzer);
    final notifier = container.read(wartungenProvider.notifier);

    await container.read(wartungenProvider.future);

    final fehler = await notifier.anlegen(
      Wartung(
        kundenId: 'kunde-1',
        bereichId: 'bereich-1',
        technikerId: 'techniker-1',
        titel: 'Neue Wartung',
        beschreibung: '',
        startDatum: DateTime(2026, 2, 1),
        endDatum: DateTime(2026, 2, 28),
      ),
    );
    expect(fehler, isNull);

    var wartungen = await container.read(wartungenProvider.future);
    expect(wartungen, hasLength(2));

    final neueId = wartungen.firstWhere((w) => w.titel == 'Neue Wartung').id!;

    final statusFehler = await notifier.statusSetzen(
      neueId,
      WartungStatus.abgeschlossen,
    );
    expect(statusFehler, isNull);

    wartungen = await container.read(wartungenProvider.future);
    expect(
      wartungen.firstWhere((w) => w.id == neueId).status,
      WartungStatus.abgeschlossen,
    );
  });

  test('löscht eine Wartung', () async {
    final container = erstelleContainer(testBenutzer);
    final notifier = container.read(wartungenProvider.notifier);

    await container.read(wartungenProvider.future);

    final fehler = await notifier.loeschen('wartung-1');
    expect(fehler, isNull);

    expect(await container.read(wartungenProvider.future), isEmpty);
  });
}
