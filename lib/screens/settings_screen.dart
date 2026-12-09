// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../store.dart';
import '../theme.dart';

/// Settings: theme picker (Light / Dark / System, persisted under
/// `qard-hasanah-theme`), JSON backup (export / import), about.
/// No account settings in Phase 1.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onThemeChanged,
    required this.store,
    required this.themeMode,
    this.onOpenPrinciples,
  });

  final void Function(ThemeMode) onThemeChanged;
  final QardStore store;
  final ThemeMode themeMode;
  final VoidCallback? onOpenPrinciples;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'সেটিংস',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('থিম'),
        RadioGroup<ThemeMode>(
          groupValue: themeMode,
          onChanged: (v) {
            if (v != null) onThemeChanged(v);
          },
          child: Column(
            children: const [
              RadioListTile<ThemeMode>(
                title: Text('Light'),
                value: ThemeMode.light,
              ),
              RadioListTile<ThemeMode>(
                title: Text('Dark'),
                value: ThemeMode.dark,
              ),
              RadioListTile<ThemeMode>(
                title: Text('System'),
                value: ThemeMode.system,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'ব্যাকআপ',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        ListTile(
          title: const Text('ব্যাকআপ রপ্তানি (JSON)'),
          trailing: const Icon(Icons.upload),
          onTap: () => _showExportDialog(context),
        ),
        ListTile(
          title: const Text('ব্যাকআপ আমদানি (JSON)'),
          trailing: const Icon(Icons.download),
          onTap: () => _showImportDialog(context),
        ),
        if (onOpenPrinciples != null)
          ListTile(
            title: const Text('আমাদের মূলনীতি'),
            trailing: const Icon(Icons.chevron_right),
            onTap: onOpenPrinciples,
          ),
        const SizedBox(height: 16),
        const Card(
          color: QardColors.mint,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'কর্যে হাসানা একটি সুদমুক্ত ঋণ ব্যবস্থা। '
              'ঋণগ্রহীতাকে শুধু ঋণকৃত অংশই পরিশোধ করতে হয়। '
              'আপনার তথ্য এই ডিভাইসেই থাকে (Phase 1)।',
            ),
          ),
        ),
      ],
    );
  }

  void _showExportDialog(BuildContext context) {
    final json = store.exportJson();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ব্যাকআপ রপ্তানি'),
        content: SingleChildScrollView(
          child: SelectableText(json),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বন্ধ করুন'),
          ),
          ElevatedButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: json));
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('ব্যাকআপ কপি করা হয়েছে')),
              );
            },
            child: const Text('কপি করুন'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ব্যাকআপ আমদানি'),
        content: TextField(
          controller: controller,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'ব্যাকআপ JSON এখানে বসান',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () async {
              final ok = store.importJson(controller.text);
              Navigator.pop(dialogContext);
              if (ok) await store.save();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(ok
                      ? 'ব্যাকআপ ফিরিয়ে আনা হয়েছে'
                      : 'অবৈধ ব্যাকআপ — কিছুই বদলায়নি'),
                ),
              );
            },
            child: const Text('ফিরিয়ে আনুন'),
          ),
        ],
      ),
    );
  }
}
