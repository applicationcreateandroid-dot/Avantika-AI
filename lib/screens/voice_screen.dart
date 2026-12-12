import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import '../services/firebase_bootstrap.dart';
import '../services/gemini_chat_service.dart';
import '../services/chat_history_store.dart';
import '../services/phone_command_service.dart';
import '../services/user_memory_store.dart';
import '../services/reminder_service.dart';
import '../theme/avantika_appearance.dart';

Color get _cyan => AvantikaAppearance.accent;
Color get _blue => AvantikaAppearance.accent;
Color get _purple => AvantikaAppearance.accent;
Color get _bg => AvantikaAppearance.background;

class _VoiceMode {
  const _VoiceMode(this.title, this.subtitle, this.icon, {this.available = true});
  final String title, subtitle;
  final IconData icon;
  final bool available;
}

const _modes = <_VoiceMode>[
  _VoiceMode('Quick Mic', 'Tap, speak and get a reply', Icons.mic_rounded),
  _VoiceMode('Live Conversation', 'Auto-listen after each reply', Icons.forum_rounded),
  _VoiceMode('Hey Avantika', 'Wake phrase • coming later', Icons.hearing_rounded, available: false),
  _VoiceMode('Female Voice', 'Use an available female TTS voice', Icons.record_voice_over_rounded),
  _VoiceMode('Male Voice', 'Use an available male TTS voice', Icons.voice_chat_rounded),
  _VoiceMode('Hindi + English', 'Mixed-language conversation', Icons.translate_rounded),
  _VoiceMode('Whisper', 'Soft, slower spoken replies', Icons.spatial_audio_off_rounded),
  _VoiceMode('Read Aloud', 'Speak the latest answer again', Icons.chrome_reader_mode_rounded),
  _VoiceMode('JARVIS', 'Animated listening / thinking / speaking core', Icons.auto_awesome_rounded),
  _VoiceMode('Background Voice', 'Works outside app • coming later', Icons.headset_mic_rounded, available: false),
];

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key, this.autoListen = false});
  final bool autoListen;
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final _speech = stt.SpeechToText();
  final _tts = FlutterTts();
  GeminiChatService? _ai;
  final ChatHistoryStore _historyStore = ChatHistoryStore();
  final List<ChatMessage> _voiceHistory = <ChatMessage>[];
  String? _voiceSessionId;
  bool _ready = false, _listening = false, _thinking = false, _speaking = false;
  bool _busyStarting = false, _liveEnabled = false;
  String _heard = 'Tap the microphone and speak.';
  String _answer = '';
  String _locale = 'hi_IN';
  String _gender = 'default';
  String? _selectedVoiceName;
  String? _selectedVoiceLocale;
  int _mode = 0;
  double _rate = .46;
  List<Map<String, String>> _voices = [];

  @override
  void initState() {
    super.initState();
    if (widget.autoListen) {
      _startWakeConversation();
    } else {
      _loadSettings();
    }
    _loadVoices();
    _loadVoiceHistory();
  }

  Future<void> _startWakeConversation() async {
    await _loadSettings();
    if (!mounted) return;
    setState(() {
      _mode = 1;
      _liveEnabled = true;
      _heard = 'Hey Avantika detected. I am listening...';
    });
    await _saveSettings();
    if (mounted) await _startListening();
  }

  Future<void> _loadVoiceHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedId = prefs.getString('avantika_voice_session_id');
      final sessions = await _historyStore.loadSessions();
      final matches = sessions.where((s) => s.id == savedId);
      final session = matches.isEmpty ? null : matches.first;
      if (session != null && mounted) {
        setState(() {
          _voiceSessionId = session.id;
          _voiceHistory
            ..clear()
            ..addAll(session.messages);
        });
      }
    } catch (_) {
      // Voice can still work without saved history.
    }
  }

  Future<void> _saveVoiceMessage(String text, String role) async {
    try {
      final saved = await _historyStore.addMessage(
        sessionId: _voiceSessionId,
        text: text,
        role: role,
      );
      _voiceSessionId = saved.id;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('avantika_voice_session_id', saved.id);
      if (_voiceHistory.length > 20) _voiceHistory.removeRange(0, _voiceHistory.length - 20);
    } catch (_) {
      // Do not block a voice reply if local history storage fails.
    }
  }

  Future<void> _loadSettings() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _mode = (p.getInt('voice_mode') ?? 0).clamp(0, 9).toInt();
      _locale = p.getString('voice_locale') ?? 'hi_IN';
      _gender = p.getString('voice_gender') ?? 'default';
      _selectedVoiceName = p.getString('voice_selected_name');
      _selectedVoiceLocale = p.getString('voice_selected_locale');
      _rate = p.getDouble('voice_rate') ?? .46;
      _liveEnabled = _mode == 1;
    });
  }

  Future<void> _saveSettings() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('voice_mode', _mode);
    await p.setString('voice_locale', _locale);
    await p.setString('voice_gender', _gender);
    if (_selectedVoiceName != null) await p.setString('voice_selected_name', _selectedVoiceName!);
    if (_selectedVoiceLocale != null) await p.setString('voice_selected_locale', _selectedVoiceLocale!);
    await p.setDouble('voice_rate', _rate);
  }

  Future<void> _loadVoices() async {
    try {
      final raw = await _tts.getVoices;
      if (raw is List) {
        _voices = raw.whereType<Map>().map((v) => v.map((k, value) => MapEntry('$k', '$value'))).toList();
      }
    } catch (_) {
      _voices = [];
    }
  }

  Future<void> _selectMode(int index) async {
    if (!_modes[index].available) {
      _showMessage(index == 2
          ? 'Hey Avantika wake-word engine needs a separate Android foreground service.'
          : 'Background voice needs an Android foreground service, notification and battery settings.');
      return;
    }
    if (_listening) await _speech.stop();
    if (_speaking) await _tts.stop();
    if (!mounted) return;
    setState(() {
      _mode = index;
      _listening = false;
      _speaking = false;
      _liveEnabled = index == 1;
      if (index == 3) _gender = 'female';
      if (index == 4) _gender = 'male';
      if (index == 5) _locale = 'auto';
    });
    await _saveSettings();
    if (index == 7 && _answer.isNotEmpty) await _speakAnswer();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  Future<void> _toggleListen() async {
    if (_busyStarting) return;
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() { _listening = false; _liveEnabled = false; });
      return;
    }
    if (_speaking) await _tts.stop();
    if (mounted) setState(() { _liveEnabled = _mode == 1; });
    await _startListening();
  }

  Future<void> _startListening() async {
    if (_busyStarting || !mounted) return;
    setState(() { _busyStarting = true; _speaking = false; });
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          if (status == 'notListening' && !_thinking) setState(() => _listening = false);
        },
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _heard = 'Mic error: ${error.errorMsg}. Check microphone permission and Android speech services.';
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
        localeId: _locale == 'auto' ? null : _locale,
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 4),
        onResult: (result) {
          if (!mounted) return;
          setState(() => _heard = result.recognizedWords);
          if (result.finalResult) _answerQuestion(result.recognizedWords);
        },
      );
    } catch (e) {
      if (mounted) setState(() => _heard = 'Could not start microphone. Please check microphone permission.');
    } finally {
      if (mounted) setState(() => _busyStarting = false);
    }
  }

  Future<String?> _handleReminderCommand(String question) async {
    final q = question.trim();
    final patterns = <RegExp>[
      RegExp(r'(?:remind me to|remind me|set a reminder for)\s+(.+?)\s+in\s+(\d+)\s+(minutes?|mins?|hours?|hrs?)', caseSensitive: false),
      RegExp(r'(?:mujhe\s+)?yaad\s+dilana\s+(.+?)\s+(\d+)\s+(minute|minutes|min|ghante|ghanta|hour|hours)\s+baad', caseSensitive: false),
      RegExp(r'mujhe\s+(.+?)\s+yaad\s+dilana\s+(\d+)\s+(minute|minutes|min|ghante|ghanta|hour|hours)\s+baad', caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(q);
      if (match == null) continue;
      final title = match.group(1)?.trim() ?? '';
      final amount = int.tryParse(match.group(2) ?? '') ?? 0;
      final unit = (match.group(3) ?? '').toLowerCase();
      if (title.isEmpty || amount < 1 || amount > 10080) {
        return 'Please say a reminder task and a time between 1 minute and 7 days.';
      }
      final isHour = unit.startsWith('hour') || unit.startsWith('hr') || unit.startsWith('ghant');
      final at = DateTime.now().add(isHour ? Duration(hours: amount) : Duration(minutes: amount));
      try {
        await ReminderService.schedule(title, at);
        final when = isHour ? '$amount hour(s)' : '$amount minute(s)';
        return 'Reminder set: $title, in $when.';
      } catch (_) {
        return 'I could not save that reminder. Please check notification permission and try again.';
      }
    }
    return null;
  }

  Future<void> _answerQuestion(String question) async {
    if (question.trim().isEmpty || _thinking) return;
    final reminderReply = await _handleReminderCommand(question);
    if (reminderReply != null) {
      if (mounted) setState(() { _heard = question; _answer = reminderReply; _speaking = true; });
      await _saveVoiceMessage(question, 'user');
      await _saveVoiceMessage(reminderReply, 'model');
      try { await _speakText(reminderReply); } catch (_) {}
      if (mounted) setState(() => _speaking = false);
      if (mounted && _liveEnabled && _mode == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (mounted && _liveEnabled && !_thinking) await _startListening();
      }
      return;
    }
    final memoryReply = await UserMemoryStore.handleCommand(question);
    if (memoryReply != null) {
      if (mounted) setState(() { _heard = question; _answer = memoryReply; _speaking = true; });
      await _saveVoiceMessage(question, 'user');
      await _saveVoiceMessage(memoryReply, 'model');
      try { await _speakText(memoryReply); } catch (_) {}
      if (mounted) setState(() => _speaking = false);
      if (mounted && _liveEnabled && _mode == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (mounted && _liveEnabled && !_thinking) await _startListening();
      }
      return;
    }
    final commandReply = await PhoneCommandService.handle(question);
    if (commandReply != null) {
      if (mounted) setState(() { _heard = question; _answer = commandReply; _speaking = true; });
      await _saveVoiceMessage(question, 'user');
      await _saveVoiceMessage(commandReply, 'model');
      try { await _speakText(commandReply); } catch (_) {}
      if (mounted) setState(() => _speaking = false);
      if (mounted && _liveEnabled && _mode == 1) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        if (mounted && _liveEnabled && !_thinking) await _startListening();
      }
      return;
    }
    if (!FirebaseBootstrap.isReady) {
      if (mounted) setState(() => _answer = 'AI connection is not configured yet. Please finish Firebase setup.');
      return;
    }
    if (mounted) setState(() { _thinking = true; _listening = false; });
    try {
      _ai ??= GeminiChatService();
      final userMessage = ChatMessage(text: question.trim(), role: 'user', createdAt: DateTime.now());
      _voiceHistory.add(userMessage);
      await _saveVoiceMessage(question, 'user');
      final reply = await _ai!.reply(_voiceHistory, question);
      final assistantMessage = ChatMessage(text: reply, role: 'model', createdAt: DateTime.now());
      _voiceHistory.add(assistantMessage);
      await _saveVoiceMessage(reply, 'model');
      if (!mounted) return;
      setState(() { _answer = reply; _speaking = true; });
      await _speakText(reply);
    } catch (_) {
      if (mounted) setState(() => _answer = 'Could not get a reply. Check internet and AI setup.');
    } finally {
      if (mounted) setState(() { _thinking = false; _speaking = false; });
    }
    if (mounted && _liveEnabled && _mode == 1) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      if (mounted && _liveEnabled && !_thinking) await _startListening();
    }
  }

  Future<void> _speakText(String text) async {
    await _tts.stop();
    await _tts.setLanguage(_locale == 'hi_IN' ? 'hi-IN' : 'en-IN');
    final whisper = _mode == 6;
    await _tts.setSpeechRate(whisper ? math.min(_rate, .34) : _rate);
    await _tts.setPitch(whisper ? .88 : 1.0);
    await _applyVoice();
    await _tts.speak(text);
  }

  Future<void> _applyVoice() async {
    if (_voices.isEmpty) return;
    if (_selectedVoiceName != null && _selectedVoiceLocale != null) {
      await _tts.setVoice({'name': _selectedVoiceName!, 'locale': _selectedVoiceLocale!});
      return;
    }
    if (_gender == 'default') return;
    final wanted = _gender == 'female' ? <String>['female', 'woman'] : <String>['male', 'man'];
    final locale = _locale == 'hi_IN' ? 'hi' : 'en';
    final matches = _voices.where((v) {
      final name = (v['name'] ?? '').toLowerCase();
      final loc = (v['locale'] ?? '').toLowerCase();
      return wanted.any(name.contains) && loc.contains(locale);
    }).toList();
    if (matches.isNotEmpty) {
      final v = matches.first;
      await _tts.setVoice({'name': v['name'] ?? '', 'locale': v['locale'] ?? ''});
    }
  }

  Future<void> _speakAnswer() async {
    if (_answer.isEmpty || _thinking) return;
    setState(() => _speaking = true);
    try { await _speakText(_answer); }
    finally { if (mounted) setState(() => _speaking = false); }
  }

  Future<void> _stopEverything() async {
    _liveEnabled = false;
    await _speech.stop();
    await _tts.stop();
    if (mounted) setState(() { _listening = false; _speaking = false; _thinking = false; });
  }

  Future<void> _changeLocale(String locale) async {
    if (_listening) await _speech.stop();
    if (!mounted) return;
    setState(() { _locale = locale; _listening = false; });
    await _saveSettings();
  }

  @override
  void dispose() {
    _liveEnabled = false;
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
    children: [
      const Text('AVANTIKA VOICE STUDIO', textAlign: TextAlign.center,
        style: TextStyle(color: _cyan, letterSpacing: 2.1, fontSize: 10, fontWeight: FontWeight.w800)),
      const SizedBox(height: 7),
      const Text('Talk naturally with Avantika', textAlign: TextAlign.center,
        style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800)),
      const SizedBox(height: 5),
      Text(_modes[_mode].title + ' • ' + (_locale == 'hi_IN' ? 'Hindi' : _locale == 'en_IN' ? 'English' : 'Auto language'),
        textAlign: TextAlign.center, style: const TextStyle(color: AvantikaAppearance.mutedText, fontSize: 12)),
      const SizedBox(height: 16),
      _ModeGallery(selected: _mode, onSelect: _selectMode),
      const SizedBox(height: 18),
      Center(child: Wrap(spacing: 8, children: [
        _languageChip('हिन्दी', 'hi_IN'),
        _languageChip('English', 'en_IN'),
        _languageChip('Auto', 'auto'),
      ])),
      const SizedBox(height: 15),
      Center(child: GestureDetector(
        onTap: _toggleListen,
        child: _VoiceCore(listening: _listening, thinking: _thinking, speaking: _speaking,
          active: _listening || _thinking || _speaking),
      )),
      const SizedBox(height: 10),
      Text(_listening ? 'LISTENING • बोलिए…' : _thinking ? 'THINKING • जवाब तैयार हो रहा है…' :
        _speaking ? 'SPEAKING • Avantika बोल रही है…' : _ready ? 'READY • Tap the core to speak' : 'TAP TO START VOICE',
        textAlign: TextAlign.center, style: const TextStyle(color: _cyan, fontWeight: FontWeight.w800, letterSpacing: 1, fontSize: 11)),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: _VoiceCard(title: 'YOU SAID', text: _heard)),
        const SizedBox(width: 10),
        Expanded(child: _VoiceCard(title: 'AVANTIKA', text: _answer.isEmpty ? 'Your reply appears here.' : _answer)),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: _answer.isEmpty || _thinking ? null : _speakAnswer,
          icon: const Icon(Icons.volume_up_rounded), label: const Text('Read aloud'),
          style: OutlinedButton.styleFrom(foregroundColor: _cyan, side: BorderSide(color: _cyan.withOpacity(.45))),
        )),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(
          onPressed: _listening || _speaking || _thinking ? _stopEverything : null,
          icon: const Icon(Icons.stop_circle_outlined), label: const Text('Stop'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.white70, side: const BorderSide(color: Colors.white24)),
        )),
      ]),
      const SizedBox(height: 14),
      _settingsCard(),
      const SizedBox(height: 12),
      const Text('Live Conversation works while this voice panel is open. “Hey Avantika” and Background Voice need a separate Android wake-word / foreground-service implementation and are not active yet.',
        textAlign: TextAlign.center, style: TextStyle(color: AvantikaAppearance.mutedText, fontSize: 11, height: 1.45)),
    ],
  );

  Widget _languageChip(String label, String value) => ChoiceChip(
    label: Text(label), selected: _locale == value,
    onSelected: (_) => _changeLocale(value),
    selectedColor: _cyan.withOpacity(.2),
    labelStyle: TextStyle(color: _locale == value ? _cyan : Colors.white70, fontWeight: FontWeight.w600),
    backgroundColor: AvantikaAppearance.surface,
    side: BorderSide(color: _locale == value ? _cyan.withOpacity(.5) : Colors.white12),
  );

  Widget _settingsCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: AvantikaAppearance.surface.withOpacity(.9), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('VOICE SETTINGS', style: TextStyle(color: _cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
      const SizedBox(height: 10),
      Row(children: [
        const Icon(Icons.record_voice_over_rounded, color: _purple, size: 19),
        const SizedBox(width: 9),
        const Expanded(child: Text('Voice type')),
        DropdownButton<String>(
          value: _gender, dropdownColor: const Color(0xFF18233A), underline: const SizedBox(),
          items: const [
            DropdownMenuItem(value: 'default', child: Text('Default')),
            DropdownMenuItem(value: 'female', child: Text('Female')),
            DropdownMenuItem(value: 'male', child: Text('Male')),
          ],
          onChanged: (v) async { if (v != null) { setState(() => _gender = v); await _saveSettings(); } },
        ),
      ]),
      Row(children: [
        const Icon(Icons.speed_rounded, color: _cyan, size: 19),
        const SizedBox(width: 9),
        const Expanded(child: Text('Speaking speed')),
        Text(_rate.toStringAsFixed(2), style: const TextStyle(color: _cyan, fontSize: 11)),
      ]),
      Slider(value: _rate, min: .25, max: .65, divisions: 8, activeColor: _cyan,
        onChanged: (v) { setState(() => _rate = v); },
        onChangeEnd: (_) => _saveSettings()),
      SwitchListTile(
        contentPadding: EdgeInsets.zero, dense: true,
        title: const Text('Auto-listen after reply', style: TextStyle(fontSize: 13)),
        subtitle: const Text('Only for Live Conversation mode', style: TextStyle(fontSize: 10, color: Colors.white54)),
        value: _liveEnabled && _mode == 1,
        activeColor: _cyan,
        onChanged: _mode == 1 ? (v) async {
          setState(() => _liveEnabled = v);
          if (v && !_listening && !_thinking) await _startListening();
          if (!v && _listening) { await _speech.stop(); if (mounted) setState(() => _listening = false); }
        } : null,
      ),
    ]),
  );
}

