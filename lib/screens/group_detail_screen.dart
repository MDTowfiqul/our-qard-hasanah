// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../i18n.dart';
import '../sync/backup_service.dart';
import '../sync/workspace.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// One group (or personal space) managed from Settings → Groups
/// (Round 3): rename, invite key (view / copy / regenerate),
/// members, online backups (list / restore / delete), switch,
/// leave, delete. Admin-only actions are hidden for members;
/// backups are admin-only data (they contain private details), so
/// members see a note instead of the list.
class GroupDetailScreen extends StatefulWidget {
  const GroupDetailScreen({
    super.key,
    required this.workspace,
    required this.currentUid,
    required this.isCurrent,
    required this.onSwitch,
    required this.onRename,
    required this.onRegenerateKey,
    required this.onRemoveMember,
    required this.onLeave,
    required this.onDelete,
    required this.onListBackups,
    required this.onCreateBackup,
    required this.onRestoreBackup,
    required this.onDeleteBackup,
  });

  final Workspace workspace;
  final String currentUid;
  final bool isCurrent;
  final VoidCallback onSwitch;
  final Future<void> Function(String name) onRename;
  final Future<String?> Function() onRegenerateKey;
  final Future<void> Function(String memberUid) onRemoveMember;
  final Future<void> Function() onLeave;
  final Future<void> Function() onDelete;
  final Future<List<WorkspaceBackup>> Function() onListBackups;
  final Future<void> Function() onCreateBackup;
  final Future<bool> Function(WorkspaceBackup backup) onRestoreBackup;
  final Future<void> Function(WorkspaceBackup backup) onDeleteBackup;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  late Workspace _ws = widget.workspace;
  List<WorkspaceBackup>? _backups;
  bool _busy = false;

