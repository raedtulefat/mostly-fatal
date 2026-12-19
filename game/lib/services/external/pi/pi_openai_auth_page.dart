import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:mostly_fatal/menus/menu_style.dart';
import 'package:mostly_fatal/services/external/pi/pi_bridge_client.dart';

class PiOpenAiAuthPage extends StatefulWidget {
  const PiOpenAiAuthPage({super.key, required this.onAuthed});

  final VoidCallback onAuthed;

  @override
  State<PiOpenAiAuthPage> createState() => _PiOpenAiAuthPageState();
}

class _PiOpenAiAuthPageState extends State<PiOpenAiAuthPage> {
  bool _busy = false;
  String? _loginId;
  String _authUrl = '';
  String _instructions = '';

  final _emailController = TextEditingController();
  final _redirectUrlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkAuthedOnly();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _redirectUrlController.dispose();
    super.dispose();
  }

  PiBridgeClient _client() {
    return PiBridgeClient(
      baseUrl: Uri.parse('https://mostlyfatal.noodable.com/api/pi'),
      userId: 'mostlyfatal',
    );
  }

  Future<void> _checkAuthedOnly() async {
    setState(() {
      _busy = true;
    });

    try {
      final providers = await _client().listAuthProviders();
      final list = providers['providers'];
      if (list is List &&
          list.map((e) => e.toString()).contains('openai-codex')) {
        widget.onAuthed();
      }
    } catch (_) {
      // ignore
    } finally {
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
    }
  }

  Future<void> _generateLoginUrl() async {
    setState(() {
      _busy = true;
      _authUrl = '';
      _instructions = '';
      _loginId = null;
    });

    try {
      final start = await _client().startOpenAiCodexLogin(
        email: _emailController.text,
      );

      setState(() {
        _loginId = start['loginId']?.toString();
        _authUrl = start['url']?.toString() ?? '';
        _instructions = start['instructions']?.toString() ?? '';
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start OpenAI auth: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _busy = false;
      });
    }
  }

  Future<void> _copyUrl() async {
    if (_authUrl.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: _authUrl.trim()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied login URL')),
    );
  }

  Future<void> _submitRedirectUrl() async {
    final loginId = _loginId;
    final redirectUrl = _redirectUrlController.text.trim();

    if (loginId == null || loginId.isEmpty) return;
    if (redirectUrl.isEmpty) return;

    setState(() {
      _busy = true;
    });

    try {
      final res = await _client().submitOpenAiCodexLogin(
        loginId: loginId,
        redirectUrl: redirectUrl,
      );

      final ok = res['ok'] == true;
      if (!ok) {
        throw StateError(res.toString());
      }

      _redirectUrlController.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Authenticated OpenAI provider')),
      );

      widget.onAuthed();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Auth submit failed: $e')),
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
        title: const Text('Pi: OpenAI login'),
        backgroundColor: menuFillDark,
        foregroundColor: menuTextLight,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'This uses Pi\'s OAuth provider "openai-codex".\n'
                '1) Enter your authentication email (optional).\n'
                '2) Generate a login URL and open it in any browser.\n'
                '3) After login, copy the full redirect URL and paste it here.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Authentication email (optional)',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _generateLoginUrl,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit email / Generate login URL'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Login URL',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _copyUrl,
                    child: const Text('Copy'),
                  ),
                ],
              ),
              SelectableText(_authUrl.isEmpty ? '(generate first)' : _authUrl),
              const SizedBox(height: 8),
              if (_instructions.trim().isNotEmpty) ...[
                const Text(
                  'Instructions',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                SelectableText(_instructions),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: _redirectUrlController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Paste redirect URL here',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _busy ? null : _submitRedirectUrl,
                child: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit redirect URL'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
