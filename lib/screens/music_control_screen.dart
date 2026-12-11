import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const _cyan = Color(0xFF55D9F5);
const _blue = Color(0xFF548CFF);
const _purple = Color(0xFF9A78FF);

class MusicControlScreen extends StatefulWidget {
  const MusicControlScreen({super.key});

  @override
  State<MusicControlScreen> createState() => _MusicControlScreenState();
}

class _MusicControlScreenState extends State<MusicControlScreen> {
  final _search = TextEditingController();
  String _status = 'Choose a music app or search for a song.';
  bool _busy = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri, String message) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (mounted) {
        setState(() => _status = opened
            ? message
            : 'App or link could not be opened. Check that a supported music app is installed.');
      }
    } catch (_) {
      if (mounted) setState(() => _status = 'Could not open this music service on your phone.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _searchMusic(String service) async {
    final query = _search.text.trim();
    if (query.isEmpty) {
      setState(() => _status = 'First enter a song, artist or album name.');
      return;
    }
    final encoded = Uri.encodeComponent(query);
    switch (service) {
      case 'YouTube Music':
        await _open(Uri.parse('https://music.youtube.com/search?q=$encoded'),
            'YouTube Music search opened for: $query');
        break;
      case 'Spotify':
        await _open(Uri.parse('https://open.spotify.com/search/$encoded'),
            'Spotify search opened for: $query');
        break;
      case 'JioSaavn':
        await _open(Uri.parse('https://www.jiosaavn.com/search/song/$encoded'),
            'JioSaavn search opened for: $query');
        break;
    }
  }

  Widget _serviceCard({
    required IconData icon,
    required String name,
    required String subtitle,
    required List<Color> colors,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: _busy ? null : onTap,
    borderRadius: BorderRadius.circular(20),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xCC18233A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(.12)),
          ),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: LinearGradient(colors: colors),
              ),
              child: Icon(icon, color: const Color(0xFF07101F), size: 26),
            ),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Text(subtitle, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            ])),
            const Icon(Icons.open_in_new_rounded, color: _cyan, size: 19),
          ]),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF08111F),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Row(children: [
        Icon(Icons.graphic_eq_rounded, color: _cyan),
        SizedBox(width: 9),
        Text('Music Control'),
      ]),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [_blue.withOpacity(.25), _purple.withOpacity(.18), _cyan.withOpacity(.10)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: Colors.white.withOpacity(.13)),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.music_note_rounded, color: _cyan, size: 34),
            SizedBox(height: 10),
            Text('Your music, one place', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            SizedBox(height: 6),
            Text('Open a music service or search for a song and continue listening there.',
              style: TextStyle(color: Colors.white70, height: 1.45)),
          ]),
        ),
        const SizedBox(height: 20),
        const Text('SEARCH MUSIC', style: TextStyle(color: _cyan, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
        const SizedBox(height: 9),
        TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _searchMusic('YouTube Music'),
          decoration: InputDecoration(
            hintText: 'Song, artist or album…',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: const Color(0xCC18233A),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: BorderSide.none),
            suffixIcon: IconButton(
              tooltip: 'Search YouTube Music',
              onPressed: _busy ? null : () => _searchMusic('YouTube Music'),
              icon: const Icon(Icons.arrow_forward_rounded, color: _cyan),
            ),
          ),
        ),
        const SizedBox(height: 9),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _searchChip('YouTube Music', () => _searchMusic('YouTube Music')),
          _searchChip('Spotify', () => _searchMusic('Spotify')),
          _searchChip('JioSaavn', () => _searchMusic('JioSaavn')),
        ]),
        const SizedBox(height: 24),
        const Text('MUSIC APPS', style: TextStyle(color: _cyan, fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _serviceCard(
          icon: Icons.play_circle_fill_rounded,
          name: 'YouTube Music',
          subtitle: 'Open music and playlists',
          colors: const [_cyan, _blue],
          onTap: () => _open(Uri.parse('https://music.youtube.com/'), 'YouTube Music opened.'),
        ),
        const SizedBox(height: 10),
        _serviceCard(
          icon: Icons.music_video_rounded,
          name: 'Spotify',
          subtitle: 'Open your music library',
          colors: const [_cyan, Color(0xFF63E6A5)],
          onTap: () => _open(Uri.parse('https://open.spotify.com/'), 'Spotify opened.'),
        ),
        const SizedBox(height: 10),
        _serviceCard(
          icon: Icons.library_music_rounded,
          name: 'JioSaavn',
          subtitle: 'Explore songs and playlists',
          colors: const [_purple, _blue],
          onTap: () => _open(Uri.parse('https://www.jiosaavn.com/'), 'JioSaavn opened.'),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.045),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, color: _cyan, size: 19),
            const SizedBox(width: 9),
            Expanded(child: Text(
              _status + '\nPlay, pause, next and previous controls depend on Android media-session support in the music app; direct playback control is not enabled in this first version.',
              style: const TextStyle(color: Colors.white70, fontSize: 11, height: 1.5),
            )),
          ]),
        ),
        if (_busy) const Padding(
          padding: EdgeInsets.only(top: 14),
          child: LinearProgressIndicator(minHeight: 2, color: _cyan),
        ),
      ],
    ),
  );

  Widget _searchChip(String label, VoidCallback onTap) => ActionChip(
    label: Text(label, style: const TextStyle(color: _cyan, fontSize: 11)),
    backgroundColor: Colors.white.withOpacity(.06),
    side: BorderSide(color: Colors.white.withOpacity(.12)),
    onPressed: _busy ? null : onTap,
  );
}