class _ModeGallery extends StatelessWidget {
  const _ModeGallery({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 94,
    child: ListView.separated(
      scrollDirection: Axis.horizontal, itemCount: _modes.length,
      separatorBuilder: (_, __) => const SizedBox(width: 9),
      itemBuilder: (context, i) {
        final m = _modes[i]; final active = selected == i;
        return InkWell(
          onTap: () => onSelect(i), borderRadius: BorderRadius.circular(17),
          child: Container(
            width: 116, padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: active ? _cyan.withOpacity(.14) : const Color(0xCC18233A),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: active ? _cyan.withOpacity(.7) : Colors.white12),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(m.icon, color: m.available ? (active ? _cyan : _purple) : Colors.white30, size: 21),
              const SizedBox(height: 6),
              Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: m.available ? Colors.white : Colors.white38)),
              const SizedBox(height: 3),
              Text(m.available ? m.subtitle : 'Coming later', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.white54)),
            ]),
          ),
        );
      },
    ),
  );
}

class _VoiceCore extends StatefulWidget {
  const _VoiceCore({required this.listening, required this.thinking, required this.speaking, required this.active});
  final bool listening, thinking, speaking, active;
  @override
  State<_VoiceCore> createState() => _VoiceCoreState();
}

class _VoiceCoreState extends State<_VoiceCore> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  @override
  void dispose() { _motion.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final color = widget.listening ? _cyan : widget.thinking ? _purple : widget.speaking ? const Color(0xFFFF9B70) : _blue;
    return SizedBox(width: 190, height: 190, child: AnimatedBuilder(
      animation: _motion,
      builder: (context, child) {
        final a = _motion.value * math.pi * 2;
        final pulse = 1 + (widget.active ? .09 : .025) * (.5 + .5 * math.sin(a));
        return Stack(alignment: Alignment.center, children: [
          Transform.rotate(angle: a, child: Container(width: 184, height: 184,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: color.withOpacity(.75), width: 1.5),
              boxShadow: [BoxShadow(color: color.withOpacity(.22), blurRadius: 25, spreadRadius: 3)]))),
          Transform.rotate(angle: -a * .8, child: Transform.scale(scaleY: .5, child: Container(width: 160, height: 160,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _purple.withOpacity(.8), width: 1.5))))),
          Transform.scale(scale: pulse, child: Container(width: 116, height: 116,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [color, _blue, _purple]),
              boxShadow: [BoxShadow(color: color.withOpacity(.5), blurRadius: 36, spreadRadius: 5)]),
            child: Icon(widget.listening ? Icons.graphic_eq_rounded : widget.thinking ? Icons.psychology_rounded : widget.speaking ? Icons.volume_up_rounded : Icons.auto_awesome_rounded,
              color: _bg, size: 49))),
          Transform.rotate(angle: a * 1.4, child: SizedBox(width: 190, height: 190, child: const Stack(children: [
            Positioned(top: 14, left: 90, child: _VoiceStar()),
            Positioned(bottom: 14, right: 90, child: _VoiceStar()),
          ]))),
        ]);
      },
    ));
  }
}

class _VoiceStar extends StatelessWidget {
  const _VoiceStar();
  @override
  Widget build(BuildContext context) => Container(width: 7, height: 7,
    decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white,
      boxShadow: [BoxShadow(color: _cyan.withOpacity(.9), blurRadius: 12, spreadRadius: 1)]));
}

class _VoiceCard extends StatelessWidget {
  const _VoiceCard({required this.title, required this.text});
  final String title, text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: AvantikaAppearance.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: Colors.white12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(color: _cyan, fontWeight: FontWeight.w800, fontSize: 10, letterSpacing: .7)),
      const SizedBox(height: 7),
      Text(text, maxLines: 5, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.4, fontSize: 12)),
    ]),
  );
}
