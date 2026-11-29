import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Zeigt den QR-Code einer Anlage an.
///
/// Bewusst [Dialog] statt [AlertDialog]: `AlertDialog` berechnet intrinsische
/// Maße (`IntrinsicWidth`), was `QrImageView` (nutzt intern `LayoutBuilder`)
/// nicht unterstützt und einen Layout-Fehler auslösen würde.
class QrAnzeigeDialog extends StatelessWidget {
  const QrAnzeigeDialog({
    super.key,
    required this.titel,
    required this.untertitel,
    required this.link,
    this.onEtikettDrucken,
  });

  final String titel;
  final String untertitel;
  final String link;

  /// Optional: öffnet den Etikett-Dialog (falls gesetzt).
  final VoidCallback? onEtikettDrucken;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'QR-Code',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: QrImageView(
                  data: link,
                  version: QrVersions.auto,
                  size: 240,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                titel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                untertitel,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              SelectableText(
                link,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onEtikettDrucken != null)
                    OutlinedButton.icon(
                      onPressed: onEtikettDrucken,
                      icon: const Icon(Icons.label_outline),
                      label: const Text('Etikett drucken'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Schließen'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
