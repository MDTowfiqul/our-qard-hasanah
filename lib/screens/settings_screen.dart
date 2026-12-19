// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../auth/profile.dart';
import '../i18n.dart';
import '../store.dart';
import '../sync/backup_service.dart';
import '../sync/workspace.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Settings (Round 3): own profile (edit lives here), language,
/// theme, Groups (every workspace, manage or switch), Backup for
/// the current group (online snapshots + file backup/restore —
/// labels say just Backup/Restore), principles, sign out.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
    required this.profile,
    required this.onOpenProfile,
    required this.workspaces,
    required this.currentWorkspace,
    required this.currentUid,
    required this.onSwitchWorkspace,
    required this.onOpenGroup,
    required this.onCreatePersonal,
    required this.onCreateGroup,
    required this.onJoinGroup,
    required this.store,
    required this.onRestoreFile,
    required this.onListBackups,
    required this.onCreateBackup,
    required this.onRestoreBackup,
    required this.onDeleteBackup,
    required this.onOpenPrinciples,
    required this.onSignOut,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;
  final UserProfile profile;
  final VoidCallback onOpenProfile;
  final List<Workspace> workspaces;
  final Workspace currentWorkspace;
  final String currentUid;
  final ValueChanged<Workspace> onSwitchWorkspace;
  final ValueChanged<Workspace> onOpenGroup;
  final VoidCallback onCreatePersonal;
  final VoidCallback onCreateGroup;
  final VoidCallback onJoinGroup;
  final QardStore store;

  /// Restore a pasted/file backup into the current group. The
  /// current state is auto-saved first by the caller.
  final Future<bool> Function(String backupText) onRestoreFile;
  final Future<List<WorkspaceBackup>> Function() onListBackups;
  final Future<void> Function() onCreateBackup;
  final Future<bool> Function(WorkspaceBackup backup) onRestoreBackup;
  final Future<void> Function(WorkspaceBackup backup) onDeleteBackup;
  final VoidCallback onOpenPrinciples;
  final VoidCallback onSignOut;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<WorkspaceBackup>? _backups;
  bool _busy = false;

  bool get _isAdmin => widget.currentWorkspace.isAdmin(widget.currentUid);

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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) {
        final scheme = Theme.of(context).colorScheme;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // --- profile ---
            QardSectionHeader(t('Profile', 'প্রোফাইল')),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.onOpenProfile,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          widget.profile.initial,
                          style: TextStyle(
                            fontFamily: QardFonts.serif,
                            fontWeight: FontWeight.w700,
                            fontSize: 26,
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
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              widget.profile.email,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: scheme.onSurface.withAlpha(153),
                                  ),
                            ),
                            Text(
                              t('Edit profile', 'প্রোফাইল সম্পাদনা'),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: scheme.primary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: QardSpacing.section),
            // --- language ---
            QardSectionHeader(t('Language', 'ভাষা')),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t(
                        'Choose the app language. English is the '
                            'default; Bengali is also available.',
                        'অ্যাপের ভাষা বেছে নিন। ইংরেজি মূল ভাষা; বাংলাও আছে।',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface.withAlpha(179),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'en', label: Text('English')),
                        ButtonSegment(value: 'bn', label: Text('বাংলা')),
                      ],
                      selected: {lang},
                      onSelectionChanged: (selection) {
                        setLanguage(selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: QardSpacing.section),
            // --- appearance ---
            QardSectionHeader(t('Appearance', 'থিম')),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t(
                        'Light, dark, or follow your device.',
                        'হালকা, গাঢ়, অথবা ডিভাইস অনুযায়ী।',
                      ),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurface.withAlpha(179),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<ThemeMode>(
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text(t('System', 'সিস্টেম')),
                          icon: const Icon(Icons.phone_android_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text(t('Light', 'হালকা')),
                          icon: const Icon(Icons.light_mode_outlined),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text(t('Dark', 'গাঢ়')),
                          icon: const Icon(Icons.dark_mode_outlined),
                        ),
                      ],
                      selected: {widget.themeMode},
                      onSelectionChanged: (selection) {
                        widget.onThemeChanged(selection.first);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: QardSpacing.section),
            // --- groups ---
            QardSectionHeader(t('Groups', 'দল')),
            QardLedger(
              children: [
                for (final ws in widget.workspaces)
                  ListTile(
                    leading: Icon(
                      ws.isPersonal
                          ? Icons.person_outline
                          : Icons.group_outlined,
                    ),
                    title: Text(
                      ws.isPersonal ? t('My account', 'আমার হিসাব') : ws.name,
                    ),
                    subtitle: Text(workspaceSubtitle(ws, widget.currentUid)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (ws.id == widget.currentWorkspace.id)
                          Icon(Icons.check_circle, color: scheme.primary),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () => widget.onOpenGroup(ws),
                  ),
                ListTile(
                  leading: const Icon(Icons.group_add_outlined),
                  title: Text(t('Create a group', 'নতুন দল তৈরি করুন')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onCreateGroup,
                ),
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: Text(t('Join with a key', 'কোড দিয়ে যোগ দিন')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onJoinGroup,
                ),
                if (!widget.workspaces.any((w) => w.isPersonal))
                  ListTile(
                    leading: const Icon(Icons.person_add_outlined),
                    title: Text(
                      t('Use it for yourself', 'নিজের জন্য ব্যবহার করুন'),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: widget.onCreatePersonal,
                  ),
              ],
            ),
            const SizedBox(height: QardSpacing.section),
            // --- backup (current group) ---
            QardSectionHeader(
              t(
                'Backup — ${widget.currentWorkspace.isPersonal ? 'My account' : widget.currentWorkspace.name}',
                'ব্যাকআপ — ${widget.currentWorkspace.isPersonal ? 'আমার হিসাব' : widget.currentWorkspace.name}',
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
                        'Save a snapshot online',
                        'অনলাইনে একটি স্ন্যাপশট সংরক্ষণ করুন',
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
                      title: Text(
                        t('No online backups yet', 'এখনো কোনো অনলাইন ব্যাকআপ নেই'),
                      ),
                    )
                  else
                    for (final b in _backups!)
                      BackupTile(
                        backup: b,
                        onRestore: () => _confirmRestore(b),
                        onDelete: () => _confirmDeleteBackup(b),
                      ),
                  ListTile(
                    leading: const Icon(Icons.download_outlined),
                    title: Text(t('Save backup file', 'ব্যাকআপ ফাইল সংরক্ষণ')),
                    subtitle: Text(
                      t(
                        'Keep a copy of this backup yourself',
                        'এই ব্যাকআপের একটি কপি নিজের কাছে রাখুন',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showBackupText(widget.store.exportJson()),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore_outlined),
                    title: Text(t('Restore from file', 'ফাইল থেকে ফিরিয়ে আনুন')),
                    subtitle: Text(
                      t(
                        'Bring back a saved backup. The current '
                            'state is saved first.',
                        'সংরক্ষিত ব্যাকআপ ফিরিয়ে আনুন। বর্তমান অবস্থা আগে সংরক্ষিত হবে।',
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _busy ? null : _showRestoreDialog,
                  ),
                ],
              ),
            const SizedBox(height: QardSpacing.section),
            // --- about ---
            QardSectionHeader(t('About', 'পরিচিতি')),
            QardLedger(
              children: [
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(t('Our Principles', 'আমাদের মূলনীতি')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onOpenPrinciples,
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: Text(t('About this app', 'অ্যাপ সম্পর্কে')),
                  subtitle: Text(
                    t(
                      'An interest-free loan ledger for Qard '
                          'Hasanah groups and individuals. Loans are '
                          'recorded with witnesses, repaid with '
                          'gratitude, and never carry a stipulated '
                          'benefit. Your data stays in your group.',
                      'কর্যে হাসানা দল ও ব্যক্তিদের জন্য সুদমুক্ত ঋণের হিসাবের খাতা। ঋণ সাক্ষীসহ লেখা হয়, কৃতজ্ঞতাসহ ফেরত দেওয়া হয়, এবং কখনোই শর্তসাপেক্ষ লাভ থাকে না। আপনার তথ্য আপনার দলেই থাকে।',
                    ),
                  ),
                ),
                ListTile(
                  leading: Icon(Icons.logout_outlined, color: scheme.error),
                  title: Text(
                    t('Sign out', 'সাইন আউট'),
                    style: TextStyle(color: scheme.error),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: widget.onSignOut,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _showBackupText(String backupText) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Backup', 'ব্যাকআপ')),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              backupText,
              style: const TextStyle(fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t('Close', 'বন্ধ করুন')),
          ),
          FilledButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: backupText));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(t('Backup copied', 'ব্যাকআপ কপি করা হয়েছে'))),
              );
              Navigator.pop(dialogContext);
            },
            child: Text(t('Copy', 'কপি করুন')),
          ),
        ],
      ),
    );
  }

  Future<void> _showRestoreDialog() async {
    final controller = TextEditingController();
    final pasted = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Restore', 'ফিরিয়ে আনুন')),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: controller,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: t('Paste the backup here', 'ব্যাকআপটি এখানে পেস্ট করুন'),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(t('Restore', 'ফিরিয়ে আনুন')),
          ),
        ],
      ),
    );
    if (pasted == null || pasted.trim().isEmpty) return;
    await _run(() async {
      final restored = await widget.onRestoreFile(pasted);
      await _loadBackups();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              restored
                  ? t('Backup restored', 'ব্যাকআপ ফিরিয়ে আনা হয়েছে')
                  : t(
                      'That backup could not be read',
                      'ব্যাকআপটি পড়া যায়নি',
                    ),
            ),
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
                  : t(
                      'That backup could not be restored',
                      'ব্যাকআপটি ফিরিয়ে আনা যায়নি',
                    ),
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
}
