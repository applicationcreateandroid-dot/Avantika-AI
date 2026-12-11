import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/firebase_bootstrap.dart';
import 'screens/chat_screen.dart';
import 'screens/voice_screen.dart';
import 'screens/history_screen.dart';

const _bg = Color(0xFF080D1B);
const _panel = Color(0xFF17243B);
const _cyan = Color(0xFF62EAF5);
const _blue = Color(0xFF4F91FF);
const _purple = Color(0xFF9270FF);
const _pink = Color(0xFFE18CFF);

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
  int _page = 0;
  bool _voiceOpen = false;
  int _orbStyle = 0;

  @override
  void initState() {
    super.initState();
    _loadOrbStyle();
  }

  Future<void> _loadOrbStyle() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _orbStyle = prefs.getInt('avantika_orb_style') ?? 0);
  }

  Future<void> _setOrbStyle(int style) async {
    setState(() => _orbStyle = style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('avantika_orb_style', style);
  }
  int get _navSelection => _page == 0 ? 0 : _page == 1 ? 1 : _page == 2 ? 3 : 4;

  Future<void> _openVoice() async {
    if (_voiceOpen) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _voiceOpen = true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(.72),
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * .78,
        decoration: const BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          border: Border(top: BorderSide(color: Colors.white24)),
        ),
        child: const SafeArea(child: VoiceScreen()),
      ),
    );
    if (mounted) setState(() => _voiceOpen = false);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [HomeScreen(onChatTap: () => setState(() => _page = 1), orbStyle: _orbStyle), const ChatScreen(), const HistoryScreen(), SettingsScreen(orbStyle: _orbStyle, onOrbStyleChanged: _setOrbStyle)];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        title: Row(children: [
          Container(width: 36, height: 36, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [_cyan, _blue, _purple])), child: const Icon(Icons.auto_awesome, color: _bg, size: 20)),
          const SizedBox(width: 10),
          const Text('Avantika', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .2)),
          const SizedBox(width: 5),
          const Text('AI', style: TextStyle(color: _cyan, fontWeight: FontWeight.w900)),
        ]),
        actions: const [Padding(padding: EdgeInsets.only(right: 18), child: Center(child: Icon(Icons.circle, color: Color(0xFF52E6A5), size: 9)))],
      ),
      body: Stack(children: [
        const Positioned(top: -110, right: -100, child: _GlowBlob(color: _purple, size: 260)),
        const Positioned(bottom: -130, left: -110, child: _GlowBlob(color: _blue, size: 270)),
        SafeArea(child: IndexedStack(index: _page, children: pages)),
      ]),
      bottomNavigationBar: _BottomNav(selected: _navSelection, voiceActive: _voiceOpen, onSelect: (v) {
        if (v == 2) { _openVoice(); return; }
        setState(() => _page = v == 0 ? 0 : v == 1 ? 1 : v == 3 ? 2 : 3);
      }),
    );
  }
}

