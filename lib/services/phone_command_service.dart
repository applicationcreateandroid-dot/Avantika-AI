import 'package:url_launcher/url_launcher.dart';

/// Handles a small set of safe, on-device voice shortcuts.
/// External apps are opened through Android app links; messages remain in
/// the target app for the user to review and send.
class PhoneCommandService {
  PhoneCommandService._();

  static Future<String?> handle(String rawCommand) async {
    final command = rawCommand.trim().toLowerCase();
    if (command.isEmpty) return null;

    if (_hasAny(command, ['music kholo', 'open music', 'spotify kholo', 'open spotify', 'jiosaavn kholo', 'open jiosaavn', 'youtube music kholo', 'open youtube music', 'म्यूजिक खोलो', 'गाना चलाओ'])) {
      final Uri musicUri = command.contains('spotify')
          ? Uri.parse('https://open.spotify.com/')
          : command.contains('jiosaavn')
              ? Uri.parse('https://www.jiosaavn.com/')
              : Uri.parse('https://music.youtube.com/');
      return _open(musicUri, 'Music app खोल रहा हूँ। वहाँ अपना गाना चुनें और Play दबाएँ।');
    }
    final youtubeQuery = _extractSearchQuery(rawCommand, [
      RegExp(r'(?:youtube|यूट्यूब)\\s+(?:par\\s+)?(.+?)\\s+(?:search karo|search kar|dhundo|ढूंढो|खोजो)', caseSensitive: false),
      RegExp(r'(?:search|find)\\s+(?:on\\s+)?youtube\\s+(.+)', caseSensitive: false),
    ]);
    if (youtubeQuery != null) {
      return _open(
        Uri.https('www.youtube.com', '/results', {'search_query': youtubeQuery}),
        'YouTube par $youtubeQuery search kar raha hoon.',
      );
    }
    final googleQuery = _extractSearchQuery(rawCommand, [
      RegExp(r'(?:google|गूगल)\\s+(?:par\\s+)?(.+?)\\s+(?:search karo|search kar|dhundo|ढूंढो|खोजो)', caseSensitive: false),
      RegExp(r'(?:search|find)\\s+(?:on\\s+)?google\\s+(.+)', caseSensitive: false),
    ]);
    if (googleQuery != null) {
      return _open(
        Uri.https('www.google.com', '/search', {'q': googleQuery}),
        'Google par $googleQuery search kar raha hoon.',
      );
    }

    if (_hasAny(command, ['youtube kholo', 'open youtube', 'youtube open', 'यूट्यूब खोलो'])) {
      return _open(Uri(scheme: 'https', host: 'www.youtube.com'),
          'YouTube खोल रहा हूँ।');
    }
    if (_hasAny(command, ['whatsapp kholo', 'open whatsapp', 'whatsapp open', 'व्हाट्सऐप खोलो', 'व्हाट्सएप खोलो'])) {
      return _open(Uri.parse('https://wa.me/'), 'WhatsApp खोल रहा हूँ।');
    }
    if (_hasAny(command, ['facebook kholo', 'open facebook', 'facebook open', 'फेसबुक खोलो'])) {
      return _open(Uri.parse('https://www.facebook.com/'), 'Facebook खोल रहा हूँ।');
    }
    if (_hasAny(command, ['instagram kholo', 'open instagram', 'instagram open'])) {
      return _open(Uri.parse('https://www.instagram.com/'), 'Instagram खोल रहा हूँ।');
    }
    if (_hasAny(command, ['maps kholo', 'open maps', 'google maps kholo', 'मैप खोलो', 'नक्शा खोलो'])) {
      return _open(Uri.parse('https://www.google.com/maps'), 'Google Maps खोल रहा हूँ।');
    }
    if (_hasAny(command, ['dialer kholo', 'open dialer', 'phone kholo', 'फोन खोलो', 'कॉल स्क्रीन खोलो'])) {
      return _open(Uri(scheme: 'tel', path: ''), 'Phone dialer खोलने की कोशिश कर रहा हूँ।');
    }

    final targetedMessage = _extractTargetedWhatsApp(rawCommand);
    if (targetedMessage != null) {
      final uri = Uri.https('wa.me', '/${targetedMessage.number}',
          {'text': targetedMessage.message});
      return _open(uri,
          'WhatsApp में चुने हुए नंबर के लिए message तैयार है। नंबर और message जाँचकर Send दबाएँ।');
    }

    final whatsappText = _extractMessage(rawCommand);
    if (whatsappText != null) {
      final uri = Uri.https('wa.me', '/', {'text': whatsappText});
      return _open(uri, 'WhatsApp में आपका message तैयार है। भेजने से पहले contact और message जाँचकर Send दबाएँ।');
    }

    final number = _extractPhoneNumber(rawCommand);
    if (number != null && _hasAny(command, ['call ', 'phone ', 'dial ', 'कॉल ', 'फोन लगाओ'])) {
      return _open(Uri(scheme: 'tel', path: number),
          'Dialer खुल गया है। नंबर जाँचकर Call दबाएँ।');
    }
    return null;
  }

