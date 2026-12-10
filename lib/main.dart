import 'dart:ui';
import 'package:flutter/material.dart';
import 'services/firebase_bootstrap.dart';
import 'screens/chat_screen.dart';
import 'screens/voice_screen.dart';
import 'screens/history_screen.dart';

const _bg = Color(0xFF080D1B);
const _cyan = Color(0xFF55D9F5);
const _purple = Color(0xFF9B8CFF);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.initialize();
  runApp(const AvantikaApp());
}

class AvantikaApp extends StatelessWidget {
  const AvantikaApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Avantika AI',
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: _bg,
      colorScheme: ColorScheme.fromSeed(seedColor: _cyan, brightness: Brightness.dark),
      useMaterial3: true,
      fontFamily: 'Roboto',
    ),
    home: const MainShell(),
  );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    const pages = [HomeScreen(), ChatScreen(), VoiceScreen(), HistoryScreen(), SettingsScreen()];
    const labels = ['Home', 'Chat', 'Mic', 'History', 'Settings'];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _bg,
        title: Row(children: [
          Container(width: 34, height: 34, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [_cyan, _purple])), child: const Icon(Icons.auto_awesome, color: _bg, size: 19)),
          const SizedBox(width: 10),
          const Text('Avantika', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(width: 5),
          const Text('AI', style: TextStyle(color: _cyan, fontWeight: FontWeight.w900)),
        ]),
        actions: [Padding(padding: const EdgeInsets.only(right: 18), child: Center(child: Text(labels[_index], style: const TextStyle(color: Colors.white54, fontSize: 12))))],
      ),
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: _BottomNav(selected: _index, onSelect: (v) => setState(() => _index = v)),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: Padding(
    padding: const EdgeInsets.fromLTRB(12, 5, 12, 10),
    child: ClipRRect(borderRadius: BorderRadius.circular(26), child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
      child: Container(height: 72, decoration: BoxDecoration(color: const Color(0xFF18233A).withOpacity(.86), borderRadius: BorderRadius.circular(26), border: Border.all(color: Colors.white12)),
        child: Row(children: [
          _NavItem(icon: Icons.home_rounded, label: 'Home', active: selected == 0, onTap: () => onSelect(0)),
          _NavItem(icon: Icons.chat_bubble_rounded, label: 'Chat', active: selected == 1, onTap: () => onSelect(1)),
          Expanded(child: Center(child: Transform.translate(offset: const Offset(0, -7), child: GestureDetector(onTap: () => onSelect(2), child: Container(width: 58, height: 58, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [_cyan, _purple]), boxShadow: [BoxShadow(color: _cyan.withOpacity(.3), blurRadius: 18)], border: Border.all(color: Colors.white54)), child: const Icon(Icons.mic_rounded, color: _bg, size: 28)))))),
          _NavItem(icon: Icons.history_rounded, label: 'History', active: selected == 3, onTap: () => onSelect(3)),
          _NavItem(icon: Icons.settings_rounded, label: 'Settings', active: selected == 4, onTap: () => onSelect(4)),
        ]),
      ),
    )),
  ));
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});
  final IconData icon; final String label; final bool active; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = active ? _cyan : Colors.white54;
    return Expanded(child: InkWell(onTap: onTap, child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: c, size: 21), const SizedBox(height: 4),
      Text(label, style: TextStyle(color: c, fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
    ])));
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const SizedBox(height: 18),
    const Text('Hello there 👋', style: TextStyle(color: Colors.white60)),
    const SizedBox(height: 8),
    const Text('How can I help\nyou today?', style: TextStyle(fontSize: 32, height: 1.15, fontWeight: FontWeight.w800)),
    const SizedBox(height: 24),
    _GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
      Row(children: [Icon(Icons.auto_awesome, color: _cyan), SizedBox(width: 8), Text('AVANTIKA AI', style: TextStyle(color: _cyan, letterSpacing: 2, fontSize: 11, fontWeight: FontWeight.w800))]),
      SizedBox(height: 16), Text('Your personal assistant', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
      SizedBox(height: 8), Text('Chat, speak and keep your conversations in one place.', style: TextStyle(color: Colors.white60, height: 1.5)),
    ])),
    const SizedBox(height: 22),
    const Text('Your assistant features', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
    const SizedBox(height: 12),
    const _Feature(icon: Icons.chat_bubble_outline, title: 'AI Chat', subtitle: 'Hindi and English text chat'),
    const SizedBox(height: 10),
    const _Feature(icon: Icons.mic_none_rounded, title: 'Voice assistant', subtitle: 'Speech input and spoken replies'),
    const SizedBox(height: 10),
    const _Feature(icon: Icons.history_rounded, title: 'Chat history', subtitle: 'Saved locally on this phone'),
  ]);

}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(22), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white.withOpacity(.055), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white.withOpacity(.12))), child: child)));
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.title, required this.subtitle});
  final IconData icon; final String title; final String subtitle;
  @override
  Widget build(BuildContext context) => _GlassCard(child: Row(children: [
    Icon(icon, color: _cyan, size: 25), const SizedBox(width: 14),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
    ])),
  ]));
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: const [
    Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
    SizedBox(height: 8), Text('Personalise your Avantika AI experience.', style: TextStyle(color: Colors.white54)),
    SizedBox(height: 22),
    _SettingRow(icon: Icons.language_rounded, title: 'Language', value: 'Hindi / English'),
    SizedBox(height: 10), _SettingRow(icon: Icons.record_voice_over_rounded, title: 'Voice', value: 'Android installed voices'),
    SizedBox(height: 10), _SettingRow(icon: Icons.palette_outlined, title: 'Appearance', value: 'Dark glassmorphism'),
    SizedBox(height: 10), _SettingRow(icon: Icons.info_outline_rounded, title: 'About', value: 'Avantika AI'),
  ]);
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.icon, required this.title, required this.value});
  final IconData icon; final String title; final String value;
  @override
  Widget build(BuildContext context) => _GlassCard(child: Row(children: [
    Icon(icon, color: _cyan), const SizedBox(width: 14),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3), Text(value, style: const TextStyle(color: Colors.white54, fontSize: 12)),
    ])),
    const Icon(Icons.chevron_right_rounded, color: Colors.white38),
  ]));
}
