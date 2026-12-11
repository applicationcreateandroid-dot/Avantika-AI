import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/firebase_bootstrap.dart';
import '../services/internet_research_service.dart';

const _cyan = Color(0xFF55D9F5);
const _blue = Color(0xFF548CFF);
const _panel = Color(0xCC18233A);

class InternetResearchScreen extends StatefulWidget {
  const InternetResearchScreen({super.key});
  @override
  State<InternetResearchScreen> createState() => _InternetResearchScreenState();
}

class _InternetResearchScreenState extends State<InternetResearchScreen> {
  final _input = TextEditingController();
  final _research = InternetResearchService();
  ResearchResult? _result;
  bool _loading = false;
  String? _error;
  WebViewController? _searchWidget;

  @override
  void dispose() { _input.dispose(); super.dispose(); }

  Future<void> _runResearch([String? suggested]) async {
    final question = (suggested ?? _input.text).trim();
    if (question.isEmpty || _loading) return;
    if (!FirebaseBootstrap.isReady) {
      setState(() => _error = 'Firebase AI setup is required for Internet Research.');
      return;
    }
    _input.text = question;
    FocusScope.of(context).unfocus();
    setState(() { _loading = true; _error = null; _result = null; _searchWidget = null; });
    try {
      final result = await _research.research(question);
      WebViewController? widgetController;
      final html = result.searchWidgetHtml;
      if (html != null && html.trim().isNotEmpty) {
        widgetController = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setBackgroundColor(const Color(0xFF111A2B));
        final document = '<!doctype html><html><head><meta name="viewport" content="width=device-width, initial-scale=1.0"></head><body style="margin:0;background:#111a2b;color:#fff;">$html</body></html>';
        await widgetController.loadHtmlString(document);
      }
      if (mounted) setState(() { _result = result; _searchWidget = widgetController; _loading = false; });
    } catch (e) {
      if (mounted) setState(() {
        _error = 'Research could not be completed. Check internet, Firebase AI setup, model access and quotas.\n$e';
        _loading = false;
      });
    }
  }

  Future<void> _openSource(ResearchSource source) async {
    final uri = Uri.tryParse(source.url);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF080D1B),
    appBar: AppBar(
      backgroundColor: const Color(0xFF080D1B),
      title: const Row(children: [
        Icon(Icons.travel_explore_rounded, color: _cyan), SizedBox(width: 10),
        Text('Internet Research', style: TextStyle(fontWeight: FontWeight.w800)),
      ]),
    ),
    body: SafeArea(child: ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [_blue.withOpacity(.18), _cyan.withOpacity(.07)]),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withOpacity(.12)),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Explore with live web sources', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            SizedBox(height: 7),
            Text('Ask a question. Avantika can use Google Search to find current information and show the sources used.', style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.45)),
          ]),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
          child: Column(children: [
            TextField(controller: _input, minLines: 2, maxLines: 5,
              decoration: const InputDecoration(hintText: 'What do you want to research?', border: InputBorder.none, hintStyle: TextStyle(color: Colors.white38))),
            const Divider(color: Colors.white12),
            Row(children: [
              const Expanded(child: Text('Search the web with AI', style: TextStyle(color: Colors.white54, fontSize: 11))),
              FilledButton.icon(onPressed: _loading ? null : () => _runResearch(),
                icon: const Icon(Icons.search_rounded, size: 18), label: const Text('Research'),
                style: FilledButton.styleFrom(backgroundColor: _blue, foregroundColor: Colors.white)),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        const Text('Try asking', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _suggestion('Latest AI news'), _suggestion('Explain a new technology'),
          _suggestion('Compare two smartphones'), _suggestion('Today’s important headlines'),
        ]),
        if (_loading) ...[
          const SizedBox(height: 24),
          const Center(child: CircularProgressIndicator(color: _cyan)),
          const SizedBox(height: 10),
          const Center(child: Text('Searching the web and preparing a summary…', style: TextStyle(color: Colors.white60, fontSize: 12))),
        ],
        if (_error != null) ...[
          const SizedBox(height: 16),
          _panelCard(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, color: Colors.orangeAccent), const SizedBox(width: 10),
            Expanded(child: Text(_error!, style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4))),
          ])),
        ],
        if (_result != null) ...[
          const SizedBox(height: 22),
          Row(children: [
            const Icon(Icons.auto_awesome_rounded, color: _cyan, size: 20), const SizedBox(width: 8),
            const Expanded(child: Text('Research summary', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            IconButton(tooltip: 'Copy summary', onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _result!.answer));
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Summary copied.')));
            }, icon: const Icon(Icons.copy_rounded, color: _cyan)),
          ]),
          const SizedBox(height: 8),
          _panelCard(child: SelectableText(_result!.answer, style: const TextStyle(fontSize: 13, height: 1.6, color: Colors.white))),
          if (_result!.sources.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Sources (${_result!.sources.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (final source in _result!.sources)
              Padding(padding: const EdgeInsets.only(bottom: 7), child: Material(
                color: _panel, borderRadius: BorderRadius.circular(14),
                child: InkWell(onTap: () => _openSource(source), borderRadius: BorderRadius.circular(14),
                  child: Padding(padding: const EdgeInsets.all(12), child: Row(children: [
                    const Icon(Icons.link_rounded, color: _cyan, size: 19), const SizedBox(width: 10),
                    Expanded(child: Text(source.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
                    const Icon(Icons.open_in_new_rounded, color: Colors.white54, size: 16),
                  ])),
                ),
              )),
          ] else
            const Padding(padding: EdgeInsets.only(top: 12), child: Text(
              'No web citations were returned for this answer. Treat it as an AI response, not a verified web summary.',
              style: TextStyle(color: Colors.orangeAccent, fontSize: 11, height: 1.4))),
          if (_result!.searchQueries.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('Searches used', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            for (final query in _result!.searchQueries)
              Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $query', style: const TextStyle(color: Colors.white54, fontSize: 11))),
          ],
          if (_searchWidget != null) ...[
            const SizedBox(height: 16),
            const Text('Explore Google Search', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 7),
            Container(height: 145, clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: WebViewWidget(controller: _searchWidget!)),
          ],
        ],
        const SizedBox(height: 18),
        const Text('Research uses Firebase AI Logic with Google Search grounding. Internet access, a configured Firebase project, supported model access and applicable quotas are required. AI summaries can contain errors; verify important information using the linked sources.',
          style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.45)),
      ],
    )),
  );

  Widget _suggestion(String label) => ActionChip(
    label: Text(label, style: const TextStyle(color: _cyan, fontSize: 10)),
    backgroundColor: Colors.white.withOpacity(.055),
    side: const BorderSide(color: Colors.white12),
    onPressed: _loading ? null : () => _runResearch(label),
  );

  Widget _panelCard({required Widget child}) => Container(
    width: double.infinity, padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white12)),
    child: child,
  );
}
