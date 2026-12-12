// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/profile.dart';
import '../store.dart';
import '../sync/workspace.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Settings (2026-12-12 auth round): theme, workspace management
/// (switch / create / join / members / invite key), JSON backup
/// export/import, principles, sign out. Own-profile editing lives
/// on the profile screen (avatar tap).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onThemeChanged,
    required this.store,
    required this.themeMode,
    required this.profile,
    required this.workspace,
    required this.workspaces,
    required this.onSwitchWorkspace,
    required this.onCreatePersonal,
    required this.onCreateGroup,
    required this.onJoinGroup,
    required this.onRemoveMember,
    required this.onLeaveWorkspace,
    required this.onImportBackup,
    required this.onSignOut,
    this.onOpenPrinciples,
  });

  final void Function(ThemeMode) onThemeChanged;
  final QardStore store;
  final ThemeMode themeMode;
  final UserProfile profile;
  final Workspace workspace;
  final List<Workspace> workspaces;
  final void Function(Workspace) onSwitchWorkspace;
  final Future<void> Function() onCreatePersonal;
  final Future<String?> Function(String groupName) onCreateGroup;
  final Future<bool> Function(String inviteKey) onJoinGroup;
  final Future<void> Function(String memberUid) onRemoveMember;
  final Future<void> Function() onLeaveWorkspace;

  /// Returns true when the backup parsed and was applied+pushed.
  final Future<bool> Function(String json) onImportBackup;
  final VoidCallback onSignOut;
  final VoidCallback? onOpenPrinciples;

  bool get _isAdmin => workspace.isAdmin(profile.uid);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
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
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurface.withAlpha(153)),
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
        const QardSectionHeader('ওয়ার্কস্পেস'),
        _workspaceCard(context),
        const SizedBox(height: QardSpacing.section),
        const QardSectionHeader('ব্যাকআপ'),
        QardLedger(
          children: [
            ListTile(
              leading: const Icon(Icons.upload_outlined),
              title: const Text('ব্যাকআপ রপ্তানি (JSON)'),
              subtitle: Text(
                _isAdmin
                    ? 'সব তথ্যসহ'
                    : 'ব্যক্তিগত তথ্য ছাড়া (শুধু অ্যাডমিনের কাছে থাকে)',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showExportDialog(context),
            ),
            ListTile(
              leading: const Icon(Icons.download_outlined),
              title: const Text('ব্যাকআপ আমদানি (JSON)'),
              subtitle: const Text('বর্তমান ওয়ার্কস্পেসের তথ্য বদলে যাবে'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showImportDialog(context),
            ),
          ],
        ),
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
        QardLedger(
          children: [
            ListTile(
              leading: Icon(Icons.logout_outlined, color: scheme.error),
              title: Text('সাইন আউট', style: TextStyle(color: scheme.error)),
              subtitle: Text(profile.email),
              trailing: const Icon(Icons.chevron_right),
              onTap: onSignOut,
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withAlpha(102),
            borderRadius: BorderRadius.circular(QardRadii.card),
            border: Border.all(color: scheme.primary.withAlpha(77)),
          ),
          child: const Text(
            'কর্যে হাসানা একটি সুদমুক্ত ঋণ ব্যবস্থা। '
            'ঋণগ্রহীতাকে শুধু ঋণকৃত অংশই পরিশোধ করতে হয়। '
            'আপনার তথ্য শুধু আপনার ওয়ার্কস্পেসের সদস্যরাই দেখতে পান; '
            'ঋণগ্রহীতার ব্যক্তিগত তথ্য শুধু অ্যাডমিন দেখতে পান।',
          ),
        ),
      ],
    );
  }

  Widget _workspaceCard(BuildContext context) {
    final ws = workspace;
    final members = ws.members.values.toList()
      ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt));
    return QardLedger(
      children: [
        ListTile(
          leading: Icon(
            ws.isPersonal ? Icons.person_outline : Icons.group_outlined,
          ),
          title: Text(ws.name),
          subtitle: Text(
            ws.isPersonal
                ? 'ব্যক্তিগত হিসাব — শুধু আপনি'
                : _isAdmin
                ? 'আপনি অ্যাডমিন • ${members.length} জন সদস্য'
                : '${members.length} জন সদস্য',
          ),
        ),
        if (!ws.isPersonal && ws.inviteKey.isNotEmpty)
          ListTile(
            leading: const Icon(Icons.key_outlined),
            title: Text('যোগদানের চাবি: ${ws.inviteKey}'),
            subtitle: const Text('নতুন সদস্যকে এই চাবিটি দিন'),
            trailing: IconButton(
              icon: const Icon(Icons.copy_outlined),
              tooltip: 'চাবি কপি করুন',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: ws.inviteKey));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('চাবি কপি করা হয়েছে')),
                );
              },
            ),
          ),
        if (!ws.isPersonal)
          for (final m in members)
            ListTile(
              leading: PersonAvatar(m.name, size: 38),
              title: Text(m.uid == profile.uid ? '${m.name} (আপনি)' : m.name),
              subtitle: Text(m.isAdmin ? 'অ্যাডমিন' : 'সদস্য'),
              trailing: (_isAdmin && m.uid != profile.uid)
                  ? IconButton(
                      icon: const Icon(Icons.person_remove_outlined),
                      tooltip: 'সদস্য সরান',
                      onPressed: () => _confirmRemove(context, m),
                    )
                  : null,
            ),
        if (workspaces.length > 1)
          ListTile(
            leading: const Icon(Icons.swap_horiz_outlined),
            title: const Text('ওয়ার্কস্পেস বদলান'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showSwitcher(context),
          ),
        ListTile(
          leading: const Icon(Icons.group_add_outlined),
          title: const Text('নতুন দল তৈরি করুন'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _createGroup(context),
        ),
        ListTile(
          leading: const Icon(Icons.key_outlined),
          title: const Text('চাবি দিয়ে দলে যোগ দিন'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _joinGroup(context),
        ),
        if (!workspaces.any((w) => w.isPersonal))
          ListTile(
            leading: const Icon(Icons.person_add_outlined),
            title: const Text('ব্যক্তিগত হিসাব তৈরি করুন'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await onCreatePersonal();
            },
          ),
        if (!ws.isPersonal && !_isAdmin)
          ListTile(
            leading: const Icon(Icons.exit_to_app_outlined),
            title: const Text('এই দল ছেড়ে দিন'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _confirmLeave(context),
          ),
      ],
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WorkspaceMember member,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('সদস্য সরাবেন?'),
        content: Text('${member.name} আর এই দলের তথ্য দেখতে পাবেন না।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('সরান'),
          ),
        ],
      ),
    );
    if (ok == true) await onRemoveMember(member.uid);
  }

  Future<void> _confirmLeave(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('দল ছেড়ে দেবেন?'),
        content: const Text('আপনি আর এই দলের তথ্য দেখতে পাবেন না।'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('ছেড়ে দিন'),
          ),
        ],
      ),
    );
    if (ok == true) await onLeaveWorkspace();
  }

  void _showSwitcher(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetHeader(title: 'ওয়ার্কস্পেস বদলান'),
            for (final ws in workspaces)
              ListTile(
                leading: Icon(
                  ws.isPersonal ? Icons.person_outline : Icons.group_outlined,
                ),
                title: Text(ws.name),
                subtitle: Text(
                  ws.isPersonal ? 'ব্যক্তিগত' : '${ws.members.length} জন সদস্য',
                ),
                trailing: ws.id == workspace.id
                    ? const Icon(Icons.check, color: QardColors.emerald)
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (ws.id != workspace.id) onSwitchWorkspace(ws);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _createGroup(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('নতুন দল তৈরি করুন'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'দলের নাম',
            hintText: 'যেমন: আমাদের কর্যে হাসানা',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('তৈরি করুন'),
          ),
        ],
      ),
    );
    if (name == null || !context.mounted) return;
    final key = await onCreateGroup(name);
    if (key != null && context.mounted) {
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('দল তৈরি হয়েছে'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('সদস্যদের এই চাবিটি দিন:'),
              const SizedBox(height: 12),
              SelectableText(
                key,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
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

  Future<void> _joinGroup(BuildContext context) async {
    final controller = TextEditingController();
    final key = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('দলে যোগ দিন'),
        content: TextField(
          controller: controller,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            labelText: '৬ অক্ষরের চাবি',
            hintText: 'যেমন: K7M2QX',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('যোগ দিন'),
          ),
        ],
      ),
    );
    if (key == null || key.trim().isEmpty || !context.mounted) return;
    final ok = await onJoinGroup(key);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'দলে যোগ দেওয়া হয়েছে'
              : 'এই চাবিটি দিয়ে কোনো দল পাওয়া যায়নি',
        ),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    final json = store.exportJson();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('ব্যাকআপ রপ্তানি'),
        content: SingleChildScrollView(child: SelectableText(json)),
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
              final ok = await onImportBackup(controller.text);
              if (!dialogContext.mounted) return;
              Navigator.pop(dialogContext);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'ব্যাকআপ ফিরিয়ে আনা হয়েছে'
                        : 'অবৈধ ব্যাকআপ — কিছুই বদলায়নি',
                  ),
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
