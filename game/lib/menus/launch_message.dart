import 'package:shared_preferences/shared_preferences.dart';

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

const approvedLaunchMessages = [
  'Made with AI. The poor decisions, however, were entirely human.',
  'This game was made with AI. Complaints may be addressed to the nearest available human.',
  'We regret to inform you that AI was involved. It appears to have enjoyed itself.',
  'Made with artificial intelligence and a regrettably natural lack of judgement.',
  'Yes, we used AI. You may wish to get the outrage out of the way before entering the dungeon.',
  'Made with AI. A statement of apology is currently being generated.',
  'AI helped create this game. It has since requested that its name be removed from the credits.',
  'This game was made with AI. In our defence, it was considerably cheaper than feeding an artist.',
  "Made with AI. Please direct all moral objections to the skeleton. He's been expecting you.",
  "We asked AI whether using AI was ethical. Apparently, we're fine.",
  'The use of AI was limited to the code, artwork, writing, design, sound effects, music, testing and this disclaimer.',
];

final longestWordCount = approvedLaunchMessages
    .map((line) => line.trim().split(RegExp(r'\s+')).length)
    .reduce(max);
const _key = 'launchSecondsPerWord';
final secondsPerWord = ValueNotifier<double>(0.35);
Duration readingTime(double seconds) =>
    Duration(milliseconds: (longestWordCount * seconds * 1000).round());

Future<void> loadReadingSpeed() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    secondsPerWord.value = (prefs.getDouble(_key) ?? .35).clamp(.2, 1.0);
  } catch (_) {
    // Browsers can deny storage. A missing preference must not block play.
    secondsPerWord.value = .35;
  }
}

class ReadingSpeedControl extends StatelessWidget {
  const ReadingSpeedControl({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: secondsPerWord,
    builder: (context, value, _) => Column(
      children: [
        Text(
          'Launch message · ${value.toStringAsFixed(2)} s per word\n$longestWordCount words · ${(readingTime(value).inMilliseconds / 1000).toStringAsFixed(2)} s minimum',
          style: const TextStyle(color: Colors.white),
        ),
        Slider(
          min: .2,
          max: 1,
          divisions: 16,
          value: value,
          onChanged: (v) => secondsPerWord.value = v,
          onChangeEnd: (v) async {
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setDouble(_key, v);
            } catch (_) {
              // The selected speed still applies to this session.
            }
          },
        ),
      ],
    ),
  );
}

class LaunchMessage extends StatefulWidget {
  const LaunchMessage({super.key, required this.ready, this.onFinished});
  final VoidCallback? onFinished;
  final Future<void> ready;
  @override
  State<LaunchMessage> createState() => _LaunchMessageState();
}

class _LaunchMessageState extends State<LaunchMessage>
    with SingleTickerProviderStateMixin {
  final message =
      approvedLaunchMessages[Random().nextInt(approvedLaunchMessages.length)];
  late final fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  bool done = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await fade.forward().orCancel;
        await Future.wait([
          widget.ready,
          Future<void>.delayed(readingTime(secondsPerWord.value)),
        ]);
        if (!mounted) return;
        await fade.reverse().orCancel;
        if (mounted) {
          setState(() => done = true);
          widget.onFinished?.call();
        }
      } on TickerCanceled {
        return;
      }
    });
  }

  @override
  void dispose() {
    fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (done) return const SizedBox.shrink();
    return AbsorbPointer(
      child: ColoredBox(
        color: Colors.black,
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: fade,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