class _GlowBlob extends StatelessWidget {
  const _GlowBlob({required this.color, required this.size});
  final Color color; final double size;
  @override
  Widget build(BuildContext context) => IgnorePointer(child: Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: color.withOpacity(.15), blurRadius: 100, spreadRadius: 25)])));
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.selected, required this.voiceActive, required this.onSelect});
  final int selected;
  final bool voiceActive;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: Padding(
    padding: const EdgeInsets.fromLTRB(12, 5, 12, 10),
    child: ClipRRect(borderRadius: BorderRadius.circular(27), child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
      child: Container(height: 84, decoration: BoxDecoration(color: const Color(0xE6192942), borderRadius: BorderRadius.circular(27), border: Border.all(color: Colors.white.withOpacity(.13))),
        child: Row(children: [
          _NavItem(icon: Icons.home_rounded, label: 'Home', active: selected == 0, onTap: () => onSelect(0)),
          _NavItem(icon: Icons.chat_bubble_rounded, label: 'Chat', active: selected == 1, onTap: () => onSelect(1)),
          Expanded(child: Center(child: Transform.translate(offset: const Offset(0, -7), child: GestureDetector(onTap: () => onSelect(2), child: Container(width: 58, height: 58, decoration: BoxDecoration(shape: BoxShape.circle, gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_cyan, _blue, _purple]), boxShadow: [BoxShadow(color: _cyan.withOpacity(.32), blurRadius: 22, spreadRadius: 1)], border: Border.all(color: Colors.white.withOpacity(.7), width: 1.4)), child: Icon(voiceActive ? Icons.pause_rounded : Icons.mic_rounded, color: _bg, size: 29)))))),
          _NavItem(icon: Icons.history_rounded, label: 'History', active: selected == 3, onTap: () => onSelect(3)),
          _NavItem(icon: Icons.settings_rounded, label: 'Settings', active: selected == 4, onTap: () => onSelect(4)),
        ]),
      ),
    )),
  ));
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
  const HomeScreen({super.key, required this.onChatTap, required this.orbStyle});
  final VoidCallback onChatTap;
  final int orbStyle;
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(22, 16, 22, 26), children: [
    const Text('YOUR AI COMPANION', style: TextStyle(color: _cyan, letterSpacing: 2.2, fontSize: 10, fontWeight: FontWeight.w800)),
    const SizedBox(height: 10),
    const Text('Hello, there ✨', style: TextStyle(color: Colors.white70, fontSize: 16)),
    const SizedBox(height: 5),
    const Text('What shall we\ndo today?', style: TextStyle(fontSize: 31, height: 1.13, fontWeight: FontWeight.w800, letterSpacing: -.6)),
    const SizedBox(height: 10),
    const Center(child: _AvantikaAvatar()),
    const SizedBox(height: 2),
    const Center(child: Text('YOUR HOLOGRAPHIC COMPANION', style: TextStyle(color: _pink, fontSize: 9, letterSpacing: 1.8, fontWeight: FontWeight.w800))),
    const SizedBox(height: 10),
    Center(child: _AssistantOrb(style: orbStyle)),
    const SizedBox(height: 2),
    const Center(child: Text('AVANTIKA IS READY', style: TextStyle(color: _cyan, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800))),
    const SizedBox(height: 7),
    const Center(child: Text('Tap the mic to start talking', style: TextStyle(color: Colors.white54, fontSize: 12))),
    const SizedBox(height: 24),
    const Text('Quick access', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
    const SizedBox(height: 12),
    Row(children: [
      Expanded(child: _QuickTile(icon: Icons.chat_bubble_outline_rounded, title: 'Start chat', subtitle: 'Ask anything', color: _cyan, onTap: onChatTap)),
      const SizedBox(width: 10),
      const Expanded(child: _QuickTile(icon: Icons.auto_awesome_rounded, title: 'Smart help', subtitle: 'Ideas & answers', color: _purple)),
    ]),
    const SizedBox(height: 16),
    const _GlassCard(child: Row(children: [
      Icon(Icons.translate_rounded, color: _cyan, size: 23), SizedBox(width: 13),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Hindi + English', style: TextStyle(fontWeight: FontWeight.w700)),
        SizedBox(height: 3), Text('Talk or type in the language you prefer.', style: TextStyle(color: Colors.white60, fontSize: 12)),
      ])),
      Icon(Icons.check_circle_rounded, color: Color(0xFF52E6A5), size: 18),
    ])),
  ]);
}


class _AvantikaAvatar extends StatefulWidget {
  const _AvantikaAvatar();
  @override
  State<_AvantikaAvatar> createState() => _AvantikaAvatarState();
}

class _AvantikaAvatarState extends State<_AvantikaAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _breath,
    builder: (context, child) {
      final scale = .985 + _breath.value * .025;
      return SizedBox(
        width: 190, height: 184,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            width: 154, height: 154,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                _purple.withOpacity(.28), _blue.withOpacity(.12), Colors.transparent,
              ]),
              boxShadow: [BoxShadow(color: _cyan.withOpacity(.18), blurRadius: 34, spreadRadius: 8)],
            ),
          ),
          Transform.scale(
            scale: scale,
            child: CustomPaint(
              size: const Size(166, 178),
              painter: _HolographicAvatarPainter(
                glow: .65 + _breath.value * .25,
                blink: _breath.value > .94 ? (_breath.value - .94) / .06 : 0,
              ),
            ),
          ),
          const Positioned(top: 15, right: 26, child: _OrbStar(size: 4)),
          const Positioned(left: 22, bottom: 28, child: _OrbStar(size: 3)),
          const Positioned(right: 24, bottom: 42, child: _OrbStar(size: 3)),
        ]),
      );
    },
  );
}

