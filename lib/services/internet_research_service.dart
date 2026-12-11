import 'package:firebase_ai/firebase_ai.dart';

class ResearchSource {
  const ResearchSource({required this.title, required this.url});
  final String title;
  final String url;
}

class ResearchResult {
  const ResearchResult({
    required this.answer,
    required this.sources,
    this.searchWidgetHtml,
    this.searchQueries = const [],
  });

  final String answer;
  final List<ResearchSource> sources;
  final String? searchWidgetHtml;
  final List<String> searchQueries;
}

class InternetResearchService {
  Future<ResearchResult> research(String question) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.8-flash',
      tools: [Tool.googleSearch()],
      generationConfig: GenerationConfig(maxOutputTokens: 1400),
      systemInstruction: Content.system(
        'You are Avantika AI Research. Answer in the language used by the user. '
        'Use Google Search grounding for current or factual claims whenever useful. '
        'Be balanced, distinguish confirmed facts from uncertainty, and never invent '
        'sources, dates, statistics or quotations. Summarize in clear sections and '
        'mention when reliable information is unavailable.',
      ),
    );

    final response = await model.generateContent([
      Content.text(
        'Research this question and provide a clear, useful summary. '
        'Prioritize recent and trustworthy sources. Include important dates where relevant.\n\n'
        'Question: $question',
      ),
    ]);

    if (response.candidates.isEmpty) {
      throw StateError('Research returned no answer.');
    }
    final candidate = response.candidates.first;
    final answer = candidate.text?.trim();
    if (answer == null || answer.isEmpty) {
      throw StateError('Research returned an empty answer.');
    }

    final metadata = candidate.groundingMetadata;
    final sources = <ResearchSource>[];
    final seen = <String>{};
    for (final chunk in metadata?.groundingChunks ?? const []) {
      final web = chunk.web;
      final uri = web?.uri;
      if (uri == null || !(uri.startsWith('https://') || uri.startsWith('http://'))) {
        continue;
      }
      if (!seen.add(uri)) continue;
      sources.add(ResearchSource(
        title: web?.title?.trim().isNotEmpty == true
            ? web!.title!
            : (web?.domain ?? 'Web source'),
        url: uri,
      ));
    }

    return ResearchResult(
      answer: answer,
      sources: sources,
      searchWidgetHtml: metadata?.searchEntryPoint?.renderedContent,
      searchQueries: metadata?.webSearchQueries ?? const [],
    );
  }
}
