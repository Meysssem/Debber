import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fixtures.dart';

void main() {
  testWidgets('Accueil → Planning → changement de repas → courses', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    await t.runAsync(() async {
      for (final font in ['DM Sans', 'Fredoka']) {
        final loader = FontLoader(font)
          ..addFont(rootBundle.load('fonts/${font.replaceAll(" ", "")}.ttf'));
        await loader.load();
      }
    });
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: exampleApp()));
    Future<void> shot(String name) async {
      await t.pumpAndSettle();
      if (!const bool.fromEnvironment('CAPTURE')) return;
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 450));
      });
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final img =
            await (key.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final png = await img.toByteData(format: ui.ImageByteFormat.png);
        File('.sdk/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        img.dispose();
      });
    }

    Future<void> hit(Finder f) async {
      await t.ensureVisible(f.first);
      await t.pumpAndSettle();
      await t.tap(f.first);
      await t.pumpAndSettle();
    }

    await shot('home');
    await hit(find.text('Voir tout le planning'));
    await shot('plan');
    await hit(find.text('Changer un plat'));
    await shot('change');
    final button = find.textContaining('Remplacer par');
    await t.ensureVisible(button);
    await hit(button);
    await shot('proposal');
    await hit(find.text('Confirmer le remplacement'));
    expect(find.text('Chorba frik'), findsNothing);
    await hit(find.byTooltip('Courses'));
    await shot('list');
    await hit(find.text('Par recette'));
    await hit(find.text('Par magasin'));
    await hit(find.byTooltip('Garde-manger'));
    await shot('pantry');
    await hit(find.byTooltip('Accueil'));
    await hit(find.text('Bonjour, Samia'));
    await shot('profile');
  });
}
