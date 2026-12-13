import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../models/bericht.dart';
import '../providers/bericht_provider.dart';

class BerichtFotoKachel extends ConsumerStatefulWidget {
  const BerichtFotoKachel({
    super.key,
    required this.foto,
    required this.onOeffnen,
    this.komponenteId = '',
    this.bild,
  });

  final BerichtFoto foto;
  final VoidCallback onOeffnen;
  final String komponenteId;

  /// Optionaler Bildanbieter, z. B. für Tests.
  final ImageProvider? bild;

  @override
  ConsumerState<BerichtFotoKachel> createState() => _BerichtFotoKachelState();
}

class _BerichtFotoKachelState extends ConsumerState<BerichtFotoKachel> {
  late Future<ImageProvider?> _bild;

  @override
  void initState() {
    super.initState();
    _bild = _lade();
  }

  Future<ImageProvider?> _lade() async {
    final vorgegeben = widget.bild;
    if (vorgegeben != null) return vorgegeben;

    final datei = await ref
        .read(berichtFotoResolverProvider)
        .loese(widget.foto, komponenteId: widget.komponenteId);

    return datei == null ? null : FileImage(datei);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: widget.onOeffnen,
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
                child: FutureBuilder<ImageProvider?>(
                  future: _bild,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return _platzhalter(
                        scheme,
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }

                    final image = snapshot.data;
                    if (image == null) return _fehlbild(scheme);

                    return Image(
                      image: image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _fehlbild(scheme),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 24),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Text(
                widget.foto.beschreibung.isEmpty
                    ? 'Foto'
                    : widget.foto.beschreibung,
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

  Widget _fehlbild(ColorScheme scheme) {
    return _platzhalter(
      scheme,
      Icon(
        Icons.broken_image_outlined,
        color: scheme.onSurfaceVariant,
        size: 48,
      ),
    );
  }

  Widget _platzhalter(ColorScheme scheme, Widget child) {
    return Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// Zeitraum eines Berichts als Datum (ohne Uhrzeit).
String zeitraumText(Bericht bericht) {
  final von = bericht.zeitraumVon;
  final bis = bericht.zeitraumBis;

  if (von == null && bis == null) return 'Gesamter Zeitraum';
  if (von != null && bis != null) {
    return '${formatiereDatum(von)} – ${formatiereDatum(bis)}';
  }
  if (von != null) return 'ab ${formatiereDatum(von)}';

  return 'bis ${formatiereDatum(bis)}';
}
