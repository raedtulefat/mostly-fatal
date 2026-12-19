import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/menus/button_builder.dart';
import 'package:mostly_fatal/menus/launch_message.dart';
import 'package:mostly_fatal/menus/menu_overlay.dart';
import 'package:mostly_fatal/menus/settings_menu.dart';
import 'package:mostly_fatal/ui/modal.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';
import 'package:mostly_fatal/ui/slab_sheet.dart';
import 'package:mostly_fatal/ui/stone.dart';
import 'package:mostly_fatal/ui/stone_slider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('fresh visits use the locked pre-rendered pattern', () {
    final settings = StoneSettings();
    expect(settings.dynamicSlabs, isFalse);
    expect(settings.seed, 737861);
    expect(settings.locked, isTrue);
    final original = settings.buttonSeed('Settings');
    expect(settings.buttonSeed('Admin Settings'), isNot(original));
    settings.beginVisit();
    settings.reroll();
    expect(settings.buttonSeed('Settings'), original);
    settings.change(Carving.rough, 82);
    settings.reset();
    expect(settings[Carving.rough], Carving.rough.initial);
    expect(settings.buttonSeed('Settings'), original);
  });
  testWidgets(
    'stone keeps its identity across presses, resizing and disabling',
    (tester) async {
      int calls = 0;
      Widget button(double width, bool enabled) => MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: PixelBorderButton(
              label: 'Settings',
              onPressed: enabled ? () => calls++ : null,
            ),
          ),
        ),
      );
      await tester.pumpWidget(button(310, true));
      StonePainter painter() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<StonePainter>()
          .single;
      final seed = painter().seed;
      final target = find.byType(PixelBorderButton);
      final press = await tester.startGesture(
        tester.getTopLeft(target) + const Offset(1, 1),
      );
      await tester.pump(const Duration(milliseconds: 150));
      expect(painter().pressed, isTrue);
      expect(painter().seed, seed);
      await press.up();
      await tester.pumpWidget(button(180, false));
      expect(painter().seed, seed);
      expect(painter().enabled, isFalse);
      await tester.tap(target, warnIfMissed: false);
      expect(calls, 1);
    },
  );
  testWidgets('builder works in a narrow admin panel', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 260, height: 340, child: ButtonBuilderTab()),
        ),
      ),
    );
    final lock = find.byKey(const ValueKey('lock-seed'));
    final roll = find.widgetWithText(PixelBorderButton, 'Roll new seed');
    expect(find.text('Seed 737861'), findsOneWidget);
    expect(tester.widget<Switch>(lock).value, isTrue);
    expect(tester.widget<PixelBorderButton>(roll).onPressed, isNull);
    await tester.tap(lock);
    await tester.pumpAndSettle();
    expect(stone.locked, isFalse);
    expect(tester.widget<PixelBorderButton>(roll).onPressed, isNotNull);
    await tester.tap(lock);
    await tester.pumpAndSettle();
    expect(stone.locked, isTrue);
  });

  testWidgets('Settings sliders paint one shared stone and two solid tracks', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final original = secondsPerWord.value;
    addTearDown(() => secondsPerWord.value = original);
    // The Chrome widget test server only serves the test directory.
    final image = kIsWeb
        ? await tester.runAsync(() => createTestImage(width: 168, height: 168))
        : await tester.runAsync(loadSliderStone);
    expect(image, isNotNull);
    addTearDown(image!.dispose);
    final theme = stoneSliderTheme(image);
    expect(
      theme.thumbShape!.getPreferredSize(true, true),
      const Size.square(38),
    );
    expect(
      theme.activeTrackColor!.computeLuminance(),
      greaterThan(StonePainter.disabledFace.computeLuminance()),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(sliderTheme: theme),
        home: const Scaffold(
          body: Column(
            children: [
              ReadingSpeedControl(),
              Expanded(child: ButtonBuilderTab()),
            ],
          ),
        ),
      ),
    );
    final sliders = find.byType(Slider);
    expect(sliders.evaluate().length, greaterThan(1));
    for (final slider in tester.renderObjectList<RenderBox>(sliders)) {
      final canvas = TestRecordingCanvas();
      slider.paint(TestRecordingPaintingContext(canvas), Offset.zero);
      final calls = canvas.invocations.map((call) => call.invocation);
      final tracks =
          calls
              .where((call) => call.memberName == #drawRRect)
              .map((call) => call.positionalArguments)
              .map(
                (args) => (
                  args.first as RRect,
                  (args.last as Paint).color.toARGB32(),
                ),
              )
              .toList()
            ..sort((a, b) => a.$1.left.compareTo(b.$1.left));
      expect(tracks.map((track) => track.$2), [
        0xff8d8378,
        Colors.white.toARGB32(),
      ]);
      expect(tracks.first.$1.height, greaterThan(tracks.last.$1.height));
      final stone = calls.singleWhere(
        (call) => call.memberName == #drawImageRect,
      );
      expect(stone.positionalArguments.first, same(image));
    }
    await tester.tap(sliders.first);
    await tester.pumpAndSettle();
    expect(secondsPerWord.value, closeTo(.6, .001));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('launchSecondsPerWord'), secondsPerWord.value);
  });

  testWidgets('Tab reaches the speed slider over a focused game', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final original = secondsPerWord.value;
    addTearDown(() => secondsPerWord.value = original);
    Widget screen({required bool open}) => MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            Focus(
              autofocus: true,
              onKeyEvent: (_, _) => KeyEventResult.handled,
              child: const SizedBox.expand(),
            ),
            if (open)
              SettingsMenu(
                game: ShellGame(),
                developerMode: false,
                debugEnabled: false,
                showPrompt: false,
                onSettingChanged: (_, _) {},
                onRequestClose: () {},
                runWithLoading: <T>(task) => task(),
              ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(screen(open: false));
    await tester.pump();
    await tester.pumpWidget(screen(open: true));
    if (kIsWeb) {
      await tester.tap(find.text('Config'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
    }
    final control = find.descendant(
      of: find.byType(Slider),
      matching: find.byType(FocusableActionDetector),
    );
    bool focused() =>
        tester.widget<FocusableActionDetector>(control).focusNode!.hasFocus;
    for (var i = 0; i < 8 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(focused(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(secondsPerWord.value, closeTo(original + .05, .001));
  });

  test('Obsidian edges stay cool while button edges stay gold', () {
    stone.setDynamicSlabs(true);
    addTearDown(() => stone.setDynamicSlabs(false));
    List<Color> edgeColours(StonePainter painter) {
      final canvas = TestRecordingCanvas();
      painter.paint(canvas, const Size(320, 160));
      return canvas.invocations
          .map((call) => call.invocation)
          .where((call) => call.memberName == #drawPath)
          .map((call) => call.positionalArguments.last as Paint)
          .where((paint) => paint.shader == null)
          .map((paint) => paint.color)
          .toList();
    }

    final frame = edgeColours(StonePainter.modal(42));
    final button = edgeColours(StonePainter(42, true, false, false, null));
    expect(frame, isNotEmpty);
    expect(button, isNotEmpty);
    expect(frame.every((c) => c.b > c.r && c.b >= c.g), isTrue);
    expect(button.every((c) => c.r > c.b && c.r >= c.g), isTrue);
  });

  testWidgets('Menu frames follow the live carving and keep their own seed', (
    tester,
  ) async {
    stone.setDynamicSlabs(true);
    addTearDown(() => stone.setDynamicSlabs(false));
    final originalBevel = stone[Carving.bevel];
    addTearDown(() => stone.change(Carving.bevel, originalBevel));
    Widget panel(double width) => MaterialApp(
      home: Scaffold(
        body: Modal(
          title: 'Settings',
          maxWidth: width,
          onClose: () {},
          child: const SizedBox(width: double.infinity, height: 200),
        ),
      ),
    );
    await tester.pumpWidget(panel(300));
    final frame = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is StonePainter,
    );
    StonePainter painter() =>
        tester.widget<CustomPaint>(frame).painter! as StonePainter;
    final first = painter();
    expect(first.isModal, isTrue);
    expect(first.pressed, isFalse);
    expect(first.seed, isNot(stone.buttonSeed('Settings')));
    expect(tester.getSize(frame).width, 300);
    await tester.pumpWidget(panel(520));
    expect(tester.getSize(frame).width, 520);
    expect(painter().seed, first.seed);
    expect(painter().shouldRepaint(first), isFalse);
    stone.change(Carving.bevel, Carving.bevel.limit);
    await tester.pump();
    expect(painter().seed, first.seed);
    expect(painter().shouldRepaint(first), isTrue);
  });

  testWidgets(
    'Game Menu and both settings panels use carved, dismissible frames',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final game = ShellGame();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(844, 390);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: MenuOverlay(game: game)),
        ),
      );
      // Frame changes are immediate. The web gallery may still be loading.
      await tester.pump();
      final modal = find.byType(Modal);
      if (kIsWeb) {
        // Web launches directly into the Card Builder.
        await tester.tapAt(const Offset(4, 120));
        await tester.pump();
      } else {
        // Let the default developer run finish loading before opening a menu.
        await tester.pump(const Duration(seconds: 1));
      }
      final seeds = <String, int>{};
      void checkPanel(String title) {
        expect(tester.widget<Modal>(modal).title, title);
        final painter = tester
            .widgetList<CustomPaint>(
              find.descendant(of: modal, matching: find.byType(CustomPaint)),
            )
            .map((widget) => widget.painter)
            .whereType<StonePainter>()
            .singleWhere((painter) => painter.isModal);
        expect(painter.seed, seeds.putIfAbsent(title, () => painter.seed));
      }

      for (final title in ['Settings', 'Admin Settings']) {
        game.setDebugMenuVisible(true);
        await tester.pump();
        checkPanel('Game Menu');
        final action = find.descendant(of: modal, matching: find.text(title));
        await tester.tap(action);
        await tester.pump();
        checkPanel(title);
        await tester.tap(
          find.descendant(of: modal, matching: find.text(title)),
        );
        await tester.pump();
        checkPanel(title);
        await tester.tapAt(const Offset(4, 120));
        await tester.pump();
        expect(modal, findsNothing);
      }
      expect(seeds.values.toSet(), hasLength(3));

      tester.view.physicalSize = const Size(568, 280);
      game.setDebugMenuVisible(true);
      await tester.pump();
      checkPanel('Game Menu');
      final lastAction = find.descendant(
        of: modal,
        matching: find.text('Admin Settings'),
      );
      expect(lastAction.hitTestable(), findsNothing);
      await tester.ensureVisible(lastAction);
      await tester.pump();
      expect(lastAction.hitTestable(), findsOneWidget);
      await tester.tap(lastAction);
      await tester.pump();
      checkPanel('Admin Settings');
    },
  );

  testWidgets('Dynamic slabs change on activation and respect the seed lock', (
    tester,
  ) async {
    stone.lock(false);
    stone.setDynamicSlabs(true);
    addTearDown(() {
      stone.lock(true);
      stone.setDynamicSlabs(false);
    });
    Widget page() => MaterialApp(
      home: Scaffold(
        body: Modal(
          title: 'Settings',
          onClose: () {},
          child: PixelBorderButton(label: 'Test', onPressed: () {}),
        ),
      ),
    );
    StonePainter findStone({bool modal = false}) => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<StonePainter>()
        .singleWhere((p) => p.isModal == modal);
    await tester.pumpWidget(page());
    final first = findStone().seed;
    final frame = findStone(modal: true).seed;
    await tester.tap(find.byType(PixelBorderButton));
    await tester.pump();
    expect(findStone().seed, isNot(first));
    expect(findStone(modal: true).seed, frame);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(page());
    expect(findStone(modal: true).seed, isNot(frame));
    stone.lock(true);
    await tester.pump();
    final locked = findStone().seed;
    final before = StonePainter.debugGenerations;
    final press = await tester.startGesture(
      tester.getCenter(find.byType(PixelBorderButton)),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await press.up();
    await tester.pump();
    expect(findStone().seed, locked);
    expect(StonePainter.debugGenerations - before, 2);
  });

  testWidgets(
    'Mode changes preserve the default lock and an explicit unlock on reload',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final settings = StoneSettings();
      addTearDown(settings.dispose);
      await tester.runAsync(settings.load);
      settings.setDynamicSlabs(true);
      await tester.runAsync(settings.load);
      settings.beginVisit();
      expect(settings.dynamicSlabs, isTrue);
      expect(settings.locked, isTrue);
      expect(settings.seed, 737861);
      settings.lock(false);
      await tester.runAsync(settings.load);
      expect(settings.dynamicSlabs, isTrue);
      expect(settings.locked, isFalse);
      settings.setDynamicSlabs(false);
      await tester.runAsync(settings.load);
      expect(settings.dynamicSlabs, isFalse);
      expect(settings.locked, isFalse);
    },
    skip: kIsWeb,
  );

  testWidgets(
    'Existing locked seeds, unlocked references and live modes take priority',
    (tester) async {
      final settings = StoneSettings();
      addTearDown(settings.dispose);
      SharedPreferences.setMockInitialValues({
        'stone.seed': 123456,
        'stone.referenceSeed': 654321,
        'stone.edge': 19,
      });
      await tester.runAsync(settings.load);
      expect(settings.locked, isTrue);
      expect(settings.seed, 123456);
      expect(settings[Carving.edge], 19);
      SharedPreferences.setMockInitialValues({'stone.referenceSeed': 654321});
      await tester.runAsync(settings.load);
      expect(settings.locked, isFalse);
      expect(settings.seed, 654321);
      SharedPreferences.setMockInitialValues({'stone.dynamicSlabs': true});
      await tester.runAsync(settings.load);
      expect(settings.dynamicSlabs, isTrue);
      expect(settings.locked, isFalse);
    },
    skip: kIsWeb,
  );

  testWidgets(
    'Saved slab mode uses the sheet for new sizes, states and seeds',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      addTearDown(() async {
        SharedPreferences.setMockInitialValues({});
        await stone.load();
      });
      final before = StonePainter.debugGenerations;
      await tester.runAsync(stone.load);
      expect(stone.dynamicSlabs, isFalse);
      expect(stone.locked, isTrue);
      expect(stone.seed, 737861);
      stone.beginVisit();
      expect(stone.seed, 737861);
      final sheetDraws = StonePainter.debugReferences;
      final images = <ui.Image>{};
      for (final painter in [
        StonePainter.modal(1),
        StonePainter(2, false, false, false, null),
        StonePainter(3, true, true, true, null),
        StonePainter(4, true, false, false, null),
        StonePainter(4, true, false, true, null),
      ]) {
        for (final size in const [
          Size(48, 48),
          Size(312, 48),
          Size(893, 613),
        ]) {
          final canvas = TestRecordingCanvas();
          painter.paint(canvas, size);
          final calls = canvas.invocations.map((c) => c.invocation);
          expect(calls, isNotEmpty);
          for (final call in calls) {
            expect(call.memberName, #drawImageRect);
            images.add(call.positionalArguments.first as ui.Image);
          }
        }
      }
      expect(images, hasLength(1));
      expect(StonePainter.debugReferences - sheetDraws, 15);
      final image = images.single;
      expect(image.width, SlabTile.sheetWidth * SlabTile.scale);
      expect(image.height, SlabTile.sheetHeight * SlabTile.scale);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 260, height: 340, child: ButtonBuilderTab()),
          ),
        ),
      );
      final toggle = find.byKey(const ValueKey('dynamic-slabs'));
      expect(tester.widget<Switch>(toggle).value, isFalse);
      await tester.tap(find.byKey(const ValueKey('lock-seed')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Roll new seed'));
      await tester.pumpAndSettle();
      final referenceSeed = stone.seed;
      expect(StonePainter.debugGenerations, before);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(StonePainter.debugGenerations, greaterThan(before));
      expect(stone.locked, isFalse);
      await tester.runAsync(stone.load);
      expect(stone.dynamicSlabs, isTrue);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      await tester.runAsync(stone.load);
      expect(stone.dynamicSlabs, isFalse);
      expect(stone.locked, isFalse);
      expect(stone.seed, referenceSeed);
      final after = StonePainter.debugGenerations;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Modal(
              title: 'New panel',
              onClose: () {},
              child: const SizedBox(height: 114),
            ),
          ),
        ),
      );
      expect(StonePainter.debugGenerations, after);
    },
    skip: kIsWeb,
  ); // Chrome widget tests do not serve bundled assets.
}
