import 'package:flutter/material.dart';
import '../services/chat_history_store.dart';
import '../services/firebase_bootstrap.dart';
import '../services/gemini_chat_service.dart';

const _cyan = Color(0xFF55D9F5);
const _glass = Color(0xFF18233A);

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _store = ChatHistoryStore();
  GeminiChatService? _ai;
  final List<ChatMessage> _messages = [];
  String? _sessionId;
  bool _sending = false;

  @override
  void dispose() { _input.dispose(); super.dispose(); }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    if (!FirebaseBootstrap.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Firebase setup is required before AI chat can work.')));
      return;
    }
    final previous = List<ChatMessage>.from(_messages);
    setState(() { _sending = true; _messages.add(ChatMessage(text: text, role: 'user', createdAt: DateTime.now())); _input.clear(); });
    try {
      final savedUser = await _store.addMessage(sessionId: _sessionId, text: text, role: 'user');
      _sessionId = savedUser.id;
      _ai ??= GeminiChatService();
      final answer = await _ai!.reply(previous, text);
      await _store.addMessage(sessionId: _sessionId, text: answer, role: 'model');
      if (mounted) setState(() => _messages.add(ChatMessage(text: answer, role: 'model', createdAt: DateTime.now())));
    } catch (error) {
      if (mounted) {
        setState(() => _messages.add(ChatMessage(text: 'I could not connect right now. Please check Firebase setup, internet and model availability. Details: $error', role: 'model', createdAt: DateTime.now())));
      }
    } finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    Expanded(child: _messages.isEmpty
      ? const Center(child: Padding(padding: EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.auto_awesome, color: _cyan, size: 48), SizedBox(height: 14),
          Text('Chat with Avantika', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          SizedBox(height: 8), Text('Send a message in Hindi or English to begin.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        ])))
      : ListView.builder(padding: const EdgeInsets.all(16), itemCount: _messages.length, itemBuilder: (context, i) {
          final m = _messages[i]; final mine = m.role == 'user';
          return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft, child: Container(
            constraints: const BoxConstraints(maxWidth: 310), margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: mine ? const Color(0xFF24415A) : _glass, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
            child: Text(m.text, style: const TextStyle(height: 1.45)),
          ));
        })),
    if (_sending) const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('Avantika is thinking…', style: TextStyle(color: _cyan, fontSize: 12))),
    Padding(padding: const EdgeInsets.fromLTRB(14, 8, 14, 14), child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: _glass, borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white12)),
      child: Row(children: [
        Expanded(child: TextField(controller: _input, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Message Avantika…', border: InputBorder.none))),
        IconButton(onPressed: _sending ? null : _send, icon: const Icon(Icons.send_rounded, color: _cyan)),
      ]),
    )),
  ]);
}