class _HolographicAvatarPainter extends CustomPainter {
  _HolographicAvatarPainter({required this.glow, required this.blink});
  final double glow;
  final double blink;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = _cyan.withOpacity(glow);

    final shoulders = Path()
      ..moveTo(24, 174)
      ..cubicTo(27, 145, 49, 132, 68, 129)
      ..lineTo(98, 129)
      ..cubicTo(119, 134, 140, 148, 143, 174)
      ..close();
    p.shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF73F2F2), Color(0xFF477DDB), Color(0xFF9A69E9)],
    ).createShader(const Rect.fromLTWH(20, 125, 130, 52));
    canvas.drawPath(shoulders, p);
    canvas.drawPath(shoulders, outline);

    p.shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFF172B62), Color(0xFF542F86), Color(0xFF1C6D91)],
    ).createShader(const Rect.fromLTWH(37, 13, 94, 135));
    final hair = Path()
      ..moveTo(39, 78)
      ..cubicTo(30, 23, 57, 7, 84, 8)
      ..cubicTo(122, 8, 137, 38, 126, 91)
      ..lineTo(130, 139)
      ..cubicTo(113, 150, 104, 132, 105, 111)
      ..lineTo(57, 111)
      ..cubicTo(56, 137, 47, 150, 34, 137)
      ..close();
    canvas.drawPath(hair, p);
    canvas.drawPath(hair, outline);

    p.shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFFFFE1D8), Color(0xFFDCA6C5)],
    ).createShader(const Rect.fromLTWH(63, 53, 42, 88));
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(69, 111, 28, 28), const Radius.circular(9)), p,
    );
    canvas.drawOval(const Rect.fromLTWH(54, 31, 58, 86), p);
    p.shader = null;
    canvas.drawOval(const Rect.fromLTWH(54, 31, 58, 86), outline);

    p.color = const Color(0xFFFF9BB8).withOpacity(.38);
    canvas.drawCircle(const Offset(65, 88), 6, p);
    canvas.drawCircle(const Offset(101, 88), 6, p);

    p.shader = const LinearGradient(
      colors: [Color(0xFF172B62), Color(0xFF8C55C7)],
    ).createShader(const Rect.fromLTWH(45, 17, 80, 54));
    final fringe = Path()
      ..moveTo(43, 67)
      ..cubicTo(38, 31, 55, 14, 82, 16)
      ..cubicTo(107, 13, 124, 31, 119, 62)
      ..cubicTo(105, 48, 94, 43, 82, 47)
      ..cubicTo(68, 43, 56, 53, 43, 67)
      ..close();
    canvas.drawPath(fringe, p);
    p.shader = null;
    p.color = const Color(0xFF253D79);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(48, 65, 9, 66), const Radius.circular(7)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(109, 64, 9, 67), const Radius.circular(7)), p);

    final detail = Paint()
      ..color = const Color(0xFF26365F)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(65, 68), const Offset(76, 68), detail);
    canvas.drawLine(const Offset(90, 68), const Offset(101, 68), detail);
    p.color = const Color(0xFF4CE8F0);
    canvas.drawCircle(const Offset(71, 73), 2.8, p);
    canvas.drawCircle(const Offset(95, 73), 2.8, p);
    if (blink > 0) {
      final lid = Paint()
        ..color = const Color(0xFFFFD4D0)
        ..strokeWidth = 5.5 * blink
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(65, 73), const Offset(77, 73), lid);
      canvas.drawLine(const Offset(89, 73), const Offset(101, 73), lid);
      final lash = Paint()
        ..color = _purple.withOpacity(blink)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(65, 70), const Offset(77, 70), lash);
      canvas.drawLine(const Offset(89, 70), const Offset(101, 70), lash);
    }
    detail.strokeWidth = 1.5;
    canvas.drawLine(const Offset(83, 73), const Offset(80, 84), detail);
    final smile = Path()
      ..moveTo(75, 97)
      ..quadraticBezierTo(83, 103, 92, 97);
    detail.color = const Color(0xFF9B527A);
    canvas.drawPath(smile, detail);

    p.color = Colors.white.withOpacity(.75);
    canvas.drawCircle(const Offset(83, 151), 3, p);
    final trace = Paint()
      ..color = _cyan.withOpacity(.55)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawArc(const Rect.fromLTWH(28, 20, 110, 150), 3.7, 2.8, false, trace);
  }

  @override
  bool shouldRepaint(covariant _HolographicAvatarPainter oldDelegate) =>
      oldDelegate.glow != glow;
}

