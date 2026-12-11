import 'dart:ui';
import 'package:flutter/material.dart';
import '../services/notification_access_service.dart';
import '../services/user_memory_store.dart';
import '../services/wake_word_access_service.dart';

const _cyan = Color(0xFF55D9F5);
const _blue = Color(0xFF548CFF);
const _purple = Color(0xFF9A78FF);
const _panel = Color(0xCC18233A);

class SecurityCenterScreen extends StatefulWidget {
  const SecurityCenterScreen({super.key});
  @override
  State<SecurityCenterScreen> createState() => _SecurityCenterScreenState();
}

class _SecurityCenterScreenState extends State<SecurityCenterScreen> {
  bool _loading = true;
  bool? _notificationAccess;
  bool? _wakeRunning;
  int _memoryCount = 0;

  @override
  void initState() { super.initState(); _refresh(); }

  Future<void> _refresh() async {
    if (mounted) setState(() => _loading = true);
    bool? notifications;
    bool? wake;
    int count = 0;
    try { notifications = await NotificationAccessService.hasAccess(); } catch (_) {}
    try { wake = await WakeWordAccessService.isRunning(); } catch (_) {}
    try { count = await UserMemoryStore.savedNoteCount(); } catch (_) {}
    if (mounted) setState(() {
      _notificationAccess = notifications;
      _wakeRunning = wake;
      _memoryCount = count;
      _loading = false;
    });
  }

  Future<void> _openNotificationSettings() async {
    try {
      await NotificationAccessService.openAccessSettings();
    } catch (_) {
      _message('Notification settings is not available on this device.');
    }
    await _refresh();
  }

  Future<void> _stopWakeListener() async {
    try {
      await WakeWordAccessService.stop();
      _message('Wake listener stopped.');
    } catch (_) {
      _message('Could not stop wake listener. Check device support.');
    }
    await _refresh();
  }

  Future<void> _clearMemory() async {
    final yes = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Clear saved AI memory?'),
      content: const Text('This permanently clears Avantika’s local saved notes on this phone. Chat history and reminders are not deleted.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Clear memory')),
      ],
    ));
    if (yes != true) return;
    await UserMemoryStore.clearSavedNotes();
    await _refresh();
    _message('Saved AI memory cleared from this phone.');
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _card({required Widget child}) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(.12)),
        ),
        child: child,
      ),
    ),
  );

  Widget _statusIcon(bool? value) => Icon(
    value == null ? Icons.help_outline_rounded : value ? Icons.check_circle_rounded : Icons.info_outline_rounded,
    color: value == null ? Colors.white54 : value ? const Color(0xFF52E6A5) : Colors.amber,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF091222),
    appBar: AppBar(
      title: const Row(children: [Icon(Icons.shield_rounded, color: _cyan), SizedBox(width: 10), Text('Security Center')]),
      backgroundColor: Colors.transparent,
      actions: [IconButton(onPressed: _loading ? null : _refresh, tooltip: 'Refresh status', icon: const Icon(Icons.refresh_rounded))],
    ),
    body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
      _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your privacy, your control', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        const Text('Check important Avantika access, review permissions in Android Settings and clear local AI memory when you want.', style: TextStyle(color: Colors.white60, height: 1.45)),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.privacy_tip_outlined, color: _cyan, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(_loading ? 'Checking device access…' : 'Status checked on this phone', style: const TextStyle(color: Colors.white70, fontSize: 12))),
          if (_loading) const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _cyan)),
        ]),
      ])),
      const SizedBox(height: 14),
      _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('App access', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 10),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: _statusIcon(_notificationAccess),
          title: const Text('Notification access'),
          subtitle: Text(_notificationAccess == null ? 'Status unavailable on this device' : _notificationAccess! ? 'Enabled — Avantika can read selected notification previews' : 'Off — notification previews and reply drafts may not work'),
          trailing: TextButton(onPressed: _openNotificationSettings, child: const Text('Review')),
        ),
        const Divider(color: Colors.white12),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: _statusIcon(_wakeRunning),
          title: const Text('Wake listener'),
          subtitle: Text(_wakeRunning == null ? 'Status unavailable' : _wakeRunning! ? 'Running with a persistent notification' : 'Not running'),
          trailing: _wakeRunning == true ? TextButton(onPressed: _stopWakeListener, child: const Text('Stop')) : IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
        ),
      ])),
      const SizedBox(height: 14),
      _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Permission review', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 6),
        const Text('Android controls these permissions. Avantika does not guess their status here; review them directly on your phone.', style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.4)),
        const SizedBox(height: 12),
        _permission('Microphone', 'Needed for voice input and wake-listener features.', Icons.mic_none_rounded),
        _permission('Camera and photos', 'Needed only when you choose to use Vision AI.', Icons.photo_camera_outlined),
        _permission('Notifications', 'Needed for reminders and visible wake-listener status.', Icons.notifications_none_rounded),
        _permission('Alarms and reminders', 'Exact alarm access may depend on Android version and device settings.', Icons.alarm_rounded),
        const SizedBox(height: 8),
        const Text('To review: Android Settings → Apps → Avantika AI → Permissions. Turn off anything you do not want to use.', style: TextStyle(color: _cyan, fontSize: 12, height: 1.5)),
      ])),
      const SizedBox(height: 14),
      _card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('On-device AI memory', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 7),
        Text('Saved notes on this phone: $_memoryCount', style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 6),
        const Text('These notes are stored locally. Clearing them does not delete chat history, reminders or files.', style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.4)),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: OutlinedButton.icon(
          onPressed: _memoryCount == 0 ? null : _clearMemory,
          icon: const Icon(Icons.delete_outline_rounded),
          label: const Text('Clear saved AI memory'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.orangeAccent),
        )),
      ])),
      const SizedBox(height: 14),
      _card(child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [Icon(Icons.lock_outline_rounded, color: _cyan), SizedBox(width: 9), Text('Security tips', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))]),
        SizedBox(height: 10),
        Text('• Never share passwords, API keys or access tokens in chat.\n• Review notification access before enabling it.\n• Use HTTPS for Home Assistant outside a trusted local network.\n• Check AI-generated answers and code before acting on them.\n• Calls, messages and smart-home changes should remain under your confirmation.', style: TextStyle(color: Colors.white60, height: 1.55, fontSize: 12)),
      ])),
    ]),
  );

  Widget _permission(String title, String detail, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: _cyan, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(detail, style: const TextStyle(color: Colors.white54, fontSize: 11, height: 1.35)),
      ])),
    ]),
  );
}
