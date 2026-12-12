import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _accent = Color(0xFFFF465E);
const _violet = Color(0xFFB58CFF);
const _panel = Color(0xFF1A1B2B);

class VoiceModeScreen extends StatefulWidget {
  const VoiceModeScreen({super.key});
  @override
  State<VoiceModeScreen> createState() => _VoiceModeScreenState();
}

class _VoiceModeScreenState extends State<VoiceModeScreen> {
  final FlutterTts _tts = FlutterTts();
  List<Map<String, String>> _voices = [];
  String _filter = 'All', _language = 'All', _gender = 'default';
  String? _selectedName, _selectedLocale, _previewing;
  double _rate = .46;
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    try {
      final raw = await _tts.getVoices;
      if (raw is List) _voices = raw.whereType<Map>().map((v) =>
        v.map((k, value) => MapEntry('$k', '$value'))).where((v) =>
          (v['name'] ?? '').isNotEmpty && (v['locale'] ?? '').isNotEmpty).toList();
    } catch (_) { _voices = []; }
    _selectedName = p.getString('voice_selected_name');
    _selectedLocale = p.getString('voice_selected_locale');
    _gender = p.getString('voice_gender') ?? 'default';
    _rate = p.getDouble('voice_rate') ?? .46;
    if (mounted) setState(() => _loading = false);
  }

  String _languageOf(String locale) {
    final l = locale.toLowerCase();
    if (l.startsWith('hi')) return 'Hindi';
    if (l.startsWith('en')) return 'English';
    if (l.startsWith('bn')) return 'Bengali';
    if (l.startsWith('ta')) return 'Tamil';
    if (l.startsWith('te')) return 'Telugu';
    if (l.startsWith('mr')) return 'Marathi';
    return locale;
  }

  bool _female(Map<String, String> v) {
    final n = (v['name'] ?? '').toLowerCase();
    return n.contains('female') || n.contains('woman') || n.contains('girl');
  }

  List<Map<String, String>> get _shown => _voices.where((v) {
    final female = _female(v);
    final gender = _filter == 'All' || (_filter == 'Female' && female) || (_filter == 'Male' && !female);
    final language = _language == 'All' || _languageOf(v['locale'] ?? '') == _language;
    return gender && language;
  }).toList();

  Future<void> _select(Map<String, String> v) async {
    final name = v['name'] ?? '', locale = v['locale'] ?? '';
    final p = await SharedPreferences.getInstance();
    await p.setString('voice_selected_name', name);
    await p.setString('voice_selected_locale', locale);
    await p.setString('voice_gender', _female(v) ? 'female' : 'male');
    await p.setString('voice_locale', locale.toLowerCase().startsWith('hi') ? 'hi_IN' : 'en_IN');
    if (mounted) setState(() { _selectedName = name; _selectedLocale = locale; });
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$name selected')));
  }

  Future<void> _preview(Map<String, String> v) async {
    final name = v['name'] ?? '', locale = v['locale'] ?? '';
    setState(() => _previewing = name);
    try {
      await _tts.stop();
      await _tts.setVoice({'name': name, 'locale': locale});
      await _tts.setLanguage(locale.replaceAll('_', '-'));
      await _tts.setSpeechRate(_rate);
      await _tts.speak(locale.toLowerCase().startsWith('hi')
        ? 'नमस्ते, मैं अवंतिका हूँ। आप कैसे हैं?'
        : 'Hello, I am Avantika. How can I help you today?');
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Voice preview is not available on this device.')));
    } finally { if (mounted) setState(() => _previewing = null); }
  }

  Future<void> _settings() async {
    var gender = _gender, rate = _rate;
    await showModalBottomSheet<void>(context: context, backgroundColor: _panel,
      isScrollControlled: true, showDragHandle: true,
      builder: (sheet) => StatefulBuilder(builder: (context, refresh) => SafeArea(
        child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Voice settings', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16), const Text('Preferred voice type'),
            Wrap(spacing: 8, children: ['default','female','male'].map((v) => ChoiceChip(
              label: Text(v == 'default' ? 'Any' : v[0].toUpperCase()+v.substring(1)),
              selected: gender == v, onSelected: (_) => refresh(() => gender = v))).toList()),
            const SizedBox(height: 14),
            Row(children: [const Expanded(child: Text('Speaking speed')), Text(rate.toStringAsFixed(2))]),
            Slider(value: rate.clamp(.25,.65), min: .25, max: .65, divisions: 8,
              activeColor: _accent, onChanged: (v) => refresh(() => rate = v)),
            Align(alignment: Alignment.centerRight, child: FilledButton(onPressed: () async {
              final p = await SharedPreferences.getInstance();
              await p.setString('voice_gender', gender); await p.setDouble('voice_rate', rate);
              if (mounted) setState(() { _gender = gender; _rate = rate; });
              if (sheet.mounted) Navigator.pop(sheet);
            }, child: const Text('Save settings'))),
          ]),
        ),
      )),
    );
  }

  @override
  void dispose() { _tts.stop(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final voices = _shown;
    return Scaffold(
      appBar: AppBar(title: const Text('Voice & AI Models', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
        actions: [IconButton(tooltip: 'Voice settings', onPressed: _settings, icon: const Icon(Icons.tune_rounded))]),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
          Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF24162B), Color(0xFF171D31)]),
            borderRadius: BorderRadius.circular(20), border: Border.all(color: _violet.withOpacity(.35))),
            child: Row(children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _violet, width: 2)),
                child: const Icon(Icons.graphic_eq_rounded, color: _violet)),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('AVANTIKA VOICE', style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: _violet, fontWeight: FontWeight.w800)),
                SizedBox(height: 4), Text('Choose your speaking voice', style: TextStyle(fontWeight: FontWeight.w800)),
                SizedBox(height: 3), Text('Preview and select a voice for Avantika', style: TextStyle(fontSize: 10, color: Colors.white60)),
              ])), const Icon(Icons.multitrack_audio_rounded, color: _accent),
            ])),
          const SizedBox(height: 18),
          const Text('VOICE LIBRARY', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: Colors.white54, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(spacing: 7, runSpacing: 7, crossAxisAlignment: WrapCrossAlignment.center, children: [
            for (final f in ['All','Female','Male'])
              ChoiceChip(label: Text(f), selected: _filter == f, onSelected: (_) => setState(() => _filter = f)),
            DropdownButton<String>(value: _language, underline: const SizedBox(),
              items: ['All','Hindi','English','Bengali','Tamil','Telugu','Marathi'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) { if (v != null) setState(() => _language = v); }),
          ]),
          const SizedBox(height: 10),
          if (_selectedName != null) Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: _accent.withOpacity(.10), borderRadius: BorderRadius.circular(15), border: Border.all(color: _accent.withOpacity(.6))),
            child: Row(children: [const Icon(Icons.check_circle_rounded, color: _accent), const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('CURRENT VOICE', style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: _accent)),
                Text(_selectedName!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(_selectedLocale ?? '', style: const TextStyle(fontSize: 10, color: Colors.white54)),
              ]))])),
          if (voices.isEmpty) Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(16)),
            child: const Text('No matching installed voices. Install more Text-to-Speech voices in Android system settings and reopen this page.',
              style: TextStyle(height: 1.45, color: Colors.white70))),
          if (voices.isNotEmpty) GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            itemCount: voices.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisSpacing: 9, crossAxisSpacing: 9, childAspectRatio: 1.55),
            itemBuilder: (context, i) {
              final v = voices[i], name = v['name'] ?? 'System voice', locale = v['locale'] ?? '';
              final active = name == _selectedName && locale == _selectedLocale;
              return InkWell(onTap: () => _select(v), borderRadius: BorderRadius.circular(16),
                child: Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(
                  color: active ? _accent.withOpacity(.12) : _panel, borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: active ? _accent : Colors.white12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [CircleAvatar(radius: 14, backgroundColor: _violet.withOpacity(.2),
                      child: Icon(_female(v) ? Icons.face_3_rounded : Icons.record_voice_over_rounded, size: 16, color: _violet)),
                      const Spacer(), IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                        onPressed: _previewing == name ? null : () => _preview(v),
                        icon: Icon(_previewing == name ? Icons.graphic_eq_rounded : Icons.play_circle_fill_rounded, size: 22, color: _accent))]),
                    const Spacer(), Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3), Text(_languageOf(locale), style: const TextStyle(fontSize: 9, color: Colors.white54)),
                    if (active) const Text('SELECTED', style: TextStyle(fontSize: 8, color: _accent, fontWeight: FontWeight.w800)),
                  ])),
              );
            }),
          const SizedBox(height: 16),
          const Text('Voices shown here are supplied by the phone’s installed Text-to-Speech engine. This page does not download new AI voices.',
            style: TextStyle(fontSize: 10, color: Colors.white38, height: 1.4)),
        ]),
    );
  }
}
