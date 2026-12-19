// ignore_for_file: deprecated_member_use

import 'package:material_ui/material_ui.dart';

import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/services/external/pi/pi_model_prefs.dart';

class PiModelSetupPage extends StatefulWidget {
  const PiModelSetupPage({super.key, required this.onSaved});

  final VoidCallback onSaved;

  @override
  State<PiModelSetupPage> createState() => _PiModelSetupPageState();
}

class _PiModelSetupPageState extends State<PiModelSetupPage> {
  PiProvider? _selected;
  bool _saving = false;

  Future<void> _select(PiProvider provider) async {
    setState(() {
      _selected = provider;
      _saving = true;
    });

    try {
      // Persist immediately so the user doesn't have to hit Save.
      await PiModelPrefs.saveProvider(provider);
      widget.onSaved();
    } finally {
      if (!mounted) return;
      setState(() {
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pi: Select Provider'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Choose which backend Pi should use. This is saved locally on the device.',
            ),
            const SizedBox(height: 12),
            RadioListTile<PiProvider>(
              value: PiProvider.qwen,
              groupValue: _selected,
              onChanged: _saving ? null : (v) => _select(v!),
              title: const Text('Qwen (local via Ollama)'),
              subtitle: const Text('Fast + local on tux'),
            ),
            RadioListTile<PiProvider>(
              value: PiProvider.openai,
              groupValue: _selected,
              onChanged: _saving ? null : (v) => _select(v!),
              title: const Text('OpenAI Codex'),
              subtitle: const Text('Requires browser login once'),
            ),
            const SizedBox(height: 12),
            if (_saving)
              const Center(child: CircularProgressIndicator())
            else
              const Text(
                'Tip: you can change this later from the Pi page (settings icon).',
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}
