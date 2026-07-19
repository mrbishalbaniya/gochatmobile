import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../../providers/auth_provider.dart';
import '../../../../theme/pulse_theme.dart';
import '../../../../widgets/common.dart';
import '../../data/settings_repository.dart';
import '../widgets/settings_tiles.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _avatarUrl;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().user!;
    _name = TextEditingController(text: user.displayName);
    _bio = TextEditingController(text: user.bio ?? '');
    _avatarUrl = TextEditingController(text: user.avatarUrl ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _avatarUrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1024);
    if (file == null) return;
    // Until dedicated upload-avatar API exists, allow pasting a hosted URL.
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Paste an image URL below, or keep your current photo')),
    );
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final auth = context.read<AuthProvider>();
      final updated = await context.read<SettingsRepository>().updateProfile(
            displayName: _name.text.trim(),
            bio: _bio.text.trim(),
            avatarUrl: _avatarUrl.text.trim().isEmpty ? null : _avatarUrl.text.trim(),
          );
      await auth.applyUser(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          TextButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Save')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Stack(
              children: [
                PulseAvatar(
                  name: _name.text.isEmpty ? user.displayName : _name.text,
                  url: _avatarUrl.text.isEmpty ? user.avatarUrl : _avatarUrl.text,
                  size: 96,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Material(
                    color: Theme.of(context).colorScheme.primary,
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 18),
                      onPressed: _pickAvatar,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SettingsGroupCard(
            children: [
              ListTile(
                title: const Text('Username'),
                subtitle: Text('@${user.username}'),
                trailing: const Text('Locked', style: TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant)),
              ),
              ListTile(
                title: const Text('Email'),
                subtitle: Text(user.email),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Display name'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _bio,
            maxLines: 3,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Bio / about', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _avatarUrl,
            decoration: const InputDecoration(
              labelText: 'Avatar URL',
              hintText: 'https://…',
            ),
            onChanged: (_) => setState(() {}),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: PulseColors.error)),
          ],
          const SizedBox(height: 16),
          const Text(
            'Phone, birthday, and pronouns will appear here when the account API exposes them.',
            style: TextStyle(fontSize: 12, color: PulseColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
