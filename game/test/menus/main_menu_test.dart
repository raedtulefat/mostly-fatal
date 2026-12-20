import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/menus/hanging_title.dart';
import 'package:mostly_fatal/menus/main_menu_overlay.dart';
import 'package:mostly_fatal/menus/reception_clerk.dart';
import 'package:mostly_fatal/menus/reception_dust.dart';
import 'package:mostly_fatal/menus/reception_torch.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

void main() {
  testWidgets(
    'the clerk stays on the ledger and the torch fits the portrait crop',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final size in [
        const Size(320, 568),
        const Size(393, 852),
        const Size(440, 956),
        const Size(844, 390),
        const Size(1024, 768),
      ]) {
        tester.view.physicalSize = size;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  padding: const EdgeInsets.only(top: 48, bottom: 28),
                  disableAnimations: true,
                ),
                child: MainMenuOverlay(
                  game: ShellGame(),
                  onSettingsTap: () {},
                  onAdminSettingsTap: () {},
                  runWithLoading: <T>(Future<T> Function() task) async => null,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final scene = tester.getRect(
          find.byWidgetPredicate(
            (w) =>
                w is Image &&
                w.image == const AssetImage('assets/menu/reception.png'),
          ),
        );
        final clerk = tester.getRect(find.byType(ReceptionClerk));
        final sign = tester.getRect(find.byType(HangingTitle));
        expect(clerk.center.dx, closeTo(scene.center.dx, .01));
        expect(scene.top, closeTo(0, .01));
        final paintingHeight = scene.width * 941 / 1672;
        final ceiling = scene.height - paintingHeight;
        expect(ceiling, greaterThanOrEqualTo(47.99));
        expect(scene.left + scene.width * 550 / 1672, greaterThan(0));
        expect(clerk.width / paintingHeight, closeTo(300 / 941, .0001));
        // The top of the skull in the sprite is below the hanging sign.
        expect(clerk.top + clerk.height * .18, greaterThan(sign.bottom));
        // Both hands reach the open pages at 44% of the painting's height.
        expect(
          clerk.top + clerk.height * .92,
          closeTo(ceiling + paintingHeight * .44, 1),
        );
        expect(
          clerk.bottom,
          lessThan(tester.getTopLeft(find.text('Start New Run')).dy),
        );
        expect(tester.takeException(), isNull);
      }
    },
  );

  test('dust falls in curves and brightens near the flame', () {
    final dust = ReceptionDust();
    List<({Offset position, double alpha})> sample(
      double seconds,
      double power,
    ) {
      final canvas = TestRecordingCanvas();
      dust.paint(canvas, seconds: seconds, firelight: power);
      final motes = <({Offset position, double alpha})>[];
      var position = Offset.zero;
      for (final record in canvas.invocations) {
        final call = record.invocation;
        final args = call.positionalArguments;
        if (call.memberName == #translate) {
          position = Offset(args[0] as double, args[1] as double);
        } else if (call.memberName == #drawCircle) {
          motes.add((position: position, alpha: (args.last as Paint).color.a));
        }
      }
      return motes;
    }

    final dim = sample(0, 0);
    final bright = sample(0, 1);
    final next = sample(1 / 24, 0);
    final middle = sample(4, 0);
    final end = sample(8, 0);
    final hour = sample(3600, 0);
    expect(dim, isNotEmpty);
    for (final frame in [bright, next, middle, end, hour]) {
      expect(frame, hasLength(dim.length));
    }

    var curved = 0;
    var sideways = 0.0;
    final near = <double>[];
    final far = <double>[];
    for (var i = 0; i < dim.length; i++) {
      final start = dim[i].position;
      expect(bright[i].position, start);
      final gain = bright[i].alpha - dim[i].alpha;
      expect(gain, greaterThanOrEqualTo(0));
      if ((start - const Offset(602, 224)).distance < 140) near.add(gain);
      if (start.dx > 1050) far.add(gain);

      final step = next[i].position.dy - start.dy;
      if (step < 0) {
        // The return to the top must be invisible on both frames.
        expect(dim[i].alpha, 0);
        expect(next[i].alpha, 0);
      } else {
        expect(step * 24, inInclusiveRange(1, 7));
      }
      expect(ReceptionDust.bounds.contains(hour[i].position), isTrue);
      final travel = end[i].position - start;
      sideways += travel.dx;
      // Only measure curves within a single descent.
      if (travel.dy < 0) continue;
      expect(travel.dy, inInclusiveRange(8, 56));
      // Compare the actual midpoint with a straight line at the same height.
      final mid = middle[i].position - start;
      final straightX = travel.dx * mid.dy / travel.dy;
      if ((mid.dx - straightX).abs() > .5) curved++;
    }
    expect(curved, greaterThan(dim.length / 2));
    expect((sideways / dim.length).abs(), lessThan(1));
    double mean(List<double> values) =>
        values.reduce((a, b) => a + b) / values.length;
    expect(mean(near), greaterThan(mean(far) * 3));
  });

  testWidgets(
    'the flame lights the wall and the dust pauses with Reduce Motion',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(620, 390);
      addTearDown(tester.view.reset);
      const asset = AssetImage('assets/menu/reception.png');
      final key = GlobalKey();
      await tester.pumpWidget(SizedBox(key: key));
      // The browser widget runner serves only the test directory. Exercise
      // the moving layer against a plain wall there and the real art on VM.
      final Widget painting;
      if (kIsWeb) {
        painting = ReceptionTorch.overPainting(
          key.currentContext!,
          const ColoredBox(color: Color(0xff35200b)),
          0,
          true,
        );
      } else {
        await tester.runAsync(() => precacheImage(asset, key.currentContext!));
        painting = const Image(
          image: asset,
          frameBuilder: ReceptionTorch.overPainting,
        );
      }

      // Look at the wall, bowl, arches and desk at source resolution.
      Future<void> show({
        bool reduced = false,
        bool enabled = true,
        bool artOnly = false,
      }) async {
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: TickerMode(
              enabled: enabled,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: RepaintBoundary(
                  key: key,
                  child: Stack(
                    children: [
                      Positioned(
                        left: -430,
                        top: -90,
                        width: 1672,
                        height: 941,
                        child: artOnly ? const Image(image: asset) : painting,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(
          find.byType(ReceptionTorch),
          artOnly ? findsNothing : findsOneWidget,
        );
      }

      Future<ByteData> capture() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(key),
        );
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            return await image.toByteData();
          } finally {
            image.dispose();
          }
        });
        return bytes!;
      }

      int pixel(int x, int y) => ((y - 90) * 620 + x - 430) * 4;
      if (!kIsWeb) {
        // No fixed specks in the painting underneath the moving layer.
        await show(artOnly: true);
        final bare = await capture();
        for (final p in [pixel(691, 244), pixel(786, 277), pixel(910, 266)]) {
          expect(bare.getUint8(p), lessThan(95));
        }
      }
      await show();
      await tester.pump(const Duration(milliseconds: 585));
      final tall = await capture();
      await tester.pump(const Duration(milliseconds: 1415));
      final low = await capture();
      // Bright tip and reflected light rise together. The core meets the
      // same rim in both frames and the book stays still.
      for (final p in [pixel(600, 191), pixel(544, 260)]) {
        expect(tall.getUint8(p), greaterThan(low.getUint8(p) + 16));
      }
      for (final frame in [tall, low]) {
        expect(frame.getUint8(pixel(601, 261) + 1), greaterThan(220));
      }
      expect(tall.getUint32(pixel(808, 401)), low.getUint32(pixel(808, 401)));
      // Only dust moves in the right arch, beyond the torch's halo.
      var changed = 0;
      for (var y = 160; y < 330; y++) {
        for (var x = 900; x < 1048; x++) {
          final p = pixel(x, y);
          if (tall.getUint32(p) != low.getUint32(p)) changed++;
        }
      }
      expect(changed, inInclusiveRange(5, 1000));
      await show(enabled: false);
      expect(tester.binding.transientCallbackCount, 0);
      await show(reduced: true);
      final still = await capture();
      expect(still.getUint8(pixel(601, 261) + 1), greaterThan(220));
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.transientCallbackCount, 0);
      expect(
        (await capture()).buffer.asUint8List(),
        still.buffer.asUint8List(),
      );
      await show();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
    },
  );

  testWidgets(
    'the carved sheet fits above the keyboard and returns a selection',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: SizedBox())),
      );
      final root = tester.element(find.byType(Scaffold));
      final choice = showGameSheet<String>(
        context: root,
        title: 'Select model',
        builder: (context) => ListView(
          shrinkWrap: true,
          children: [
            for (int i = 1; i <= 8; i++)
              ListTile(
                title: Text('Option $i', style: modalCopy),
                onTap: () => Navigator.pop(context, '$i'),
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      final panel = find.byType(StonePanel);
      expect(panel, findsOneWidget);
      expect(tester.getBottomRight(panel).dy, lessThanOrEqualTo(308));
      expect(Theme.of(tester.element(panel)).brightness, Brightness.dark);
      await tester.scrollUntilVisible(
        find.text('Option 8'),
        125,
        scrollable: find.descendant(
          of: panel,
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Option 8'));
      await tester.pumpAndSettle();
      expect(await choice, '8');
      expect(find.byType(StonePanel), findsNothing);
    },
  );

  testWidgets('Reduce Motion stops the sign and ignores nudges', (
    tester,
  ) async {
    Widget sign(bool reduced) => MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 390,
          height: 240,
          child: HangingTitle(topInset: 32),
        ),
      ),
    );
    await tester.pumpWidget(sign(false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(sign(true));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(HangingTitle), warnIfMissed: false);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('Main menu groups records and only enables available actions', (
    tester,
  ) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MainMenuOverlay(
            game: ShellGame(),
            onSettingsTap: () => calls.add('Settings'),
            onAdminSettingsTap: () => calls.add('Admin Settings'),
            runWithLoading: <T>(Future<T> Function() task) async {
              calls.add('Start New Run');
              return null;
            },
          ),
        ),
      ),
    );
    final title = find.bySemanticsLabel(
      'Mostly Fatal. An Entirely Avoidable Adventure',
    );
    expect(title, findsOneWidget);
    expect(
      tester.getBottomLeft(title).dy,
      lessThan(tester.getTopLeft(find.text('Start New Run')).dy),
    );
    final buttons = tester
        .widgetList<PixelBorderButton>(find.byType(PixelBorderButton))
        .toList();
    expect(buttons.map((b) => b.label), [
      'Start New Run',
      'Continue',
      'How to Play',
      'Records',
      'Daily Misfortune',
      'Settings',
      'Admin Settings',
    ]);
    const enabled = ['Start New Run', 'Settings', 'Admin Settings'];
    for (final button in buttons) {
      expect(button.onPressed != null, enabled.contains(button.label));
      expect(button.fillColor, buttons.first.fillColor);
      final target = find.text(button.label);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
    }
    expect(calls, enabled);
  });
}
