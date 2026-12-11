import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import '../services/firebase_bootstrap.dart';
import '../services/gemini_chat_service.dart';
import '../services/chat_history_store.dart';

const _cyan = Color(0xFF55D9F5);
const _purple = Color(0xFF9B8CFF);

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final _speech = stt.SpeechToText();
  final _tts = FlutterTts();
  GeminiChatService? _ai;
  bool _ready = false, _listening = false, _thinking = false;
  String _heard = 'Tap the microphone and speak.';
  String _answer = '';

  Future<void> _toggleListen() async {
    if (_listening) { await _speech.stop(); if (mounted) setState(() => _listening = false); return; }
    final available = await _speech.initialize(onStatus: (s) { if (mounted && s == 'notListening') setState(() => _listening = false); }, onError: (e) { if (mounted) setState(() { _heard = 'Speech error: ${e.errorMsg}'; _listening = false; }); });
    if (!available) { if (mounted) setState(() => _heard = 'Speech recognition is unavailable. Check Android microphone permission and speech services.'); return; }
    setState(() { _ready = true; _listening = true; _answer = ''; });
    await _speech.listen(localeId: 'hi_IN', onResult: (result) {
      if (mounted) setState(() => _heard = result.recognizedWords);
      if (result.finalResult) _answerQuestion(result.recognizedWords);
    });
  }

  Future<void> _answerQuestion(String question) async {
    if (question.trim().isEmpty) return;
    if (!FirebaseBootstrap.isReady) { if (mounted) setState(() => _answer = 'Firebase setup is required to get AI replies.'); return; }
    setState(() => _thinking = true);
    try {
      _ai ??= GeminiChatService();
      final reply = await _ai!.reply(const <ChatMessage>[], question);
      if (!mounted) return;
      setState(() => _answer = reply);
      await _tts.setLanguage('hi-IN');
      await _tts.speak(reply);
    } catch (e) { if (mounted) setState(() => _answer = 'Could not get a reply. Check Firebase setup and internet.'); }
    finally { if (mounted) setState(() => _thinking = false); }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _toggleListen(); });
  }

  @override
  void dispose() { _speech.stop(); _tts.stop(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(24), children: [
    const SizedBox(height: 24),
    const Text('Talk to Avantika', textAlign: TextAlign.center, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    const Text('Voice conversation • Hindi / English', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 38),
    Center(child: GestureDetector(onTap: _toggleListen, child: Container(
      width: 164, height: 164,
      decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [_cyan, _purple]), boxShadow: [BoxShadow(color: _cyan.withOpacity(.3), blurRadius: 38, spreadRadius: 4)]),
      child: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded, color: const Color(0xFF080D1B), size: 70),
    ))),
    const SizedBox(height: 24),
    Text(_listening ? 'Listening… tap to stop' : (_ready ? 'Ready' : 'Tap to start speaking'), textAlign: TextAlign.center, style: const TextStyle(color: _cyan, fontWeight: FontWeight.w700)),
    const SizedBox(height: 18),
    _VoiceCard(title: 'You said', text: _heard),
    const SizedBox(height: 12),
    _VoiceCard(title: _thinking ? 'Avantika is thinking…' : 'Avantika replied', text: _answer.isEmpty ? 'Your answer will appear here.' : _answer),
    const SizedBox(height: 12),
    const Text('Mic tap starts listening. Background “Hey Avantika” wake-word support will be added with Android foreground service in a later update.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4)),
  ]);
}

class _VoiceCard extends StatelessWidget {
  const _VoiceCard({required this.title, required this.text});
  final String title, text;
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFF18233A), borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(color: _cyan, fontWeight: FontWeight.w700, fontSize: 12)),
    const SizedBox(height: 8), Text(text, style: const TextStyle(height: 1.45)),
  ]));
}