class _AssistantOrb extends StatefulWidget {
  const _AssistantOrb({required this.style});
  final int style;
  @override
  State<_AssistantOrb> createState() => _AssistantOrbState();
}

class _AssistantOrbState extends State<_AssistantOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palettes = <List<Color>>[
      [_cyan, _blue, _purple],
      [const Color(0xFF39F5D6), const Color(0xFF168CFF), const Color(0xFF6557FF)],
      [const Color(0xFFFF8A5B), const Color(0xFFFF4FA3), const Color(0xFF8D5CFF)],
      [const Color(0xFFB8F7FF), const Color(0xFF65A8FF), const Color(0xFFB78CFF)],
      [const Color(0xFFFFD166), const Color(0xFFFF8A3D), const Color(0xFFE94B8A)],
    ];
    final palette = palettes[widget.style.clamp(0, 4)];
    final orbIcons = [Icons.auto_awesome_rounded, Icons.bolt_rounded, Icons.blur_on_rounded, Icons.diamond_rounded, Icons.wb_sunny_rounded];
    final icon = orbIcons[widget.style.clamp(0, 4)];
    return SizedBox(
    width: 218,
    height: 218,
    child: AnimatedBuilder(
      animation: _spin,
      builder: (context, child) {
        final angle = _spin.value * 2 * 3.141592653589793;
        final pulse = 1 + 0.035 * (0.5 + 0.5 *
            (1 - ((_spin.value * 2) % 2 - 1).abs()));
        return Stack(alignment: Alignment.center, children: [
          // Soft galaxy halo behind the energy core.
          Container(
            width: 190,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(colors: [
                _blue.withOpacity(.16),
                _purple.withOpacity(.10),
                Colors.transparent,
              ]),
              boxShadow: [
                BoxShadow(color: _purple.withOpacity(.18), blurRadius: 42, spreadRadius: 8),
              ],
            ),
          ),
          // First tilted orbital path.
          Transform.rotate(
            angle: angle,
            child: Transform.scale(
              scaleY: .43,
              child: Container(
                width: 210,
                height: 210,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _cyan.withOpacity(.72), width: 1.5),
                  boxShadow: [BoxShadow(color: _cyan.withOpacity(.22), blurRadius: 14)],
                ),
              ),
            ),
          ),
          // Counter-rotating purple orbital path.
          Transform.rotate(
            angle: -angle * .72,
            child: Transform.scale(
              scaleY: .58,
              child: Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: _purple.withOpacity(.72), width: 1.4),
                ),
              ),
            ),
          ),
          // Outer energy ring with moving satellites.
          Transform.rotate(
            angle: angle,
            child: Container(
              width: 204,
              height: 204,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _blue.withOpacity(.34), width: 1.2),
              ),
              child: Stack(children: const [
                Positioned(top: 12, left: 96, child: _OrbDot()),
                Positioned(bottom: 12, right: 96, child: _OrbDot()),
              ]),
            ),
          ),
          Transform.rotate(
            angle: -angle * 1.35,
            child: Container(
              width: 158,
              height: 158,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _purple.withOpacity(.48), width: 1.3),
                gradient: RadialGradient(colors: [
                  _purple.withOpacity(.16),
                  _blue.withOpacity(.06),
                  Colors.transparent,
                ]),
              ),
              child: const Align(alignment: Alignment.topCenter, child: _OrbDot()),
            ),
          ),
          // Glowing central AI energy sphere.
          Transform.scale(
            scale: pulse,
            child: Container(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: palette,
                ),
                boxShadow: [
                  BoxShadow(color: _cyan.withOpacity(.42), blurRadius: 34, spreadRadius: 3),
                  BoxShadow(color: _purple.withOpacity(.28), blurRadius: 48, spreadRadius: 6),
                ],
              ),
              child: Stack(alignment: Alignment.center, children: [
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(.28), width: 1),
                    gradient: RadialGradient(colors: [
                      Colors.white.withOpacity(.30),
                      Colors.transparent,
                    ]),
                  ),
                ),
                // Glossy glass highlights for a polished energy-core finish.
                Positioned(
                  top: 13,
                  left: 24,
                  child: Transform.rotate(
                    angle: -0.48,
                    child: Container(
                      width: 48,
                      height: 13,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: LinearGradient(
                          colors: [Colors.white.withOpacity(.62), Colors.white.withOpacity(.02)],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 17,
                  bottom: 22,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(.20),
                      boxShadow: [BoxShadow(color: Colors.white.withOpacity(.30), blurRadius: 12)],
                    ),
                  ),
                ),
                Transform.rotate(
                  angle: -angle,
                  child: Icon(icon, color: _bg, size: widget.style == 3 ? 46 : 51),
                ),
              ]),
            ),
          ),
          // Tiny orbiting star points.
          Transform.rotate(
            angle: angle * 1.6,
            child: const SizedBox(
              width: 218,
              height: 218,
              child: Stack(children: [
                Positioned(left: 25, top: 48, child: _OrbStar(size: 4)),
                Positioned(right: 22, bottom: 48, child: _OrbStar(size: 5)),
                Positioned(right: 42, top: 20, child: _OrbStar(size: 3)),
                Positioned(left: 48, bottom: 20, child: _OrbStar(size: 3)),
              ]),
            ),
          ),
        ]);
      },
    ),
  );
  }
}

