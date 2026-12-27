import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/status_farben.dart';
import 'core/orientation.dart';
import 'core/theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/hauptseite.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Unbehandelte Fehler protokollieren, das Standardverhalten (Red Screen im
  // Debug, Abbruchmeldung) aber beibehalten.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Flutter-Fehler: ${details.exception}');
  };
  WidgetsBinding.instance.platformDispatcher.onError = (fehler, stack) {
    debugPrint('Nicht abgefangener Fehler: $fehler');
    return false;
  };

  // App-Standard: freie Drehung. Einzelne Screens erzwingen bei Bedarf
  // Querformat (siehe AppOrientation).
  await AppOrientation.stelleStandardWiederHer();

  runApp(const ProviderScope(child: WartungsApp()));
}

class WartungsApp extends ConsumerWidget {
  const WartungsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Wartungsmanagement',
      locale: const Locale('de'),
      supportedLocales: const [Locale('de')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: AppTheme.hell,
      darkTheme: AppTheme.dunkel,
      themeMode: themeMode,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return auth.when(
      loading: () => const _LadeSeite(),
      error: (fehler, _) => _FehlerSeite(
        fehler: fehler,
        erneutVersuchen: () =>
            ref.read(authProvider.notifier).erneutVersuchen(),
      ),
      data: (benutzer) =>
          benutzer == null ? const LoginScreen() : const Hauptseite(),
    );
  }
}

class _LadeSeite extends StatelessWidget {
  const _LadeSeite();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.build_circle_outlined,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              const Text('Anmeldung wird geprüft ...'),
            ],
          ),
        ),
      ),
    );
  }
}

class _FehlerSeite extends StatelessWidget {
  const _FehlerSeite({required this.fehler, required this.erneutVersuchen});

  final Object fehler;
  final VoidCallback erneutVersuchen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off, size: 56, color: farbeGefahr),
                  const SizedBox(height: 16),
                  const Text(
                    'Backend nicht erreichbar',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text('$fehler', textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: erneutVersuchen,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Erneut versuchen'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
