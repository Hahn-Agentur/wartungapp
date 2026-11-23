import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/anlagenplan.dart';
import '../models/plan_element.dart';
import '../services/api_client.dart';
import '../services/plan_mapper.dart';
import 'auth_provider.dart';

class AnlagenplanDaten {
  const AnlagenplanDaten({required this.plan, required this.elemente});

  final Anlagenplan plan;
  final List<PlanElement> elemente;
}

final anlagenplanProvider =
    AsyncNotifierProvider.family<
      AnlagenplanNotifier,
      AnlagenplanDaten?,
      String
    >(AnlagenplanNotifier.new);

class AnlagenplanNotifier extends AsyncNotifier<AnlagenplanDaten?> {
  AnlagenplanNotifier(this.bereichId);

  final String bereichId;

  ApiClient get _api => ref.read(apiClientProvider);

  @override
  Future<AnlagenplanDaten?> build() async {
    final benutzer = ref.watch(aktuellerBenutzerProvider);

    if (benutzer == null) return null;

    final plaene = await _api.getJsonListe(
      '/api/anlagenplaene?bereichId=${Uri.encodeQueryComponent(bereichId)}',
    );

    if (plaene.isEmpty) return null;

    final plan = anlagenplanAusApi(plaene.first);
    final planId = plan.id;

    if (planId == null) {
      throw const FormatException('Anlagenplan ohne Server-ID');
    }

    final elemente = await _api.getJsonListe(
      '/api/plan-elemente?planId=${Uri.encodeQueryComponent(planId)}',
    );

    final sortiert = elemente.map(planElementAusApi).toList()
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));

    return AnlagenplanDaten(plan: plan, elemente: sortiert);
  }

  Future<Object?> aktualisieren() async {
    final vorher = state;

    try {
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }

  Future<Object?> anlegen(String name) async {
    final vorher = state;

    try {
      await _api.postJson(
        '/api/anlagenplaene',
        anlagenplanZuApi(
          bereichId,
          Anlagenplan(bereichId: bereichId, name: name),
        ),
      );
      state = AsyncData(await build());
      return null;
    } catch (fehler) {
      state = vorher;
      return fehler;
    }
  }
}