class _OrbStar extends StatelessWidget {
  const _OrbStar({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withOpacity(.9),
      boxShadow: [BoxShadow(color: _cyan.withOpacity(.9), blurRadius: 9, spreadRadius: 1)],
    ),
  );
}

class _OrbDot extends StatelessWidget {
  const _OrbDot();
  @override
  Widget build(BuildContext context) => Container(width: 8, height: 8, decoration: BoxDecoration(shape: BoxShape.circle, color: _cyan, boxShadow: [BoxShadow(color: _cyan.withOpacity(.8), blurRadius: 12)]));
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(22), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white.withOpacity(.055), borderRadius: BorderRadius.circular(22), border: Border.all(color: Colors.white.withOpacity(.12))), child: child)));
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({required this.icon, required this.title, required this.subtitle, required this.color, this.onTap});
  final IconData icon; final String title, subtitle; final Color color; final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(20), child: _GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Icon(icon, color: color, size: 25), const SizedBox(height: 13),
    Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
    const SizedBox(height: 4), Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 11)),
  ])));
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.orbStyle, required this.onOrbStyleChanged});
  final int orbStyle;
  final ValueChanged<int> onOrbStyleChanged;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _mode = 0;
  static const _modes = [
    ('Assistant', 'Everyday help and general questions', Icons.auto_awesome_rounded),
    ('Study', 'Learn topics with simple explanations', Icons.school_rounded),
    ('Work', 'Writing, planning and productivity', Icons.work_outline_rounded),
    ('Creative', 'Ideas, stories and brainstorming', Icons.lightbulb_outline_rounded),
    ('Focus', 'Short, clear and distraction-free replies', Icons.center_focus_strong_rounded),
  ];
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(18, 12, 18, 18), children: [
    const Text('Personalise', style: TextStyle(color: _cyan, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    const Text('Settings', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
    const SizedBox(height: 5),
    const Text('Make Avantika feel like your own.', style: TextStyle(color: Colors.white54)),
    const SizedBox(height: 16),
    const Text('Choose assistant mode', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    for (int i = 0; i < _modes.length; i++) ...[
      _ModeTile(icon: _modes[i].$3, title: _modes[i].$1, subtitle: _modes[i].$2, selected: _mode == i, onTap: () => setState(() => _mode = i)),
      const SizedBox(height: 7),
    ],
    const SizedBox(height: 9),
    const Text('Orb style', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    _OrbStylePicker(selected: widget.orbStyle, onChanged: widget.onOrbStyleChanged),
    const SizedBox(height: 14),
    const Text('Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
    const SizedBox(height: 7),
    const _PreferenceTile(icon: Icons.language_rounded, title: 'Language', value: 'Hindi / English'),
    const SizedBox(height: 6),
    const _PreferenceTile(icon: Icons.record_voice_over_rounded, title: 'Voice', value: 'Installed Android voices'),
    const SizedBox(height: 9),
    const _PreferenceTile(icon: Icons.palette_outlined, title: 'Theme', value: 'Midnight glass • Cyan / Blue / Purple'),
    const SizedBox(height: 9),
    const _PreferenceTile(icon: Icons.hearing_rounded, title: 'Hey Avantika', value: 'Wake-word support — next update'),
    const SizedBox(height: 18),
    const Center(child: Text('AVANTIKA AI  •  PERSONAL ASSISTANT', style: TextStyle(color: Colors.white30, fontSize: 9, letterSpacing: 1.5))),
  ]);
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.icon, required this.title, required this.subtitle, required this.selected, required this.onTap});
  final IconData icon; final String title, subtitle; final bool selected; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(onTap: onTap, borderRadius: BorderRadius.circular(19), child: AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10), decoration: BoxDecoration(color: selected ? _blue.withOpacity(.20) : _panel.withOpacity(.78), borderRadius: BorderRadius.circular(19), border: Border.all(color: selected ? _cyan.withOpacity(.65) : Colors.white.withOpacity(.09))), child: Row(children: [
    Container(width: 38, height: 38, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [selected ? _cyan : _blue.withOpacity(.7), _purple.withOpacity(.8)])), child: Icon(icon, color: _bg, size: 21)),
    const SizedBox(width: 13),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 3), Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 10)),
    ])),
    Icon(selected ? Icons.check_circle_rounded : Icons.circle_outlined, color: selected ? _cyan : Colors.white30, size: 20),
  ])));
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile({required this.icon, required this.title, required this.value});
  final IconData icon; final String title, value;
  @override
  Widget build(BuildContext context) => _GlassCard(child: Row(children: [
    Icon(icon, color: _cyan, size: 21), const SizedBox(width: 13),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 3), Text(value, style: const TextStyle(color: Colors.white60, fontSize: 10)),
    ])),
    const Icon(Icons.chevron_right_rounded, color: Colors.white54, size: 21),
  ]));
}


class _OrbStylePicker extends StatelessWidget {
  const _OrbStylePicker({required this.selected, required this.onChanged});
  final int selected;
  final ValueChanged<int> onChanged;
  static const names = ['Galaxy', 'Neon', 'Plasma', 'Crystal', 'Solar'];
  static const colors = [Color(0xFF62EAF5), Color(0xFF39F5D6), Color(0xFFFF8A5B), Color(0xFFB8F7FF), Color(0xFFFFD166)];
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: List.generate(5, (i) => InkWell(
    borderRadius: BorderRadius.circular(16), onTap: () => onChanged(i),
    child: AnimatedContainer(duration: const Duration(milliseconds: 180), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10), decoration: BoxDecoration(color: selected == i ? colors[i].withOpacity(.18) : Colors.white.withOpacity(.045), borderRadius: BorderRadius.circular(16), border: Border.all(color: selected == i ? colors[i] : Colors.white24)), child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.circle, size: 10, color: colors[i]), const SizedBox(width: 7), Text(names[i], style: TextStyle(fontSize: 12, fontWeight: selected == i ? FontWeight.w800 : FontWeight.w500))]))
  )));
}