  static bool _hasAny(String value, List<String> phrases) =>
      phrases.any(value.contains);

  static String? _extractSearchQuery(String raw, List<RegExp> patterns) {
    for (final pattern in patterns) {
      final match = pattern.firstMatch(raw.trim());
      final query = match?.group(1)?.trim();
      if (query != null && query.isNotEmpty) return query;
    }
    return null;
  }

  // Supported examples:
  // "WhatsApp 919876543210 message Hello"
  // "WhatsApp par 919876543210 ko message bhejo Hello"
  static _WhatsAppMessage? _extractTargetedWhatsApp(String raw) {
    final patterns = [
      RegExp(r'whatsapp\s+(?:par\s+)?(\+?[0-9][0-9 ()-]{5,}[0-9])\s+(?:ko\s+)?(?:message|msg)\s+(?:bhejo\s+)?(.+)', caseSensitive: false),
      RegExp(r'whatsapp\s+(?:par\s+)?(\+?[0-9][0-9 ()-]{5,}[0-9])\s+ko\s+message\s+bhejo\s+(.+)', caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(raw.trim());
      if (match == null) continue;
      final number = match.group(1)!.replaceAll(RegExp(r'[^0-9]'), '');
      final message = match.group(2)!.trim();
      if (number.length >= 8 && message.isNotEmpty) {
        return _WhatsAppMessage(number, message);
      }
    }
    return null;
  }

  static String? _extractMessage(String raw) {
    final lower = raw.toLowerCase();
    final triggers = ['whatsapp message ', 'send whatsapp ', 'whatsapp par message bhejo ',
      'व्हाट्सएप पर मैसेज भेजो ', 'व्हाट्सऐप पर संदेश भेजो '];
    for (final trigger in triggers) {
      final index = lower.indexOf(trigger);
      if (index >= 0) {
        final text = raw.substring(index + trigger.length).trim();
        if (text.isNotEmpty) return text;
      }
    }
    return null;
  }

  static String? _extractPhoneNumber(String raw) {
    final match = RegExp(r'\+?[0-9][0-9 ()-]{5,}[0-9]').firstMatch(raw);
    return match?.group(0)?.replaceAll(RegExp(r'[^0-9+]'), '');
  }

  static Future<String> _open(Uri uri, String success) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      return opened ? success : 'यह action इस फोन पर उपलब्ध नहीं है।';
    } catch (_) {
      return 'App नहीं खुल पाया। संबंधित app install है और Android link खोलने की अनुमति है, यह जाँचें।';
    }
  }
}

class _WhatsAppMessage {
  const _WhatsAppMessage(this.number, this.message);
  final String number;
  final String message;
}
