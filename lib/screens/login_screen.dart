import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/auth_provider.dart';
import '../providers/server_provider.dart';
import '../services/api_client.dart';
import '../widgets/dialogs/server_url_dialog.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwortController = TextEditingController();

  bool _laedt = false;
  bool _passwortSichtbar = false;
  bool _testeVerbindung = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwortController.dispose();
    super.dispose();
  }

  Future<void> _verbindungTesten() async {
    setState(() => _testeVerbindung = true);

    final url = ref.read(serverUrlProvider).value ?? apiBasisUrl;
    final client = ref.read(apiClientProvider);

    try {
      final erreichbar = await client.gesundheitPruefen();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            erreichbar
                ? 'Server erreichbar: $url'
                : 'Server antwortet, meldet aber ein Problem.',
          ),
          backgroundColor: erreichbar ? Colors.green : Colors.orange,
        ),
      );
    } catch (fehler) {
      if (!mounted) return;

      final nachricht = fehler is ApiException
          ? fehler.message
          : 'Verbindung fehlgeschlagen: $fehler';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(nachricht), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _testeVerbindung = false);
    }
  }

  Future<void> _serverUrlAendern() async {
    final aktuelle = ref.read(serverUrlProvider).value ?? apiBasisUrl;

    final neueUrl = await showDialog<String>(
      context: context,
      builder: (dialogContext) => ServerUrlDialog(aktuelleUrl: aktuelle),
    );

    if (!mounted || neueUrl == null) return;

    try {
      final gespeichert = await ref
          .read(serverUrlProvider.notifier)
          .speichern(neueUrl);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Server-Adresse gespeichert: $gespeichert'),
          backgroundColor: Colors.green,
        ),
      );
    } on FormatException catch (fehler) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(fehler.message), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _anmelden() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _laedt = true);

    try {
      await ref
          .read(authProvider.notifier)
          .anmelden(_emailController.text.trim(), _passwortController.text);
    } catch (fehler) {
      if (!mounted) return;

      final nachricht = fehler is ApiException
          ? fehler.message
          : 'Anmeldung fehlgeschlagen: $fehler';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(nachricht), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _laedt = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final aktiveServerUrl = ref.watch(serverUrlProvider).value ?? apiBasisUrl;

    return Scaffold(
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              color: const Color(0xFF123B63),
              padding: const EdgeInsets.all(56),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.precision_manufacturing,
                    size: 72,
                    color: Colors.white,
                  ),
                  SizedBox(height: 28),
                  Text(
                    'WARTUNGSMANAGEMENT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  SizedBox(height: 18),
                  Text(
                    'Anlagen, Komponenten und Wartungshistorie '
                    'zentral auf dem Tablet.',
                    style: TextStyle(color: Colors.white70, fontSize: 18),
                  ),
                  SizedBox(height: 36),
                  Row(
                    children: [
                      Icon(Icons.offline_bolt, color: Colors.white70),
                      SizedBox(width: 10),
                      Text(
                        'Offline-fähig geplant',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(40),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Anmelden',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Melde dich mit deinem Wartungszugang an.',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 32),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                          decoration: const InputDecoration(
                            labelText: 'E-Mail',
                            prefixIcon: Icon(Icons.mail_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (wert) {
                            final text = wert?.trim() ?? '';
                            if (text.isEmpty || !text.contains('@')) {
                              return 'Bitte eine gültige E-Mail eingeben.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        TextFormField(
                          controller: _passwortController,
                          obscureText: !_passwortSichtbar,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _anmelden(),
                          decoration: InputDecoration(
                            labelText: 'Passwort',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              tooltip: _passwortSichtbar
                                  ? 'Passwort verbergen'
                                  : 'Passwort anzeigen',
                              onPressed: () => setState(
                                () => _passwortSichtbar = !_passwortSichtbar,
                              ),
                              icon: Icon(
                                _passwortSichtbar
                                    ? Icons.visibility_off
                                    : Icons.visibility,
                              ),
                            ),
                          ),
                          validator: (wert) => (wert == null || wert.isEmpty)
                              ? 'Bitte das Passwort eingeben.'
                              : null,
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: _laedt ? null : _anmelden,
                            icon: _laedt
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.login),
                            label: Text(
                              _laedt ? 'Anmeldung läuft ...' : 'Anmelden',
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'API: $aktiveServerUrl',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          children: [
                            TextButton.icon(
                              onPressed: _testeVerbindung
                                  ? null
                                  : _verbindungTesten,
                              icon: _testeVerbindung
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.wifi_tethering, size: 18),
                              label: const Text('Verbindung testen'),
                            ),
                            TextButton.icon(
                              onPressed: _serverUrlAendern,
                              icon: const Icon(Icons.dns_outlined, size: 18),
                              label: const Text('Server-Adresse'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
