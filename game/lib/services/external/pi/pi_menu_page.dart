import 'package:material_ui/material_ui.dart';

import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/services/external/pi/pi_model_prefs.dart';
import 'package:mostly_fatal/services/external/pi/pi_agents_page.dart';
import 'package:mostly_fatal/services/external/pi/pi_sessions_page.dart';
import 'package:mostly_fatal/services/external/pi/pi_model_setup_page.dart';
import 'package:mostly_fatal/services/external/pi/pi_prompt_page.dart';

class PiMenuPage extends StatefulWidget {
  const PiMenuPage({super.key});

  @override
  State<PiMenuPage> createState() => _PiMenuPageState();
}

class _PiMenuPageState extends State<PiMenuPage> {
  PiProvider? _provider;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await PiModelPrefs.loadProvider();
    if (!mounted) return;
    setState(() {
      _provider = p;
    });
  }

  String _providerLabel(PiProvider? p) {
    return switch (p) {
      PiProvider.qwen => 'Qwen (Ollama)',
      PiProvider.openai => 'OpenAI Codex',
      _ => '(not set)',
    };
  }

  Future<void> _openProvider() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PiModelSetupPage(
          onSaved: () {
            Navigator.of(context).pop();
          },
        ),
      ),
    );

    await _load();
  }

  void _openModels() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const PiPromptPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pi Menu'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
      ),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Provider'),
            subtitle: Text(_providerLabel(_provider)),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openProvider,
          ),
          ListTile(
            title: const Text('Models'),
            subtitle: const Text('Model Selection'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openModels,
          ),
          const Divider(height: 1),
          ListTile(
            title: const Text('Sessions'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PiSessionsPage())),
          ),
          ListTile(
            title: const Text('Agents'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const PiAgentsPage())),
          ),
        ],
      ),
    );
  }
}
