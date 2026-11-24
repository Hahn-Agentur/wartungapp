import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../models/bericht.dart';

class BerichtFotoKachel extends StatelessWidget {
  const BerichtFotoKachel({
    super.key,
    required this.foto,
    required this.onOeffnen,
    this.bild,
  });

  final BerichtFoto foto;
  final VoidCallback onOeffnen;

  /// Optionaler Bildanbieter, z. B. für Tests.
  final ImageProvider? bild;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onOeffnen,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 144,
                height: 144,
                child: Image(
                  image: bild ?? FileImage(File(foto.pfad)),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: scheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: scheme.onSurfaceVariant,
                      size: 48,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Text(
                foto.beschreibung.isEmpty ? 'Foto' : foto.beschreibung,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}
