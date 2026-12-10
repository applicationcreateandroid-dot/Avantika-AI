import 'package:flutter/material.dart';
import '../services/chat_history_store.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _store = ChatHistoryStore();
  List<ChatSession> _sessions = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final sessions = await _store.loadSessions();
    if (mounted) setState(() { _sessions = sessions; _loading = false; });
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _load,
    child: _loading ? const Center(child: CircularProgressIndicator()) : _sessions.isEmpty
      ? ListView(children: const [SizedBox(height: 150), Icon(Icons.history, size: 48, color: Color(0xFF55D9F5)), SizedBox(height: 12), Center(child: Text('No saved conversations yet', style: TextStyle(color: Colors.white60)))])
      : ListView.builder(padding: const EdgeInsets.all(16), itemCount: _sessions.length, itemBuilder: (context, i) {
          final s = _sessions[i];
          return Card(color: const Color(0xFF18233A), child: ListTile(
            leading: const Icon(Icons.chat_bubble_outline, color: Color(0xFF55D9F5)),
            title: Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${s.messages.length} messages • ${s.updatedAt.toLocal()}'),
            trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await _store.deleteSession(s.id); await _load(); }),
          ));
        }),
  );
}
