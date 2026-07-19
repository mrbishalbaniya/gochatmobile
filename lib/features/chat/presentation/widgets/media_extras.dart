import 'dart:convert';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:geolocator/geolocator.dart';

/// Premium emoji tray for the composer.
Future<void> showEmojiPickerSheet(
  BuildContext context, {
  required TextEditingController controller,
  required VoidCallback onChanged,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) {
      return SizedBox(
        height: 320,
        child: EmojiPicker(
          textEditingController: controller,
          onEmojiSelected: (_, _) => onChanged(),
          config: Config(
            height: 320,
            checkPlatformCompatibility: true,
            emojiViewConfig: EmojiViewConfig(
              backgroundColor: Theme.of(ctx).colorScheme.surface,
              columns: 8,
            ),
            categoryViewConfig: CategoryViewConfig(
              backgroundColor: Theme.of(ctx).colorScheme.surface,
              indicatorColor: Theme.of(ctx).colorScheme.primary,
              iconColorSelected: Theme.of(ctx).colorScheme.primary,
            ),
            bottomActionBarConfig: const BottomActionBarConfig(enabled: false),
            searchViewConfig: SearchViewConfig(
              backgroundColor: Theme.of(ctx).colorScheme.surface,
            ),
          ),
        ),
      );
    },
  );
}

Future<Map<String, dynamic>?> pickAndBuildLocation(BuildContext context, {bool live = false}) async {
  final permitted = await Geolocator.checkPermission();
  var status = permitted;
  if (status == LocationPermission.denied) {
    status = await Geolocator.requestPermission();
  }
  if (status == LocationPermission.denied || status == LocationPermission.deniedForever) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Location permission denied')));
    }
    return null;
  }
  final pos = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
  return {
    'lat': pos.latitude,
    'lng': pos.longitude,
    'live': live,
    'label': live ? 'Live location' : 'Current location',
  };
}

Future<Map<String, dynamic>?> pickContactPayload(BuildContext context) async {
  final ok = await FlutterContacts.requestPermission(readonly: true);
  if (!ok) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contacts permission denied')));
    }
    return null;
  }
  final contact = await FlutterContacts.openExternalPick();
  if (contact == null) return null;
  final full = await FlutterContacts.getContact(contact.id);
  final phone = full?.phones.isNotEmpty == true ? full!.phones.first.number : null;
  return {
    'name': full?.displayName ?? contact.displayName,
    'phone': phone,
  };
}

Future<Map<String, dynamic>?> showCreatePollDialog(BuildContext context) async {
  final question = TextEditingController();
  final o1 = TextEditingController();
  final o2 = TextEditingController();
  final o3 = TextEditingController();
  var multi = false;

  final result = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: const Text('Create poll'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: question, decoration: const InputDecoration(labelText: 'Question')),
                  TextField(controller: o1, decoration: const InputDecoration(labelText: 'Option 1')),
                  TextField(controller: o2, decoration: const InputDecoration(labelText: 'Option 2')),
                  TextField(controller: o3, decoration: const InputDecoration(labelText: 'Option 3 (optional)')),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Allow multiple answers'),
                    value: multi,
                    onChanged: (v) => setState(() => multi = v),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () {
                  final q = question.text.trim();
                  final options = [o1.text, o2.text, o3.text].map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                  if (q.isEmpty || options.length < 2) return;
                  Navigator.pop(ctx, {
                    'question': q,
                    'options': options,
                    'multiple': multi,
                  });
                },
                child: const Text('Send'),
              ),
            ],
          );
        },
      );
    },
  );
  question.dispose();
  o1.dispose();
  o2.dispose();
  o3.dispose();
  return result;
}

Future<String?> showQrPayloadDialog(BuildContext context) async {
  final c = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Share QR content'),
      content: TextField(
        controller: c,
        decoration: const InputDecoration(
          hintText: 'Paste scanned QR text or URL',
          labelText: 'QR payload',
        ),
        maxLines: 3,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Send')),
      ],
    ),
  );
  c.dispose();
  if (result == null || result.isEmpty) return null;
  return result;
}

String encodeStructured(Map<String, dynamic> payload) => jsonEncode(payload);

Map<String, dynamic>? tryDecodeStructured(String body) {
  final t = body.trim();
  if (!t.startsWith('{')) return null;
  try {
    final decoded = jsonDecode(t);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  } catch (_) {}
  return null;
}
