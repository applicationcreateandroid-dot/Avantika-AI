import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../services/firebase_bootstrap.dart';
import '../services/gemini_chat_service.dart';

const _visionCyan = Color(0xFF55D9F5);
const _visionPanel = Color(0xCC18233A);

class VisionScreen extends StatefulWidget {
  const VisionScreen({super.key});

  @override
  State<VisionScreen> createState() => _VisionScreenState();
}

class _VisionScreenState extends State<VisionScreen> {
  final _picker = ImagePicker();
  final _question = TextEditingController(text: 'What is in this picture?');
  XFile? _image;
  String _answer = '';
  bool _analyzing = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      setState(() {
        _image = file;
        _answer = '';
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the image. Check app permissions.')),
        );
      }
    }
  }

  Future<void> _chooseImage() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF17243B),
      builder: (sheetContext) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.camera_alt_rounded, color: _visionCyan),
            title: const Text('Take a photo'),
            onTap: () {
              Navigator.pop(sheetContext);
              _pick(ImageSource.camera);
            },
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: _visionCyan),
            title: const Text('Choose from gallery'),
            onTap: () {
              Navigator.pop(sheetContext);
              _pick(ImageSource.gallery);
            },
          ),
        ]),
      ),
    );
  }

  Future<void> _analyze() async {
    final image = _image;
    if (image == null || _analyzing) return;
    if (!FirebaseBootstrap.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Firebase setup is required for Vision AI.')),
      );
      return;
    }
    setState(() {
      _analyzing = true;
      _answer = '';
    });
    try {
      final bytes = await image.readAsBytes();
      if (bytes.length > 15 * 1024 * 1024) {
        throw StateError('Image is too large. Choose a smaller image under 15 MB.');
      }
      final extension = image.name.toLowerCase().split('.').last;
      final mimeType = extension == 'png'
          ? 'image/png'
          : extension == 'webp'
              ? 'image/webp'
              : 'image/jpeg';
      final result = await GeminiChatService().analyzeImage(
        imageBytes: bytes,
        mimeType: mimeType,
        question: _question.text.trim().isEmpty
            ? 'Describe this image.'
            : _question.text.trim(),
      );
      if (mounted) setState(() => _answer = result);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vision AI could not analyze this image: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080D1B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF080D1B),
        title: const Row(children: [
          Icon(Icons.visibility_rounded, color: _visionCyan),
          SizedBox(width: 10),
          Text('Vision AI', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _visionPanel,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Let Avantika see and understand',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                SizedBox(height: 7),
                Text(
                  'Choose a photo, ask a question, and get an AI explanation. '
                  'Your photo is sent to Gemini only after you tap Analyze.',
                  style: TextStyle(color: Colors.white60, height: 1.45, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _analyzing ? null : _chooseImage,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              height: 230,
              decoration: BoxDecoration(
                color: _visionPanel,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _visionCyan.withOpacity(.35)),
              ),
              clipBehavior: Clip.antiAlias,
              child: _image == null
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_a_photo_rounded, color: _visionCyan, size: 42),
                          SizedBox(height: 12),
                          Text('Tap to add a photo', style: TextStyle(fontWeight: FontWeight.w700)),
                          SizedBox(height: 5),
                          Text('Camera or gallery', style: TextStyle(color: Colors.white54, fontSize: 12)),
                        ],
                      ),
                    )
                  : Image.file(File(_image!.path), fit: BoxFit.contain),
            ),
          ),
          if (_image != null) Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _analyzing ? null : _chooseImage,
              icon: const Icon(Icons.change_circle_outlined),
              label: const Text('Change photo'),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _question,
            minLines: 1,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: 'Ask Avantika',
              hintText: 'Explain this, read visible text, identify objects…',
              filled: true,
              fillColor: _visionPanel,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _image == null || _analyzing ? null : _analyze,
            icon: _analyzing
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.auto_awesome_rounded),
            label: Text(_analyzing ? 'Analyzing photo…' : 'Analyze with Avantika'),
            style: FilledButton.styleFrom(
              backgroundColor: _visionCyan,
              foregroundColor: const Color(0xFF07101F),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
          if (_answer.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _visionPanel,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.auto_awesome_rounded, color: _visionCyan, size: 18),
                    SizedBox(width: 8),
                    Text('Avantika understood', style: TextStyle(fontWeight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 12),
                  SelectableText(_answer, style: const TextStyle(height: 1.5)),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: _answer));
                        if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Answer copied.')),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'AI can make mistakes. Do not rely on image analysis for medical, safety, identity, or other high-stakes decisions.',
            style: TextStyle(color: Colors.white38, fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }
}
