import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/menus/card_layers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final loader = FontLoader('Crimson Pro')
      ..addFont(
        rootBundle.load('assets/fonts/crimsonpro/CrimsonPro-Variable.ttf'),
      );
    await loader.load();
  });
  testWidgets('Approved captions fit within two lines of Crimson Pro', (
    tester,
  ) async {
    for (final entry in cardDetails.entries) {
      final card = entry.value;
      expect(card.flavour.trim(), isNotEmpty, reason: card.title);
      await tester.pumpWidget(
        MaterialApp(
          home: LayeredCard(
            background: backgroundForAsset(entry.key),
            frame: defaultFrames[backgroundForAsset(entry.key)],
            details: card,
            overlays: const {CardOverlay.title, CardOverlay.flavour},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final caption = find.byWidgetPredicate(
        (widget) => widget is Text && widget.semanticsLabel == card.flavour,
      );
      final label = tester.widget<Text>(caption);
      expect(label.style?.fontFamily, 'Crimson Pro');
      expect(
        tester.widget<Text>(find.text(card.title)).style?.fontFamily,
        'mostly-fatal',
      );
      expect(label.style?.fontSize, 53);
      expect(label.maxLines, 2);
      expect(label.data!.replaceAll('\n', ' '), card.flavour);
      expect(label.data!.split('\n').length, lessThanOrEqualTo(2));
      expect(tester.widget<Text>(find.text(card.title)).style?.fontSize, 110);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: caption, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse, reason: card.title);
      expect(paragraph.size.height, lessThanOrEqualTo(148), reason: card.title);
    }
  });

  testWidgets('Caption reflows and follows the divider as the title grows', (
    tester,
  ) async {
    final card = monsterDetails['assets/cards/assets/monsters/giant-bat.png']!;
    final divider = find.byKey(const ValueKey('slab-divider'));
    final caption = find.text(card.flavour);
    Future<double> preview(double title, double flavour) async {
      await tester.pumpWidget(
        MaterialApp(
          home: LayeredCard(
            background: enemyBackground,
            frame: monsterFrame,
            details: card,
            overlays: const {CardOverlay.title, CardOverlay.flavour},
            sizes: {
              ...defaultCardSizes,
              CardOverlay.title: title,
              CardOverlay.flavour: flavour,
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: caption, matching: find.byType(RichText)),
      );
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(
        tester.getBottomLeft(find.text(card.title)).dy,
        lessThanOrEqualTo(tester.getTopLeft(divider).dy + 0.01),
      );
      expect(
        tester.getBottomLeft(divider).dy,
        lessThanOrEqualTo(tester.getTopLeft(caption).dy + 0.01),
      );
      return paragraph.size.height / flavour;
    }

    expect(await preview(40, 24), lessThan(1.2));
    final firstDivider = tester.getCenter(divider).dy;
    final firstCaption = tester.getCenter(caption).dy;
    await preview(160, 24);
    expect(tester.getCenter(divider).dy, greaterThan(firstDivider));
    expect(tester.getCenter(caption).dy, greaterThan(firstCaption));
    expect(await preview(160, 96), greaterThan(1.8));
    expect(await preview(110, 24), lessThan(1.2));
  });
}
