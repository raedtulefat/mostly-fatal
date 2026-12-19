import 'package:material_ui/material_ui.dart';

import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/services/external/pi/pi_bridge_client.dart';

class PiAgentsPage extends StatefulWidget {
  const PiAgentsPage({super.key});

  @override
  State<PiAgentsPage> createState() => _PiAgentsPageState();
}

class _PiAgentsPageState extends State<PiAgentsPage> {
  final _baseUrl = Uri.parse('https://mostlyfatal.noodable.com/api/pi');

  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final client = PiBridgeClient(baseUrl: _baseUrl, userId: 'mostlyfatal');
    return client.listAgents();
  }

  void _refresh() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Agents'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Failed to load agents: ${snapshot.error}'),
            );
          }

          final agentsAll = snapshot.data ?? const [];
          final agents = agentsAll
              .where((a) => (a['source'] ?? '').toString() == 'project')
              .toList();
          if (agents.isEmpty) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Text('(no project agents found)'),
            );
          }

          return ListView.separated(
            itemCount: agents.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final a = agents[i];
              final name = (a['name'] ?? '').toString();
              final source = (a['source'] ?? '').toString();
              final desc = (a['description'] ?? '').toString();
              final file = (a['file'] ?? '').toString();

              return ListTile(
                title: Text(name.isEmpty ? '(unnamed)' : name),
                subtitle: Text([
                  if (source.isNotEmpty) 'source: $source',
                  if (desc.isNotEmpty) desc,
                  if (file.isNotEmpty) file,
                ].join('\n')),
                isThreeLine: true,
              );
            },
          );
        },
      ),
    );
  }
}
