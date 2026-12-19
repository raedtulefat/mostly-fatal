import 'package:material_ui/material_ui.dart';

import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/services/external/pi/pi_bridge_client.dart';
import 'package:mostly_fatal/services/external/pi/pi_message_extractor.dart';
import 'package:mostly_fatal/services/external/pi/pi_model_prefs.dart';
import 'package:mostly_fatal/services/external/pi/pi_model_setup_page.dart';
import 'package:mostly_fatal/services/external/pi/pi_menu_page.dart';
import 'package:mostly_fatal/services/external/pi/pi_openai_auth_page.dart';

class PiPromptPage extends StatefulWidget {
  const PiPromptPage({super.key});

  @override
  State<PiPromptPage> createState() => _PiPromptPageState();
}

class _PiPromptPageState extends State<PiPromptPage> {
  PiProvider? _provider;
  late Future<void> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  Future<void> _load() async {
    _provider = await PiModelPrefs.loadProvider();
  }

  void _refreshAfterSave() {
    setState(() {
      _loadFuture = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final provider = _provider;
        if (provider == null) {
          return PiModelSetupPage(onSaved: _refreshAfterSave);
        }

        if (provider == PiProvider.openai) {
          return _PiOpenAiGatePage(onDone: _refreshAfterSave);
        }

        return const _PiOllamaPromptPage();
      },
    );
  }
}

class _PiOpenAiGatePage extends StatefulWidget {
  const _PiOpenAiGatePage({required this.onDone});

  final VoidCallback onDone;

  @override
  State<_PiOpenAiGatePage> createState() => _PiOpenAiGatePageState();
}

class _PiOpenAiGatePageState extends State<_PiOpenAiGatePage> {
  late Future<bool> _authedFuture;

  @override
  void initState() {
    super.initState();
    _authedFuture = _isAuthed();
  }

  Future<bool> _isAuthed() async {
    final client = PiBridgeClient(
      baseUrl: Uri.parse('https://mostlyfatal.noodable.com/api/pi'),
      userId: 'mostlyfatal',
    );

    final providers = await client.listAuthProviders();
    final list = providers['providers'];
    if (list is List) {
      return list.map((e) => e.toString()).contains('openai-codex');
    }
    return false;
  }

  void _refresh() {
    setState(() {
      _authedFuture = _isAuthed();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _authedFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final authed = snapshot.data == true;
        if (!authed) {
          return PiOpenAiAuthPage(
            onAuthed: () {
              _refresh();
              widget.onDone();
            },
          );
        }

        return const _PiOpenAiCodexPromptPage();
      },
    );
  }
}

class _PiOllamaPromptPage extends StatefulWidget {
  const _PiOllamaPromptPage();

  @override
  State<_PiOllamaPromptPage> createState() => _PiOllamaPromptPageState();
}

class _PiOllamaPromptPageState extends State<_PiOllamaPromptPage> {
  final _baseUrlController =
      TextEditingController(text: 'https://mostlyfatal.noodable.com/api/pi');
  final _promptController = TextEditingController(text: 'echo "Hello World!"');

  String? _sessionId;
  bool _busy = false;
  String _response = '';

  String? _modelId;
  bool _loadingModel = true;

  @override
  void initState() {
    super.initState();
    _initModel();
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _initModel() async {
    setState(() {
      _loadingModel = true;
    });

    try {
      final stored = await PiModelPrefs.loadOllamaModelId();
      if (stored != null && stored.trim().isNotEmpty) {
        _modelId = stored;
        return;
      }

      // Default preference if not set.
      _modelId = 'qwen2.5:3b';
      await PiModelPrefs.saveOllamaModelId(_modelId!);
    } finally {
      if (!mounted) return;
      setState(() {
        _loadingModel = false;
      });
    }
  }

  Future<void> _pickModel() async {
    final baseUrlRaw = _baseUrlController.text.trim();
    final client = PiBridgeClient(
      baseUrl: Uri.parse(baseUrlRaw),
      userId: 'mostlyfatal',
    );

    final models = await client.listModels(provider: 'ollama');

    if (!mounted) return;

    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            children: [
              const ListTile(
                title: Text('Select Ollama model'),
              ),
              for (final m in models)
                ListTile(
                  title: Text(m),
                  trailing: m == _modelId ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.of(context).pop(m),
                ),
            ],
          ),
        );
      },
    );

    if (selected == null) return;

    await PiModelPrefs.saveOllamaModelId(selected);

    setState(() {
      _modelId = selected;
      _sessionId = null; // model change => new session
    });
  }

  Future<void> _send() async {
    final baseUrlRaw = _baseUrlController.text.trim();
    final prompt = _promptController.text.trim();
    final modelId = _modelId;

    if (baseUrlRaw.isEmpty || prompt.isEmpty || modelId == null) {
      return;
    }

    setState(() {
      _busy = true;
      _response = '';
    });

    try {
      final client = PiBridgeClient(
        baseUrl: Uri.parse(baseUrlRaw),
        userId: 'mostlyfatal',
      );

      final sessionId = _sessionId ??
          await client.createSession(
            modelProvider: 'ollama',
            modelId: modelId,
          );
      _sessionId = sessionId;

      await client.prompt(
        sessionId: sessionId,
        message: prompt,
        waitForCompletion: true,
      );

      final messages = await client.getMessages(sessionId: sessionId);
      final text = PiMessageExtractor.extractLastAssistantText(messages);

      setState(() {
        _response = text;
      });

      _promptController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pi request failed: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Model Selection'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
        actions: [
          IconButton(
            tooltip: 'Menu',
            onPressed: _busy
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PiMenuPage()),
                    );
                  },
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('Provider: '),
                const Text(
                  'Ollama',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                TextButton(
                  onPressed: (_busy || _loadingModel) ? null : _pickModel,
                  child: Text(
                    _loadingModel
                        ? 'Loading model…'
                        : 'Model: ${_modelId ?? '(none)'}',
                  ),
                ),
              ],
            ),
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Pi API URL',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promptController,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Prompt',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _send,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Response',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _response.isEmpty ? '(empty)' : _response,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PiOpenAiCodexPromptPage extends StatefulWidget {
  const _PiOpenAiCodexPromptPage();

  @override
  State<_PiOpenAiCodexPromptPage> createState() =>
      _PiOpenAiCodexPromptPageState();
}

