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
  bool _ready = false, _listening = false, _thinking = false, _speaking = false;
  String _heard = 'Tap the microphone and speak.';
  String _answer = '';
  String _locale = 'hi_IN';
  bool _busyStarting = false;

  Future<void> _toggleListen() async {
    if (_busyStarting) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    if (_speaking) await _tts.stop();
    setState(() { _busyStarting = true; _speaking = false; });
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted && status == 'notListening') setState(() => _listening = false);
        },
        onError: (error) {
          if (mounted) setState(() {
            _heard = 'Mic error: \${error.errorMsg}. Check microphone permission and Android speech services.';
            _listening = false;
          });
        },
      );
      if (!available) {
        if (mounted) setState(() => _heard = 'Speech recognition is unavailable. Enable Android speech services and microphone permission.');
        return;
      }
      if (mounted) setState(() { _ready = true; _listening = true; _answer = ''; });
      await _speech.listen(
        localeId: _locale,
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 4),
        onResult: (result) {
          if (mounted) setState(() => _heard = result.recognizedWords);
          if (result.finalResult) _answerQuestion(result.recognizedWords);
        },
      );
    } finally {
      if (mounted) setState(() => _busyStarting = false);
    }
  }

  Future<void> _answerQuestion(String question) async {
    if (question.trim().isEmpty) return;
    if (!FirebaseBootstrap.isReady) { if (mounted) setState(() => _answer = 'Firebase setup is required to get AI replies.'); return; }
    setState(() => _thinking = true);
    try {
      _ai ??= GeminiChatService();
      final reply = await _ai!.reply(const <ChatMessage>[], question);
      if (!mounted) return;
      setState(() { _answer = reply; _speaking = true; });
      await _tts.setLanguage(_locale.replaceAll('_', '-'));
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(1.0);
      await _tts.speak(reply);
      if (mounted) setState(() => _speaking = false);
    } catch (e) { if (mounted) setState(() => _answer = 'Could not get a reply. Check Firebase setup and internet.'); }
    finally { if (mounted) setState(() { _thinking = false; _speaking = false; }); }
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
    const SizedBox(height: 22),
    Center(child: Wrap(spacing: 10, children: [
      ChoiceChip(
        label: const Text('हिन्दी'),
        selected: _locale == 'hi_IN',
        onSelected: (_) async {
          if (_listening) await _speech.stop();
          if (mounted) setState(() { _locale = 'hi_IN'; _listening = false; });
        },
        selectedColor: _cyan.withOpacity(.22),
        labelStyle: TextStyle(color: _locale == 'hi_IN' ? _cyan : Colors.white70),
        backgroundColor: const Color(0xFF18233A),
      ),
      ChoiceChip(
        label: const Text('English'),
        selected: _locale == 'en_IN',
        onSelected: (_) async {
          if (_listening) await _speech.stop();
          if (mounted) setState(() { _locale = 'en_IN'; _listening = false; });
        },
        selectedColor: _cyan.withOpacity(.22),
        labelStyle: TextStyle(color: _locale == 'en_IN' ? _cyan : Colors.white70),
        backgroundColor: const Color(0xFF18233A),
      ),
    ])),
    const SizedBox(height: 22),
    Center(child: GestureDetector(
      onTap: _toggleListen,
      child: _VoiceCore(
        listening: _listening,
        active: _listening || _thinking || _speaking,
      ),
    )),
    const SizedBox(height: 24),
    Text(_listening ? 'Listening… tap to pause' : (_thinking ? 'Thinking…' : (_speaking ? 'Speaking…' : (_ready ? 'Ready • ${_locale == 'hi_IN' ? 'Hindi' : 'English'}' : 'Tap to start speaking'))), textAlign: TextAlign.center, style: const TextStyle(color: _cyan, fontWeight: FontWeight.w700)),
    const SizedBox(height: 18),
    _VoiceCard(title: 'You said', text: _heard),
    const SizedBox(height: 12),
    _VoiceCard(title: _thinking ? 'Avantika is thinking…' : 'Avantika replied', text: _answer.isEmpty ? 'Your answer will appear here.' : _answer),
    const SizedBox(height: 12),
    if (_answer.isNotEmpty)
      Center(child: OutlinedButton.icon(
        onPressed: _listening || _thinking ? null : _toggleListen,
        icon: const Icon(Icons.mic_rounded),
        label: const Text('Speak again'),
        style: OutlinedButton.styleFrom(foregroundColor: _cyan, side: BorderSide(color: _cyan.withOpacity(.5))),
      )),
    const SizedBox(height: 12),
    const Text('Choose Hindi or English before speaking. Your phone provides speech recognition and voice output. Background “Hey Avantika” wake-word support will be added with Android foreground service in a later update.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4)),
  ]);
}


class _VoiceCore extends StatefulWidget {
  const _VoiceCore({required this.listening, required this.active, super.key});
  final bool listening;
  final bool active;

  @override
  State<_VoiceCore> createState() => _VoiceCoreState();
}

class _VoiceCoreState extends State<_VoiceCore>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    height: 190,
    child: AnimatedBuilder(
      animation: _motion,
      builder: (context, child) {
        final a = _motion.value * 6.283185307;
        final pulse = 1 + (widget.active ? .07 : .025) *
            (0.5 + 0.5 * (1 - ((_motion.value * 2) % 2 - 1).abs()));
        return Stack(alignment: Alignment.center, children: [
          Transform.rotate(
            angle: a,
            child: Container(
              width: 184,
              height: 184,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _cyan.withOpacity(.7), width: 1.5),
                boxShadow: [BoxShadow(color: _cyan.withOpacity(.18), blurRadius: 22, spreadRadius: 3)],
              ),
            ),
          ),
          Transform.rotate(
            angle: -a * .8,
            child: Transform.scale(
              scaleY: .52,
              child: Container(
                width: 164,
                height: 164,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _purple.withOpacity(.8), width: 1.5),
                ),
              ),
            ),
          ),
          Transform.scale(
            scale: pulse,
            child: Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_cyan, Color(0xFF548CFF), _purple],
                ),
                boxShadow: [
                  BoxShadow(color: _cyan.withOpacity(widget.active ? .55 : .3), blurRadius: 36, spreadRadius: 5),
                  BoxShadow(color: _purple.withOpacity(.3), blurRadius: 42, spreadRadius: 4),
                ],
              ),
              child: Icon(
                widget.listening ? Icons.graphic_eq_rounded : Icons.auto_awesome_rounded,
                color: const Color(0xFF080D1B),
                size: 52,
              ),
            ),
          ),
          Transform.rotate(
            angle: a * 1.4,
            child: const SizedBox(
              width: 190,
              height: 190,
              child: Stack(children: [
                Positioned(top: 14, left: 90, child: _VoiceStar()),
                Positioned(bottom: 14, right: 90, child: _VoiceStar()),
              ]),
            ),
          ),
        ]);
      },
    ),
  );
}

class _VoiceStar extends StatelessWidget {
  const _VoiceStar();
  @override
  Widget build(BuildContext context) => Container(
    width: 7,
    height: 7,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white,
      boxShadow: [BoxShadow(color: _cyan.withOpacity(.9), blurRadius: 12, spreadRadius: 1)],
    ),
  );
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
