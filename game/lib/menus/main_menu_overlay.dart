import 'dart:math' as math;

import 'hanging_title.dart';
import 'reception_clerk.dart';
import 'reception_torch.dart';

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
            // Keep the iron bracket at x=550 inside the portrait crop.
            // Split any spare height between the scene and six button gaps.
            final maxArtHeight = math.max(1.0, box.maxWidth * 1.6);
            final artHeight = math.min(maxArtHeight, (desk - safe.top) / .54);
            final extra =
                math.max(0.0, desk - safe.top - maxArtHeight * .54) / 2;
            final offset = safe.top + extra * .8;
            final insetFraction = offset / (artHeight + offset);
            // Anchor the clerk to the pages, independently of the device
            // aspect ratio. Leave room above the moving crown for the sign.
            final header = offset + artHeight * .19;
            final clerk = artHeight * ReceptionClerk.width / 941;
            return SingleChildScrollView(
              child: SizedBox(
                height: height,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(
                      top: 0,
                      left: (box.maxWidth - artHeight * 1672 / 941) / 2,
                      width: artHeight * 1672 / 941,
                      height: artHeight + offset,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (bounds) => LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            if (offset > 0) ...[
                              const Color(0x2dffffff),
                              const Color(0x55ffffff),
                            ],
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                          stops: [
                            if (offset > 0) ...[0, insetFraction * .68],
                            insetFraction,
                            .80,
                            1,
                          ],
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
                          // Extend only the ceiling behind the status bar.
                          // Keep the desk, hands and book at their original scale.
                          child: FittedBox(
                            fit: BoxFit.fill,
                            child: SizedBox(
                              width: 1672,
                              height: 941 + offset * 941 / artHeight,
                              child: Image.asset(
                                'assets/menu/reception.png',
                                frameBuilder: ReceptionTorch.overPainting,
                                centerSlice: offset == 0
                                    ? null
                                    : const Rect.fromLTWH(0, 0, 1672, 164),
                                fit: BoxFit.fill,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: offset + artHeight * ReceptionClerk.top / 941,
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
                      child: HangingTitle(topInset: (offset + safe.top) / 2),
                    ),
                    Padding(
                      padding: safe.copyWith(bottom: 0),
                      child: Column(
                        children: [
                          SizedBox(height: desk - safe.top - extra),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 520),
                              child: MenuColumn(
                                spacing: (compact ? 4 : 8) + extra / 6,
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
