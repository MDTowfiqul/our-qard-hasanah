// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../store.dart';
import '../sync/sync_service.dart';
import '../sync/workspace.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Settings: theme picker (Light / Dark / System, persisted under
/// `qard-hasanah-theme`), JSON backup (export / import), about.
/// No account settings — the only sign-in is the workspace access key.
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
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Brand header: logo + name + tagline (HisabBoi "More" style).
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const QardLogo(size: 52),
                const SizedBox(width: QardSpacing.item),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'কর্যে হাসানা',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'সুদমুক্ত ঋণের হিসাব',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurface.withAlpha(153),
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: QardSpacing.section),
        const QardSectionHeader('থিম'),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.light,
              icon: Icon(Icons.light_mode_outlined),
              label: Text('Light'),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: Icon(Icons.dark_mode_outlined),
              label: Text('Dark'),
            ),
            ButtonSegment(
              value: ThemeMode.system,
              icon: Icon(Icons.settings_outlined),
              label: Text('System'),
            ),
          ],
          selected: {themeMode},
          onSelectionChanged: (selected) {
            if (selected.isNotEmpty) onThemeChanged(selected.first);
          },
        ),
        const SizedBox(height: QardSpacing.section),
        const QardSectionHeader('ব্যাকআপ'),
        QardLedger(
          children: [
            ListTile(
              leading: const Icon(Icons.upload_outlined),
              title: const Text('ব্যাকআপ রপ্তানি (JSON)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showExportDialog(context),
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: const Text('ব্যাকআপ আমদানি (JSON)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showImportDialog(context),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        const QardSectionHeader('ওয়ার্কস্পেস'),
        _WorkspaceSection(store: store),
        if (onOpenPrinciples != null) ...[
          const SizedBox(height: QardSpacing.section),
          QardLedger(
            children: [
              ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('আমাদের মূলনীতি'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenPrinciples,
              ),
            ],
          ),
        ],
        const SizedBox(height: QardSpacing.section),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withAlpha(102),
            borderRadius: BorderRadius.circular(QardRadii.card),
            border: Border.all(color: scheme.primary.withAlpha(77)),
          ),
          child: Text(
            'কর্যে হাসানা একটি সুদমুক্ত ঋণ ব্যবস্থা। '
            'ঋণগ্রহীতাকে শুধু ঋণকৃত অংশই পরিশোধ করতে হয়। '
            'ওয়ার্কস্পেসে যোগ দিলে তথ্য পরিচালনা সদস্যদের ডিভাইসে '
            'লাইভ সিঙ্ক হয়; যোগ না দিলে তথ্য শুধু এই ডিভাইসেই থাকে।',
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
          FilledButton(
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
          FilledButton(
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

/// Workspace join / create (Task 18, wired to Firestore in Task 19).
/// A created workspace is saved on this device and written to
/// Firestore when sync is available, so other members can join with
/// the key. Joining looks the key up in Firestore; while offline it
/// reports that no workspace was found.
class _WorkspaceSection extends StatefulWidget {
  const _WorkspaceSection({required this.store});

  /// The local store, for the initial upload when a workspace is
  /// created (Task 23/24 migration).
  final QardStore store;

  @override
  State<_WorkspaceSection> createState() => _WorkspaceSectionState();
}

class _WorkspaceSectionState extends State<_WorkspaceSection> {
  static const _prefsKey = 'qard-hasanah-workspace';

  Workspace? _workspace;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || !mounted) return;
    try {
      setState(
          () => _workspace = Workspace.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    } catch (_) {
      // Corrupt saved workspace: treat as no workspace.
    }
  }

  Future<void> _save(Workspace ws) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(ws.toJson()));
    SyncService.setWorkspace(ws.id);
    // Register this device for push under the creator's name. Other
    // members joining on their own phones register under the same
    // first-member name until a member-name picker lands (follow-up).
    await SyncService.registerForPush(
        ws.id, ws.memberNames.isNotEmpty ? ws.memberNames.first : 'Towfiqul');
    if (mounted) setState(() => _workspace = ws);
  }

  Future<void> _leave() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
    SyncService.setWorkspace(null);
    if (mounted) setState(() => _workspace = null);
  }

  Future<void> _join() async {
    final controller = TextEditingController();
    final key = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ওয়ার্কস্পেসে যোগ দিন'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            hintText: '৬ অক্ষরের চাবি',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
                dialogContext, controller.text.trim().toUpperCase()),
            child: const Text('যোগ দিন'),
          ),
        ],
      ),
    );
    if (key == null || key.isEmpty) return;
    final found = await joinWorkspace(key);
    if (!mounted) return;
    if (found != null) {
      await _save(found);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ওয়ার্কস্পেসে যোগ দেওয়া হয়েছে')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('এই চাবিটি দিয়ে কোনো ওয়ার্কস্পেস পাওয়া যায়নি'),
        ),
      );
    }
  }

  Future<void> _create() async {
    final key = generateAccessKey();
    final ws = Workspace(
      id: 'w-$key',
      name: 'কর্যে হাসানা',
      accessKey: key,
      memberNames: const ['Towfiqul'],
    );
    await _save(ws);
    // Write the workspace document to Firestore so other members can
    // join with this key. No-op while Firebase is unavailable.
    await SyncService.createWorkspace(ws);
    // Initial upload: the creator's local data becomes the workspace
    // data (Task 23/24 migration). Writes by document ID, so this
    // never duplicates. Joining members do NOT push — they pull.
    await SyncService.pushAll(ws.id, widget.store);
    if (!mounted) return;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ওয়ার্কস্পেস তৈরি হয়েছে'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('অন্য পরিচালনা সদস্যদের এই চাবিটি দিন:'),
            const SizedBox(height: 8),
            SelectableText(
              key,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(SyncService.available
                ? 'সিঙ্ক চালু আছে — এই ওয়ার্কস্পেসের তথ্য সব ডিভাইসে একই থাকবে।'
                : 'সিঙ্ক আসছে — Phase 2। এখনো শুধু এই ডিভাইসেই তথ্য থাকে।'),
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

  Future<void> _setMember(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('qard-hasanah-member-name', name);
    SyncService.setMemberName(name);
    final ws = _workspace;
    if (ws != null) {
      await SyncService.registerForPush(ws.id, name);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ws = _workspace;
    if (ws == null) {
      return QardLedger(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(SyncService.available
                ? 'সিঙ্ক চালু আছে — এই ওয়ার্কস্পেসের তথ্য সব ডিভাইসে একই থাকবে।'
                : 'সিঙ্ক আসছে — Phase 2। এখনো শুধু এই ডিভাইসেই তথ্য থাকে।'),
          ),
          ListTile(
            leading: const Icon(Icons.group_add_outlined),
            title: const Text('ওয়ার্কস্পেসে যোগ দিন'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _join,
          ),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: const Text('নতুন ওয়ার্কস্পেস তৈরি করুন'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _create,
          ),
        ],
      );
    }
    return QardLedger(
      children: [
        ListTile(
          leading: const Icon(Icons.group_outlined),
          title: Text(ws.name),
          subtitle: Text('চাবি: ${ws.accessKey}\nসদস্য: ${ws.memberNames.join(', ')}'),
        ),
        ListTile(
          title: const Text('এই ডিভাইসটি কার?'),
          subtitle: const Text('কার্যকলাপ ও মুছে ফেলার অধিকার এর উপর নির্ভর করে'),
          trailing: DropdownButton<String>(
            value: memberDisplayNames.contains(SyncService.currentMemberName)
                ? SyncService.currentMemberName
                : memberDisplayNames.first,
            items: memberDisplayNames
                .map((n) => DropdownMenuItem(value: n, child: Text(n)))
                .toList(),
            onChanged: (n) {
              if (n != null) _setMember(n);
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(SyncService.available
              ? 'সিঙ্ক চালু আছে — এই ওয়ার্কস্পেসের তথ্য সব ডিভাইসে একই থাকবে।'
              : 'সিঙ্ক আসছে — Phase 2। এখনো শুধু এই ডিভাইসেই তথ্য থাকে।'),
        ),
        ListTile(
          leading: const Icon(Icons.logout_outlined),
          title: const Text('ওয়ার্কস্পেস ছেড়ে দিন'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _leave,
        ),
      ],
    );
  }
}
