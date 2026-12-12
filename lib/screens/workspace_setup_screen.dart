// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import '../widgets/qard_components.dart';

/// First-run workspace choice (2026-12-12 auth round): use the app
/// alone (personal space), start a group (creator = admin, gets an
/// invite key), or join a group with its key. Every space starts
/// empty — sample/existing data arrives only through the optional
/// backup import below, or the pre-auth on-device data offer.
class WorkspaceSetupScreen extends StatefulWidget {
  const WorkspaceSetupScreen({
    super.key,
    required this.memberName,
    required this.legacyAvailable,
    required this.onCreatePersonal,
    required this.onCreateGroup,
    required this.onJoin,
    required this.onSignOut,
  });

  final String memberName;
  final bool legacyAvailable;
  final Future<void> Function(String? importJson, bool importLegacy)
  onCreatePersonal;
  final Future<String?> Function(
    String groupName,
    String? importJson,
    bool importLegacy,
  )
  onCreateGroup;
  final Future<bool> Function(String inviteKey) onJoin;
  final VoidCallback onSignOut;

  @override
  State<WorkspaceSetupScreen> createState() => _WorkspaceSetupScreenState();
}

class _WorkspaceSetupScreenState extends State<WorkspaceSetupScreen> {
  final _groupName = TextEditingController();
  final _joinKey = TextEditingController();
  final _importJson = TextEditingController();
  bool _showImport = false;
  bool _importLegacy = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _groupName.dispose();
    _joinKey.dispose();
    _importJson.dispose();
    super.dispose();
  }

  String? get _json => _showImport && _importJson.text.trim().isNotEmpty
      ? _importJson.text.trim()
      : null;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'কাজটি করা যায়নি — ইন্টারনেট দেখে আবার চেষ্টা করুন',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const QardLogo(size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'স্বাগতম, ${widget.memberName}',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              'কীভাবে শুরু করতে চান?',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: scheme.onSurface.withAlpha(153),
                                  ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout_outlined),
                        tooltip: 'সাইন আউট',
                        onPressed: _busy ? null : widget.onSignOut,
                      ),
                    ],
                  ),
                  const SizedBox(height: QardSpacing.section),
                  _choiceCard(
                    context,
                    icon: Icons.person_outline,
                    title: 'নিজের জন্য ব্যবহার করুন',
                    subtitle: 'শুধু আপনার নিজের কর্যের হিসাব — অন্য কেউ দেখতে পাবে না',
                    buttonLabel: 'আমার হিসাব শুরু করুন',
                    onPressed: () => _run(
                      () => widget.onCreatePersonal(_json, _importLegacy),
                    ),
                  ),
                  const SizedBox(height: QardSpacing.item),
                  _choiceCard(
                    context,
                    icon: Icons.group_add_outlined,
                    title: 'দল তৈরি করুন',
                    subtitle:
                        'আপনি অ্যাডমিন হবেন; সদস্যরা চাবি দিয়ে যোগ দেবে। '
                        'ঋণগ্রহীতার ব্যক্তিগত তথ্য শুধু আপনি দেখতে পাবেন',
                    extra: TextField(
                      controller: _groupName,
                      decoration: const InputDecoration(
                        labelText: 'দলের নাম (যেমন: আমাদের কর্যে হাসানা)',
                      ),
                    ),
                    buttonLabel: 'দল তৈরি করুন',
                    onPressed: () => _run(() async {
                      final key = await widget.onCreateGroup(
                        _groupName.text,
                        _json,
                        _importLegacy,
                      );
                      if (key != null && mounted) {
                        await _showInviteKey(key);
                      }
                    }),
                  ),
                  const SizedBox(height: QardSpacing.item),
                  _choiceCard(
                    context,
                    icon: Icons.key_outlined,
                    title: 'দলে যোগ দিন',
                    subtitle: 'অ্যাডমিনের দেওয়া ৬ অক্ষরের চাবি লিখুন',
                    extra: TextField(
                      controller: _joinKey,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'চাবি',
                        hintText: 'যেমন: K7M2QX',
                      ),
                    ),
                    buttonLabel: 'যোগ দিন',
                    onPressed: () => _run(() async {
                      final ok = await widget.onJoin(_joinKey.text);
                      if (!ok && mounted) {
                        setState(
                          () =>
                              _error = 'এই চাবিটি দিয়ে কোনো দল পাওয়া যায়নি',
                        );
                      }
                    }),
                  ),
                  if (widget.legacyAvailable) ...[
                    const SizedBox(height: QardSpacing.item),
                    Card(
                      child: CheckboxListTile(
                        value: _importLegacy,
                        onChanged: _busy
                            ? null
                            : (v) => setState(() => _importLegacy = v ?? false),
                        title: const Text(
                          'এই ডিভাইসের আগের তথ্য নতুন হিসাবে আমদানি করুন',
                        ),
                        subtitle: const Text(
                          'আগের সংস্করণের ঋণগ্রহীতা ও ঋণগুলো নিয়ে আসা হবে',
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: QardSpacing.item),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'ব্যাকআপ থেকে শুরু করুন (ঐচ্ছিক)',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Switch(
                                value: _showImport,
                                onChanged: _busy
                                    ? null
                                    : (v) => setState(() => _showImport = v),
                              ),
                            ],
                          ),
                          if (_showImport)
                            TextField(
                              controller: _importJson,
                              maxLines: 6,
                              decoration: const InputDecoration(
                                hintText: 'ব্যাকআপ JSON এখানে বসান',
                                border: OutlineInputBorder(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: QardSpacing.item),
                    Text(_error!, style: TextStyle(color: scheme.error)),
                  ],
                  if (_busy) ...[
                    const SizedBox(height: QardSpacing.item),
                    const Center(child: CircularProgressIndicator()),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _choiceCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required VoidCallback onPressed,
    Widget? extra,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TintedIconSquare(icon: icon, size: 44),
                const SizedBox(width: QardSpacing.item),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurface.withAlpha(153)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (extra != null) ...[const SizedBox(height: 12), extra],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : onPressed,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showInviteKey(String key) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('দল তৈরি হয়েছে'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('সদস্যদের এই চাবিটি দিন — এটি দিয়ে তারা যোগ দেবে:'),
            const SizedBox(height: 12),
            Center(
              child: SelectableText(
                key,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: key));
              Navigator.pop(dialogContext);
            },
            child: const Text('চাবি কপি করুন'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    );
  }
}
