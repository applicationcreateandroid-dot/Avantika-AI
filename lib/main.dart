import 'dart:ui';
import 'package:flutter/material.dart';

void main() => runApp(const AvantikaApp());

const _bg = Color(0xFF080D1B);
const _cyan = Color(0xFF55D9F5);
const _purple = Color(0xFF9B8CFF);

class AvantikaApp extends StatelessWidget {
  const AvantikaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final _pages = const [
    HomeScreen(),
    ChatScreen(),
    MicScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final titles = ['Home', 'Chat', 'Voice assistant', 'History', 'Settings'];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        titleSpacing: 22,
        title: Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [_cyan, _purple]),
              boxShadow: [BoxShadow(color: _cyan.withOpacity(.25), blurRadius: 14)],
            ),
            child: const Icon(Icons.auto_awesome, color: _bg, size: 19),
          ),
          const SizedBox(width: 10),
          const Text('Avantika', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: .4)),
          const SizedBox(width: 6),
          const Text('AI', style: TextStyle(color: _cyan, fontWeight: FontWeight.w800)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(child: Text(titles[_index], style: const TextStyle(color: Colors.white54, fontSize: 12))),
          )
        ],
      ),
      body: SafeArea(child: _pages[_index]),
      bottomNavigationBar: _BottomNav(
        selected: _index,
        onSelect: (value) => setState(() => _index = value),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const _BottomNav({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 5, 12, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFF18233A).withOpacity(.82),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white.withOpacity(.12)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _NavItem(icon: Icons.home_rounded, label: 'Home', active: selected == 0, onTap: () => onSelect(0)),
                  _NavItem(icon: Icons.chat_bubble_rounded, label: 'Chat', active: selected == 1, onTap: () => onSelect(1)),
                  Transform.translate(
                    offset: const Offset(0, -7),
                    child: GestureDetector(
                      onTap: () => onSelect(2),
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [_cyan, _purple], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          boxShadow: [BoxShadow(color: _cyan.withOpacity(.3), blurRadius: 20, spreadRadius: 1)],
                          border: Border.all(color: Colors.white.withOpacity(.55), width: 1.5),
                        ),
                        child: const Icon(Icons.mic_rounded, color: _bg, size: 28),
                      ),
                    ),
                  ),
                  _NavItem(icon: Icons.history_rounded, label: 'History', active: selected == 3, onTap: () => onSelect(3)),
                  _NavItem(icon: Icons.settings_rounded, label: 'Settings', active: selected == 4, onTap: () => onSelect(4)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? _cyan : Colors.white54;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.w400)),
        ]),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const GlassCard({super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.055),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(.11)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 24), children: [
      const SizedBox(height: 12),
      const Text('Hello there 👋', style: TextStyle(color: Colors.white60, fontSize: 15)),
      const SizedBox(height: 7),
      const Text('How can I help\nyou today?', style: TextStyle(fontSize: 32, height: 1.15, fontWeight: FontWeight.w800)),
      const SizedBox(height: 24),
      GlassCard(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [Icon(Icons.auto_awesome, color: _cyan), SizedBox(width: 9), Text('AVANTIKA AI', style: TextStyle(letterSpacing: 2, color: _cyan, fontSize: 11, fontWeight: FontWeight.w800))]),
          const SizedBox(height: 16),
          const Text('Your personal assistant', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
          const SizedBox(height: 7),
          const Text('Chat, speak, and keep your conversations in one place.', style: TextStyle(color: Colors.white60, height: 1.5)),
          const SizedBox(height: 18),
          const Row(children: [Icon(Icons.circle, color: Color(0xFF61E6B2), size: 8), SizedBox(width: 7), Text('Ready for your next step', style: TextStyle(color: Colors.white70, fontSize: 12))]),
        ]),
      ),
      const SizedBox(height: 22),
      const Text('Your workspace', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      const Row(children: [
        Expanded(child: _FeatureTile(icon: Icons.chat_bubble_outline, title: 'Chat', subtitle: 'Start a conversation')),
        SizedBox(width: 12),
        Expanded(child: _FeatureTile(icon: Icons.mic_none_rounded, title: 'Voice', subtitle: 'Talk to Avantika')),
      ]),
      const SizedBox(height: 12),
      const Row(children: [
        Expanded(child: _FeatureTile(icon: Icons.history, title: 'History', subtitle: 'Past conversations')),
        SizedBox(width: 12),
        Expanded(child: _FeatureTile(icon: Icons.tune_rounded, title: 'Settings', subtitle: 'Personalise your app')),
      ]),
    ]);
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _FeatureTile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) => GlassCard(
    padding: const EdgeInsets.all(15),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: _cyan, size: 23),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
    ]),
  );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  final List<String> _messages = [];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
    Expanded(
      child: _messages.isEmpty
        ? Center(child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: const [
              Icon(Icons.forum_outlined, color: _cyan, size: 48),
              SizedBox(height: 15),
              Text('Start a new chat', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
              SizedBox(height: 7),
              Text('Type a message below. AI replies will be connected in a later step.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, height: 1.5)),
            ]),
          ))
        : ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: _messages.length,
            itemBuilder: (context, index) => Align(
              alignment: Alignment.centerRight,
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                constraints: const BoxConstraints(maxWidth: 290),
                decoration: BoxDecoration(color: const Color(0xFF243A55), borderRadius: BorderRadius.circular(18)),
                child: Text(_messages[index]),
              ),
            ),
          ),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        child: Row(children: [
          Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 4, decoration: const InputDecoration(hintText: 'Message Avantika...', border: InputBorder.none))),
          IconButton(
            onPressed: () {
              final text = _controller.text.trim();
              if (text.isEmpty) return;
              setState(() { _messages.add(text); _controller.clear(); });
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chat UI ready. AI connection comes in the next step.')));
            },
            icon: const Icon(Icons.send_rounded, color: _cyan),
          ),
        ]),
      ),
    ),
  ]);
}

