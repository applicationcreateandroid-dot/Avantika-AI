import 'package:firebase_ai/firebase_ai.dart';
import 'chat_history_store.dart';

class GeminiChatService {
  GeminiChatService() : _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.8-flash',
    generationConfig: GenerationConfig(maxOutputTokens: 512),
    systemInstruction: Content.system(
      'You are Avantika AI, a helpful personal assistant. Reply naturally in the language used by the user, including Hindi, Hinglish, English and Bengali. Preserve the user script. Be clear, warm, accurate, and honest about uncertainty. Never claim to perform actions you have not performed.',
    ),
  );

  final GenerativeModel _model;

  Future<String> reply(List<ChatMessage> history, String prompt) async {
    final recent = history.length > 10 ? history.sublist(history.length - 10) : history;
    final contents = recent.map((m) => m.role == 'model'
      ? Content.model([TextPart(m.text)])
      : Content.text(m.text)).toList();
    final chat = _model.startChat(history: contents);
    final response = await chat.sendMessage(Content.text(prompt));
    final answer = response.text?.trim();
    if (answer == null || answer.isEmpty) throw StateError('AI returned an empty response.');
    return answer;
  }
}
