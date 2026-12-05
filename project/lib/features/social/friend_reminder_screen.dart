// Copyright (C) 2026 Mahmoued mohamed Ibrahim hamada. GPL-3.0-or-later, see LICENSE
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/app_strings.dart';

const _friendsKey = 'friend_names_v1';

/// Sends a reminder to a friend through the phone's own share sheet. The app
/// never contacts anyone itself, never sends in the background and writes no
/// text for you: the message is exactly what you type. Names stay on this device.
class FriendReminderScreen extends StatefulWidget {
  const FriendReminderScreen({super.key});
  @override
  State<FriendReminderScreen> createState() => _FriendReminderScreenState();
}

class _FriendReminderScreenState extends State<FriendReminderScreen> {
  final _message = TextEditingController();
  final _name = TextEditingController();
  final List<String> _friends = [];
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_friendsKey) ?? const <String>[];
      if (mounted) setState(() => _friends.addAll(list));
    } catch (_) {}
  }

  Future<void> _saveFriends() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_friendsKey, _friends);
    } catch (_) {}
  }

  Future<void> _addFriend() async {
    final value = _name.text.trim();
    if (value.isEmpty || _friends.contains(value) || _friends.length >= 40) return;
    setState(() {
      _friends.add(value);
      _selected = value;
      _name.clear();
    });
    await _saveFriends();
  }

  Future<void> _removeFriend(String value) async {
    setState(() {
      _friends.remove(value);
      if (_selected == value) _selected = null;
    });
    await _saveFriends();
  }

  Future<void> _share() async {
    final body = _message.text.trim();
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(appText(context, 'اكتب رسالتك أولًا.', 'Write your message first.'))),
      );
      return;
    }
    final text = _selected == null ? body : '$_selected\n$body';
    await Share.share(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(appText(context, 'تذكير صديق', 'Remind a friend'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            appText(
              context,
              'اكتب رسالتك بنفسك ثم اختر التطبيق الذي تريد الإرسال منه. التطبيق لا يرسل شيئًا من تلقاء نفسه ولا يتصل بأحد.',
              'Write your own message, then pick the app to send it from. Thakkirni never sends anything by itself and contacts no one.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          if (_friends.isNotEmpty)
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final f in _friends)
                InputChip(
                  label: Text(f),
                  selected: _selected == f,
                  onSelected: (v) => setState(() => _selected = v ? f : null),
                  onDeleted: () => _removeFriend(f),
                ),
            ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: appText(context, 'اسم صديق (اختياري)', 'Friend name (optional)'),
                  border: const OutlineInputBorder(),
                ),
                onSubmitted: (_) => _addFriend(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(onPressed: _addFriend, icon: const Icon(Icons.person_add_alt_1_rounded)),
          ]),
          const SizedBox(height: 14),
          TextField(
            controller: _message,
            minLines: 4,
            maxLines: 8,
            decoration: InputDecoration(
              labelText: appText(context, 'رسالتك', 'Your message'),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _share,
            icon: const Icon(Icons.share_rounded),
            label: Text(appText(context, 'مشاركة', 'Share')),
          ),
        ],
      ),
    );
  }
}
