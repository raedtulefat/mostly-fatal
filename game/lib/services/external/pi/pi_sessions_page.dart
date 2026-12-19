import 'package:material_ui/material_ui.dart';

import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/services/external/pi/pi_bridge_client.dart';
import 'package:mostly_fatal/services/external/pi/pi_model_prefs.dart';

class PiSessionsPage extends StatefulWidget {
  const PiSessionsPage({super.key});

  @override
  State<PiSessionsPage> createState() => _PiSessionsPageState();
}

class _PiSessionsPageState extends State<PiSessionsPage> {
  final _baseUrl = Uri.parse('https://mostlyfatal.noodable.com/api/pi');

  late Future<_SessionsData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  PiBridgeClient _client() {
    return PiBridgeClient(baseUrl: _baseUrl, userId: 'mostlyfatal');
  }

  Future<_SessionsData> _load() async {
    final client = _client();

    final metaJson = await client.getAppSessionsMeta();
    final metaRaw = metaJson['sessions'];
    final meta = <String, Map<String, dynamic>>{};
    if (metaRaw is Map) {
      for (final entry in metaRaw.entries) {
        final k = entry.key.toString();
        final v = entry.value;
        if (v is Map) meta[k] = v.cast<String, dynamic>();
      }
    }

    final sessions = await client.listSessions();

    final rows = <_SessionRow>[];
    for (final s in sessions) {
      final id = (s['sessionId'] ?? '').toString();
      if (id.isEmpty) continue;

      Map<String, dynamic>? state;
      try {
        state = await client.getSessionState(sessionId: id);
      } catch (_) {
        state = null;
      }

      rows.add(_SessionRow(
        sessionId: id,
        state: state,
        meta: meta[id],
      ));
    }

    return _SessionsData(rows: rows);
  }

  void _refresh() {
    setState(() {
      _future = _load();
    });
  }

  Future<void> _newSession() async {
    final created = await showModalBottomSheet<_NewSessionResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _NewSessionSheet(client: _client()),
    );

    if (created == null) return;

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Created session: ${created.sessionId}')),
    );

    _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sessions'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
        actions: [
          TextButton(
            onPressed: _newSession,
            child: const Text('New session'),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<_SessionsData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Failed to load sessions: ${snapshot.error}'),
            );
          }

          final data = snapshot.data;
          final rows = data?.rows ?? const <_SessionRow>[];
          if (rows.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Text('(no sessions)'),
            );
          }

          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final row = rows[i];
              final state = row.state;
              final meta = row.meta;

              final model = state?['model'];
              final provider =
                  (model is Map ? model['provider'] : null)?.toString() ?? '';
              final modelId =
                  (model is Map ? model['id'] : null)?.toString() ?? '';
              final thinking = state?['thinkingLevel']?.toString() ?? '';
              final msgCount = state?['messageCount']?.toString() ?? '';

              final name = (meta?['name'] ?? '').toString().trim();
              final agent = (meta?['agent'] ?? 'main').toString().trim();

              final title = name.isNotEmpty ? name : row.sessionId;

              final subtitle = <String>[
                'agent: $agent',
                if (provider.isNotEmpty) 'provider: $provider',
                if (modelId.isNotEmpty) 'model: $modelId',
                if (thinking.isNotEmpty) 'thinking: $thinking',
                if (msgCount.isNotEmpty) 'messages: $msgCount',
              ].join('\n');

              return ListTile(
                title: Text(title),
                subtitle: Text(subtitle),
                isThreeLine: true,
              );
            },
          );
        },
      ),
    );
  }
}

class _SessionsData {
  const _SessionsData({required this.rows});

  final List<_SessionRow> rows;
}

class _SessionRow {
  const _SessionRow({
    required this.sessionId,
    required this.state,
    required this.meta,
  });

  final String sessionId;
  final Map<String, dynamic>? state;
  final Map<String, dynamic>? meta;
}

class _NewSessionResult {
  const _NewSessionResult({required this.sessionId});

  final String sessionId;
}

class _NewSessionSheet extends StatefulWidget {
  const _NewSessionSheet({required this.client});

  final PiBridgeClient client;

  @override
  State<_NewSessionSheet> createState() => _NewSessionSheetState();
}

class _NewSessionSheetState extends State<_NewSessionSheet> {
  final _nameController = TextEditingController();

  bool _busy = false;
  String? _agent;
  List<String> _agents = const [];

  @override
  void initState() {
    super.initState();
    _loadAgents();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadAgents() async {
    try {
      final agentsRaw = await widget.client.listAgents();
      final projectAgents = agentsRaw
          .where((a) => (a['source'] ?? '').toString() == 'project')
          .map((a) => (a['name'] ?? '').toString())
          .where((n) => n.trim().isNotEmpty)
          .toList();

      if (!mounted) return;
      setState(() {
        _agents = projectAgents;
        _agent = projectAgents.contains('main')
            ? 'main'
            : (projectAgents.isNotEmpty ? projectAgents.first : null);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _agents = const [];
        _agent = null;
      });
    }
  }

  Future<void> _start() async {
    final name = _nameController.text.trim();
    final agent = _agent;

    if (agent == null || agent.isEmpty) return;

    setState(() {
      _busy = true;
    });

    try {
      final provider = await PiModelPrefs.loadProvider();
      if (provider == null) {
        throw StateError('Provider not selected');
      }

      final (modelProvider, modelId) = await _resolveModel(provider);

      final sessionId = await widget.client.createAppSession(
        name: name.isEmpty ? 'Session' : name,
        agent: agent,
        modelProvider: modelProvider,
        modelId: modelId,
      );

      if (!mounted) return;
      Navigator.of(context).pop(_NewSessionResult(sessionId: sessionId));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create session: $e')));
    } finally {
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
    }
  }

  Future<(String, String)> _resolveModel(PiProvider provider) async {
    switch (provider) {
      case PiProvider.qwen:
        final id = await PiModelPrefs.loadOllamaModelId();
        return (
          'ollama',
          (id == null || id.trim().isEmpty) ? 'qwen2.5:3b' : id
        );
      case PiProvider.openai:
        final id = await PiModelPrefs.loadOpenAiCodexModelId();
        return (
          'openai-codex',
          (id == null || id.trim().isEmpty) ? 'gpt-5.1-codex-mini' : id,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'New session',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Name',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _agent,
                items: _agents
                    .map(
                      (a) => DropdownMenuItem(
                        value: a,
                        child: Text(a),
                      ),
                    )
                    .toList(),
                onChanged: _busy ? null : (v) => setState(() => _agent = v),
                decoration: const InputDecoration(
                  labelText: 'Agent (project)',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _start,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Start'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
