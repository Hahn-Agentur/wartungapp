import 'package:flutter/services.dart';

/// Zentrale Steuerung der Bildschirm-Orientierung.
///
/// Die App erlaubt standardmäßig freie Drehung. Einzelne Screens (z. B. der
/// Anlagenplan-Editor) können vorübergehend Querformat erzwingen und danach
/// den Standard wiederherstellen.
///
/// Wichtig: Auf Android 16 (targetSdk 36) werden Orientierungs-Wünsche auf
/// großen Displays nur berücksichtigt, wenn im Manifest das Opt-out
/// `PROPERTY_COMPAT_ALLOW_RESTRICTED_RESIZABILITY` gesetzt ist.
abstract final class AppOrientation {
  /// App-Standard: freie Drehung in alle Richtungen.
  static const standard = <DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  /// Querformat (beide Richtungen).
  static const querformat = <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static Future<void> stelleStandardWiederHer() =>
      SystemChrome.setPreferredOrientations(standard);

  static Future<void> erzwingeQuerformat() =>
      SystemChrome.setPreferredOrientations(querformat);
}
