import 'package:material_ui/material_ui.dart';
import 'package:mostly_fatal/ui/pixel/pixel_border_button.dart';
import 'package:mostly_fatal/ui/stone.dart';

class ButtonBuilderTab extends StatelessWidget {
  const ButtonBuilderTab({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: stone,
    builder: (context, _) => DefaultTextStyle(
      style: const TextStyle(color: Colors.white, fontSize: 15),
      child: Column(
        children: [
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Dynamic slabs'),
                      Text(
                        stone.dynamicSlabs
                            ? 'Carve on each redraw'
                            : 'Pre-rendered · edits apply when on',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: const ValueKey('dynamic-slabs'),
                  activeTrackColor: const Color(0xff8d8378),
                  activeThumbColor: Colors.white,
                  value: stone.dynamicSlabs,
                  onChanged: stone.setDynamicSlabs,
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: PixelBorderButton(
                      label: 'Roll new seed',
                      onPressed: stone.locked ? null : stone.reroll,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(child: Text('Seed ${stone.seed}')),
                    const Text('Lock seed'),
                    Switch(
                      key: const ValueKey('lock-seed'),
                      activeTrackColor: const Color(0xff8d8378),
                      activeThumbColor: Colors.white,
                      value: stone.locked,
                      onChanged: stone.lock,
                    ),
                  ],
                ),
                const PixelBorderButton(label: 'Disabled'),
                const SizedBox(height: 12),
                for (final k in Carving.values) ...[
                  Text('${k.label} · ${stone[k]}${k.unit}'),
                  Slider(
                    value: stone[k].toDouble(),
                    max: k.limit.toDouble(),
                    divisions: k.limit,
                    onChanged: (v) => stone.change(k, v.round()),
                    onChangeEnd: (_) => stone.save(k),
                  ),
                ],
                PixelBorderButton(label: 'Reset style', onPressed: stone.reset),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
