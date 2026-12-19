import 'dart:math' as math;

import 'hanging_title.dart';
import 'reception_clerk.dart';

import 'package:mostly_fatal/ui/stone.dart';

import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/game.dart';
import 'package:mostly_fatal/game/dungeon/board_dialogs.dart';
import 'package:mostly_fatal/menus/save_list_overlay.dart';
import 'package:mostly_fatal/game/platform/app_version.dart';
import 'package:mostly_fatal/menus/menu_overlay_types.dart';
import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/ui/menu_column.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';

const TextStyle _kFooterTextStyle = TextStyle(
  color: Colors.white70,
  fontSize: 12,
  fontWeight: FontWeight.w500,
  height: 1.3,
);

class MainMenuOverlay extends StatefulWidget {
  const MainMenuOverlay({
    required this.game,
    required this.onSettingsTap,
    required this.onAdminSettingsTap,
    required this.runWithLoading,
    this.onHowToPlay,
  });

  final ShellGame game;
  final VoidCallback? onHowToPlay;
  final VoidCallback onSettingsTap;
  final VoidCallback onAdminSettingsTap;
  final LoadingRunner runWithLoading;

  @override
  State<MainMenuOverlay> createState() => _MainMenuOverlayState();
}

class _MainMenuOverlayState extends State<MainMenuOverlay> {
  late final Future<String?> _versionFuture;

  @override
  void initState() {
    super.initState();
    stone.beginVisit();
    _versionFuture = getAppVersion();
  }

  Widget _button(String label, [VoidCallback? action]) => PixelBorderButton(
    label: label,
    fillColor: menuFillDark,
    textColor: menuTextLight,
    onPressed: action,
  );

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: ColoredBox(
        color: const Color(0xff100b08),
        child: LayoutBuilder(
          builder: (context, box) {
            // The bottom of the counter lip is at 53% of the source height.
            // Keep the controls below it, scrolling the whole scene on short screens.
            final height = math.max(box.maxHeight, 670 + safe.vertical);
            final compact = height - safe.vertical < 715;
            final desk = math.min(
              height * .54,
              height - safe.bottom - (compact ? 400 : 430),
            );
            final artHeight = math.min(
              math.min(height, box.maxWidth * 1.9),
              (desk - safe.top) / .49,
            );
            final offset = math.min(0.0, desk - artHeight * .54);
            // Keep the sign clear of the book and leave the arch visible.
            final header = offset + artHeight * .257;
            final clerk = artHeight * .225;
            return SingleChildScrollView(
              child: SizedBox(
                height: height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: offset,
                      left: (box.maxWidth - artHeight * 1672 / 941) / 2,
                      width: artHeight * 1672 / 941,
                      height: artHeight,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                          stops: [0, .80, 1],
                        ).createShader(bounds),
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Colors.transparent,
                              Colors.white,
                              Colors.white,
                              Colors.transparent,
                            ],
                            stops: [0, .09, .91, 1],
                          ).createShader(bounds),
                          child: Image.asset(
                            'assets/menu/reception.png',
                            fit: BoxFit.fitHeight,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: offset + artHeight * .225,
                      left: (box.maxWidth - clerk) / 2,
                      width: clerk,
                      height: clerk,
                      child: const ReceptionClerk(),
                    ),
                    Positioned(
                      top: 0,
                      left: safe.left,
                      right: safe.right,
                      height: header,
                      child: HangingTitle(topInset: safe.top),
                    ),
                    Padding(
                      padding: safe.copyWith(bottom: 0),
                      child: Column(
                        children: [
                          SizedBox(height: desk - safe.top),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: MenuColumn(
                                spacing: compact ? 4 : 8,
                                children: [
                                  _button('Start New Run', () async {
                                    await widget.runWithLoading(() async {
                                      if (!mounted) return;
                                      final replace = await canStartNewRun(
                                        context,
                                        widget.game.session,
                                      );
                                      if (mounted && replace)
                                        await widget.game.startNewRun();
                                    });
                                  }),
                                  ContinueRunButton(
                                    session: widget.game.session,
                                    onContinue: () => widget.runWithLoading(
                                      widget.game.continueRun,
                                    ),
                                  ),
                                  _button('How to Play', widget.onHowToPlay),
                                  _button('Records'),
                                  _button('Daily Misfortune'),
                                  _button('Settings', widget.onSettingsTap),
                                  _button(
                                    'Admin Settings',
                                    widget.onAdminSettingsTap,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          Padding(
                            padding: EdgeInsets.only(bottom: safe.bottom + 8),
                            child: FutureBuilder<String?>(
                              future: _versionFuture,
                              builder: (context, snapshot) {
                                final version = snapshot.data;
                                final label = version == null || version.isEmpty
                                    ? 'v...'
                                    : 'v$version';
                                return Text(
                                  label,
                                  textAlign: TextAlign.center,
                                  style: _kFooterTextStyle,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