class _PiOpenAiCodexPromptPageState extends State<_PiOpenAiCodexPromptPage> {
  final _baseUrlController =
      TextEditingController(text: 'https://mostlyfatal.noodable.com/api/pi');
  final _promptController = TextEditingController(text: 'echo "Hello World!"');

  String? _sessionId;
  bool _busy = false;
  String _response = '';

  String _modelId = 'gpt-5.1-codex-mini';

  @override
  void initState() {
    super.initState();
    _initModel();
  }

  Future<void> _initModel() async {
    final stored = await PiModelPrefs.loadOpenAiCodexModelId();
    if (stored != null && stored.trim().isNotEmpty) {
      setState(() {
        _modelId = stored;
      });
    } else {
      await PiModelPrefs.saveOpenAiCodexModelId(_modelId);
    }
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _pickModel() async {
    final baseUrlRaw = _baseUrlController.text.trim();
    final client = PiBridgeClient(
      baseUrl: Uri.parse(baseUrlRaw),
      userId: 'mostlyfatal',
    );

    final models = await client.listModels(provider: 'openai-codex');

    if (!mounted) return;

    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            children: [
              const ListTile(title: Text('Select OpenAI Codex model')),
              for (final m in models)
                ListTile(
                  title: Text(m),
                  trailing: m == _modelId ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.of(context).pop(m),
                ),
            ],
          ),
        );
      },
    );

    if (selected == null) return;

    await PiModelPrefs.saveOpenAiCodexModelId(selected);

    setState(() {
      _modelId = selected;
      _sessionId = null;
    });
  }

  Future<void> _send() async {
    final baseUrlRaw = _baseUrlController.text.trim();
    final prompt = _promptController.text.trim();

    if (baseUrlRaw.isEmpty || prompt.isEmpty) {
      return;
    }

    setState(() {
      _busy = true;
      _response = '';
    });

    try {
      final client = PiBridgeClient(
        baseUrl: Uri.parse(baseUrlRaw),
        userId: 'mostlyfatal',
      );

      final sessionId = _sessionId ??
          await client.createSession(
            modelProvider: 'openai-codex',
            modelId: _modelId,
          );
      _sessionId = sessionId;

      await client.prompt(
        sessionId: sessionId,
        message: prompt,
        waitForCompletion: true,
      );

      final messages = await client.getMessages(sessionId: sessionId);
      final text = PiMessageExtractor.extractLastAssistantText(messages);

      setState(() {
        _response = text;
      });

      _promptController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pi request failed: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Model Selection'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
        actions: [
          IconButton(
            tooltip: 'Menu',
            onPressed: _busy
                ? null
                : () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PiMenuPage()),
                    );
                  },
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('Provider: '),
                const Text(
                  'openai-codex',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                TextButton(
                  onPressed: _busy ? null : _pickModel,
                  child: Text('Model: $_modelId'),
                ),
              ],
            ),
            TextField(
              controller: _baseUrlController,
              decoration: const InputDecoration(
                labelText: 'Pi API URL',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _promptController,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Prompt',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _send,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Send'),
            ),
            const SizedBox(height: 16),
            const Text(
              'Response',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _response.isEmpty ? '(empty)' : _response,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
