// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../auth/profile.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Own profile editing (Round 3: lives inside Settings — the
/// settings profile header opens this). Edit name, phone and social
/// contacts; initials avatar (no image upload).
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.profile, required this.onSave});

  final UserProfile profile;
  final Future<void> Function(UserProfile) onSave;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _whatsapp = TextEditingController(text: widget.profile.whatsapp);
  late final _messenger = TextEditingController(text: widget.profile.messenger);
  late final _telegram = TextEditingController(text: widget.profile.telegram);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _whatsapp.dispose();
    _messenger.dispose();
    _telegram.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = t('Enter your name', 'আপনার নাম লিখুন'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(
        widget.profile.copyWith(
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          whatsapp: _whatsapp.text.trim(),
          messenger: _messenger.text.trim(),
          telegram: _telegram.text.trim(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('Profile saved', 'প্রোফাইল সংরক্ষিত হয়েছে'))),
      );
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = t(
            'Could not save — please try again',
            'সংরক্ষণ করা যায়নি — আবার চেষ্টা করুন',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: Text(
                widget.profile.initial,
                style: TextStyle(
                  fontFamily: QardFonts.serif,
                  fontWeight: FontWeight.w700,
                  fontSize: 30,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: QardSpacing.item),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.profile.name.isEmpty
                        ? t('My profile', 'আমার প্রোফাইল')
                        : widget.profile.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  Text(
                    widget.profile.email,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: scheme.onSurface.withAlpha(153)),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        QardSectionHeader(t('Edit profile', 'প্রোফাইল সম্পাদনা')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  decoration: InputDecoration(
                    labelText: t('Name', 'নাম'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: t('Mobile number', 'মোবাইল নম্বর'),
                    prefixIcon: const Icon(Icons.call_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _whatsapp,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: t('WhatsApp number', 'WhatsApp নম্বর'),
                    prefixIcon: const Icon(Icons.chat_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _messenger,
                  decoration: InputDecoration(
                    labelText: t(
                      'Messenger (username or link)',
                      'Messenger (ইউজারনেম বা লিংক)',
                    ),
                    prefixIcon: const Icon(Icons.messenger_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _telegram,
                  decoration: InputDecoration(
                    labelText: t(
                      'Telegram (username or link)',
                      'Telegram (ইউজারনেম বা লিংক)',
                    ),
                    prefixIcon: const Icon(Icons.telegram),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: TextStyle(color: scheme.error)),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(t('Save', 'সংরক্ষণ করুন')),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
