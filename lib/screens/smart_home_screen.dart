import 'package:flutter/material.dart';
import '../services/smart_home_service.dart';

const _cyan = Color(0xFF55D9F5);
const _glass = Color(0xCC18233A);

class SmartHomeScreen extends StatefulWidget {
  const SmartHomeScreen({super.key});
  @override
  State<SmartHomeScreen> createState() => _SmartHomeScreenState();
}

class _SmartHomeScreenState extends State<SmartHomeScreen> {
  final _service = SmartHomeService();
  final _url = TextEditingController();
  final _token = TextEditingController();
  List<Map<String, dynamic>> _entities = [];
  bool _configured = false, _busy = false, _hideToken = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _url.dispose(); _token.dispose(); super.dispose(); }

  Future<void> _load() async {
    final ready = await _service.isConfigured();
    if (mounted) setState(() => _configured = ready);
    if (ready) await _refresh();
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _connect() async {
    setState(() { _busy = true; _error = null; });
    try {
      await _service.saveConnection(_url.text, _token.text);
      await _service.testConnection();
      if (!mounted) return;
      setState(() { _configured = true; _busy = false; });
      await _refresh();
      _message('Home Assistant connected.');
    } catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.toString(); });
    }
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final items = await _service.getEntities();
      if (mounted) setState(() { _entities = items; _busy = false; });
    } catch (e) {
      if (mounted) setState(() { _busy = false; _error = e.toString(); });
    }
  }

  Future<void> _toggle(Map<String, dynamic> entity) async {
    final id = entity['entity_id'] as String? ?? '';
    final state = entity['state']?.toString() ?? '';
    final on = state == 'on';
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(on ? 'Turn off?' : 'Turn on?'),
      content: Text('${entity['attributes']?['friendly_name'] ?? id} ko ${on ? 'off' : 'on'} karna hai?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
      ],
    ));
    if (confirm != true) return;
    setState(() => _busy = true);
    try {
      await _service.toggle(id, !on);
      if (mounted) setState(() => _busy = false);
      await _refresh();
    } catch (e) {
      if (mounted) { setState(() => _busy = false); _message('Control failed: $e'); }
    }
  }

  Widget _panel(Widget child) => Container(
    width: double.infinity, padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: _glass, borderRadius: BorderRadius.circular(18),
      border: Border.all(color: Colors.white.withOpacity(.12))), child: child);

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF080F1E),
    appBar: AppBar(title: const Text('Smart Home'), backgroundColor: Colors.transparent,
      actions: [if (_configured) IconButton(onPressed: _busy ? null : _refresh, icon: const Icon(Icons.refresh_rounded))]),
    body: ListView(padding: const EdgeInsets.all(16), children: [
      _panel(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.home_rounded, color: _cyan, size: 30), SizedBox(width: 10),
          Expanded(child: Text('Home Assistant connection', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)))]),
        const SizedBox(height: 8),
        const Text('Apne Home Assistant server ka URL aur Long-Lived Access Token enter karein. Token secure storage mein save hota hai.', style: TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 12),
        TextField(controller: _url, keyboardType: TextInputType.url,
          decoration: const InputDecoration(labelText: 'Server URL', hintText: 'http://homeassistant.local:8123', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(controller: _token, obscureText: _hideToken,
          decoration: InputDecoration(labelText: 'Long-Lived Access Token', border: const OutlineInputBorder(),
            suffixIcon: IconButton(onPressed: () => setState(() => _hideToken = !_hideToken), icon: Icon(_hideToken ? Icons.visibility : Icons.visibility_off)))),
        const SizedBox(height: 10),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: _busy ? null : _connect,
          icon: const Icon(Icons.link_rounded), label: const Text('Connect / Test'))),
        if (_configured) Align(alignment: Alignment.centerRight, child: TextButton(
          onPressed: _busy ? null : () async { await _service.clearConnection(); if (mounted) setState(() { _configured = false; _entities = []; _url.clear(); _token.clear(); }); },
          child: const Text('Disconnect and clear token'))),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.orangeAccent))),
      ])),
      const SizedBox(height: 14),
      if (_configured) ...[
        Row(children: [const Expanded(child: Text('Your devices', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
          Text('${_entities.length}', style: const TextStyle(color: _cyan))]),
        const SizedBox(height: 8),
        if (_entities.isEmpty && !_busy) _panel(const Text('No entities found. Check Home Assistant connection and permissions.', style: TextStyle(color: Colors.white60))),
        ..._entities.where((e) {
          final id = e['entity_id']?.toString() ?? '';
          return ['light.', 'switch.', 'input_boolean.', 'fan.'].any(id.startsWith);
        }).map((e) {
          final id = e['entity_id']?.toString() ?? '';
          final name = e['attributes'] is Map ? (e['attributes']['friendly_name']?.toString() ?? id) : id;
          final active = e['state'] == 'on';
          return Card(color: _glass, child: ListTile(
            leading: Icon(id.startsWith('light.') ? Icons.lightbulb_outline : id.startsWith('fan.') ? Icons.air : Icons.power_settings_new, color: active ? _cyan : Colors.white54),
            title: Text(name), subtitle: Text('$id • ${e['state']}'),
            trailing: Switch(value: active, onChanged: _busy ? null : (_) => _toggle(e)),
          ));
        }),
      ] else const Padding(padding: EdgeInsets.all(12), child: Text('Connect your Home Assistant server to view supported devices.', style: TextStyle(color: Colors.white54))),
      if (_busy) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator(color: _cyan))),
      const SizedBox(height: 12),
      const Text('Supported controls: lights, switches, fans and input booleans. Use HTTPS when accessing your server over an untrusted network. Device discovery and control require Home Assistant API access. No devices are controlled until you confirm each action.', style: TextStyle(color: Colors.white54, fontSize: 11, height: 1.4)),
    ]),
  );
}