class MicScreen extends StatelessWidget {
  const MicScreen({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Text('Talk to Avantika', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        const Text('Your voice space is ready for setup', style: TextStyle(color: Colors.white54)),
        const SizedBox(height: 42),
        Container(
          width: 174, height: 174,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(colors: [_cyan, _purple]), boxShadow: [BoxShadow(color: _cyan.withOpacity(.25), blurRadius: 45, spreadRadius: 8)]),
          child: const Icon(Icons.mic_rounded, color: _bg, size: 76),
        ),
        const SizedBox(height: 32),
        const Text('Microphone feature not connected yet', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('We will add Hindi/English speech recognition and voice replies next. Background “Hey Avantika” needs a separate Android setup.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, height: 1.5)),
      ]),
    ),
  );
}

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Your conversations', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    const Text('Recent chats will appear here.', style: TextStyle(color: Colors.white54)),
    const SizedBox(height: 24),
    const GlassCard(child: Row(children: [
      Icon(Icons.history_rounded, color: _cyan, size: 26),
      SizedBox(width: 13),
      Expanded(child: Text('No saved conversations yet', style: TextStyle(color: Colors.white70))),
    ])),
  ]);
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('Settings', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    const Text('Personalise your Avantika AI experience.', style: TextStyle(color: Colors.white54)),
    const SizedBox(height: 22),
    const _SettingRow(icon: Icons.language_rounded, title: 'Language', value: 'Hindi / English'),
    const SizedBox(height: 10),
    const _SettingRow(icon: Icons.record_voice_over_rounded, title: 'Voice', value: 'To be configured'),
    const SizedBox(height: 10),
    const _SettingRow(icon: Icons.palette_outlined, title: 'Appearance', value: 'Dark glass theme'),
    const SizedBox(height: 10),
    const _SettingRow(icon: Icons.info_outline_rounded, title: 'About', value: 'Avantika AI • Starter'),
  ]);
}

class _SettingRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _SettingRow({required this.icon, required this.title, required this.value});
  @override
  Widget build(BuildContext context) => GlassCard(child: Row(children: [
    Icon(icon, color: _cyan, size: 23),
    const SizedBox(width: 14),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3),
      Text(value, style: const TextStyle(color: Colors.white54, fontSize: 12)),
    ])),
    const Icon(Icons.chevron_right_rounded, color: Colors.white38),
  ]));
}
