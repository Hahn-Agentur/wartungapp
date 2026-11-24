import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartungs_app/core/theme.dart';

void main() {
  test('baut Light- und Dark-Theme', () {
    final hell = AppTheme.hell;
    final dunkel = AppTheme.dunkel;

    expect(hell.useMaterial3, isTrue);
    expect(hell.colorScheme.brightness, Brightness.light);
    expect(dunkel.colorScheme.brightness, Brightness.dark);

    // Flache Karten mit Rahmen statt Schatten.
    expect(hell.cardTheme.elevation, 0);
    expect(dunkel.cardTheme.elevation, 0);

    // Neutrale, aber unterschiedliche Oberflächen.
    expect(dunkel.scaffoldBackgroundColor, isNot(hell.scaffoldBackgroundColor));
  });
}