  bool get _isAdmin => _ws.isAdmin(widget.currentUid);

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final list = await widget.onListBackups();
    if (mounted) setState(() => _backups = list);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    await runGuarded(context, action);
    if (mounted) setState(() => _busy = false);
  }

  String get _displayName =>
      _ws.isPersonal ? t('My account', 'আমার হিসাব') : _ws.name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final members = _ws.members.values.toList()
      ..sort((a, b) => a.joinedAt.compareTo(b.joinedAt));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        QardLedger(
          children: [
            ListTile(
              leading: Icon(
                _ws.isPersonal ? Icons.person_outline : Icons.group_outlined,
              ),
              title: Text(_displayName),
              subtitle: Text(
                _isAdmin && !_ws.isPersonal
                    ? t(
                        'You are the admin • ${peopleCount(members.length)}',
                        'আপনি অ্যাডমিন • ${members.length} জন সদস্য',
                      )
                    : workspaceSubtitle(_ws, widget.currentUid),
              ),
              trailing: _isAdmin && !_ws.isPersonal
                  ? IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      tooltip: t('Rename group', 'দলের নাম বদলান'),
                      onPressed: _busy ? null : _rename,
                    )
                  : null,
            ),
            if (!widget.isCurrent)
              ListTile(
                leading: const Icon(Icons.swap_horiz_outlined),
                title: Text(t('Switch to this group', 'এই দলে যান')),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onSwitch,
              ),
          ],
        ),
        if (!_ws.isPersonal && _ws.inviteKey.isNotEmpty) ...[
          const SizedBox(height: QardSpacing.section),
          QardSectionHeader(t('Invite key', 'যোগদানের চাবি')),
          QardLedger(
            children: [
              ListTile(
                leading: const Icon(Icons.key_outlined),
                title: Text(
                  '${t('Invite key', 'যোগদানের চাবি')}: ${_ws.inviteKey}',
                ),
                subtitle: Text(
                  t('Give this key to new members', 'নতুন সদস্যকে এই চাবিটি দিন'),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.copy_outlined),
                  tooltip: t('Copy key', 'চাবি কপি করুন'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _ws.inviteKey));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t('Key copied', 'চাবি কপি করা হয়েছে'))),
                    );
                  },
                ),
              ),
              if (_isAdmin)
                ListTile(
                  leading: const Icon(Icons.refresh_outlined),
                  title: Text(t('Regenerate key', 'নতুন চাবি তৈরি করুন')),
                  subtitle: Text(
                    t(
                      'The old key will stop working',
                      'পুরোনো চাবিটি আর কাজ করবে না',
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _busy ? null : _regenerate,
                ),
            ],
          ),
        ],
        const SizedBox(height: QardSpacing.section),
        QardSectionHeader(t('Members', 'সদস্য')),
        QardLedger(
          children: [
            for (final m in members)
              ListTile(
                leading: PersonAvatar(m.name, size: 38),
                title: Text(
                  m.uid == widget.currentUid
                      ? '${m.name} (${t('you', 'আপনি')})'
                      : m.name,
                ),
                subtitle: Text(
                  m.isAdmin ? t('Admin', 'অ্যাডমিন') : t('Member', 'সদস্য'),
                ),
                trailing: (_isAdmin && m.uid != widget.currentUid)
                    ? IconButton(
                        icon: const Icon(Icons.person_remove_outlined),
                        tooltip: t('Remove member', 'সদস্য সরান'),
                        onPressed: _busy ? null : () => _confirmRemove(m),
                      )
                    : null,
              ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        QardSectionHeader(t('Online backups', 'অনলাইন ব্যাকআপ')),
        if (!widget.isCurrent && _isAdmin)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              t(
                'This group is not open right now, so its backups '
                    'use the last state synced on this device.',
                'এই দলটি এখন খোলা নেই, তাই এর ব্যাকআপ এই ডিভাইসে সর্বশেষ সিঙ্ক হওয়া অবস্থা থেকে নেওয়া হবে।',
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface.withAlpha(153),
              ),
            ),
          ),
        if (!_isAdmin)
          const AdminOnlyNote()
        else
          QardLedger(
            children: [
              ListTile(
                leading: const Icon(Icons.cloud_upload_outlined),
                title: Text(t('Back up now', 'এখনই ব্যাকআপ নিন')),
                subtitle: Text(
                  t(
                    'Save a snapshot of this group online',
                    'এই দলের একটি স্ন্যাপশট অনলাইনে সংরক্ষণ করুন',
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _busy
                    ? null
                    : () => _run(() async {
                        await widget.onCreateBackup();
                        await _loadBackups();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                t('Backup saved', 'ব্যাকআপ সংরক্ষিত হয়েছে'),
                              ),
                            ),
                          );
                        }
                      }),
              ),
              if (_backups == null)
                const ListTile(
                  leading: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  title: Text('…'),
                )
              else if (_backups!.isEmpty)
                ListTile(
                  leading: const Icon(Icons.cloud_off_outlined),
                  title: Text(t('No online backups yet', 'এখনো কোনো অনলাইন ব্যাকআপ নেই')),
                )
              else
                for (final b in _backups!)
                  BackupTile(
                    backup: b,
                    onRestore: () => _confirmRestore(b),
                    onDelete: () => _confirmDeleteBackup(b),
                  ),
            ],
          ),
        const SizedBox(height: QardSpacing.section),
        QardLedger(
          children: [
            if (!_ws.isPersonal && !_isAdmin)
              ListTile(
                leading: Icon(Icons.exit_to_app_outlined, color: scheme.error),
                title: Text(
                  t('Leave this group', 'এই দল ছেড়ে দিন'),
                  style: TextStyle(color: scheme.error),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _busy ? null : _confirmLeave,
              ),
            if (_isAdmin)
              ListTile(
                leading: Icon(Icons.delete_outline, color: scheme.error),
                title: Text(
                  _ws.isPersonal
                      ? t('Delete my account space', 'আমার হিসাব মুছুন')
                      : t('Delete this group', 'এই দল মুছুন'),
                  style: TextStyle(color: scheme.error),
                ),
                subtitle: Text(
                  t(
                    'All its records and backups are removed',
                    'এর সব হিসাব ও ব্যাকআপ মুছে যাবে',
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _busy ? null : _confirmDelete,
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _rename() async {
    final controller = TextEditingController(text: _ws.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Rename group', 'দলের নাম বদলান')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: t('Group name', 'দলের নাম')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(t('Save', 'সংরক্ষণ করুন')),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    await _run(() async {
      await widget.onRename(name.trim());
      if (mounted) setState(() => _ws = _ws.copyWith(name: name.trim()));
    });
  }

  Future<void> _regenerate() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Regenerate key?', 'নতুন চাবি তৈরি করবেন?')),
        content: Text(
          t(
            'The old key will stop working immediately. Members '
                'already in the group are not affected.',
            'পুরোনো চাবিটি সঙ্গে সঙ্গে কাজ করা বন্ধ করবে। দলে ইতিমধ্যে থাকা সদস্যদের কোনো সমস্যা হবে না।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t('Regenerate', 'নতুন তৈরি করুন')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() async {
      final key = await widget.onRegenerateKey();
      if (key != null && mounted) {
        setState(() => _ws = _ws.copyWith(inviteKey: key));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('New key created', 'নতুন চাবি তৈরি হয়েছে'))),
        );
      }
    });
  }

  Future<void> _confirmRemove(WorkspaceMember member) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Remove member?', 'সদস্য সরাবেন?')),
        content: Text(
          t(
            '${member.name} will no longer see this group\'s data.',
            '${member.name} আর এই দলের তথ্য দেখতে পাবেন না।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t('Remove', 'সরান')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() async {
      await widget.onRemoveMember(member.uid);
      if (mounted) {
        setState(
          () => _ws = _ws.copyWith(
            members: {
              for (final e in _ws.members.entries)
                if (e.key != member.uid) e.key: e.value,
            },
          ),
        );
      }
    });
  }

  Future<void> _confirmRestore(WorkspaceBackup backup) async {
    if (!await confirmRestoreBackup(context, backup)) return;
    await _run(() async {
      final restored = await widget.onRestoreBackup(backup);
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              restored
                  ? t('Backup restored', 'ব্যাকআপ ফিরিয়ে আনা হয়েছে')
                  : t('That backup could not be restored', 'ব্যাকআপটি ফিরিয়ে আনা যায়নি'),
            ),
          ),
        );
      }
    });
  }

  Future<void> _confirmDeleteBackup(WorkspaceBackup backup) async {
    if (!await confirmDeleteBackup(context, backup)) return;
    await _run(() async {
      await widget.onDeleteBackup(backup);
      await _loadBackups();
    });
  }

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Leave this group?', 'দল ছেড়ে দেবেন?')),
        content: Text(
          t(
            'You will no longer see this group\'s data.',
            'আপনি আর এই দলের তথ্য দেখতে পাবেন না।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t('Leave', 'ছেড়ে দিন')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(widget.onLeave);
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          _ws.isPersonal
              ? t('Delete my account space?', 'আমার হিসাব মুছবেন?')
              : t('Delete this group?', 'এই দল মুছবেন?'),
        ),
        content: Text(
          t(
            'All borrowers, loans, activity and backups in it will '
                'be removed for everyone. This cannot be undone.',
            'এর সব ঋণগ্রহীতা, ঋণ, কার্যকলাপ ও ব্যাকআপ সবার জন্য মুছে যাবে। এটি আর ফেরানো যাবে না।',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t('Delete', 'মুছুন')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(widget.onDelete);
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }
}
