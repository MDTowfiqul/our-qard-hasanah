// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/auth_service.dart';
import 'auth/profile.dart';
import 'i18n.dart';
import 'models.dart';
import 'principles_content.dart';
import 'screens/activity_screen.dart';
import 'screens/borrower_detail_screen.dart';
import 'screens/borrowers_screen.dart';
import 'screens/group_detail_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lenders_screen.dart';
import 'screens/loan_form.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/principles_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/workspace_setup_screen.dart';
import 'store.dart';
import 'sync/activity.dart';
import 'sync/backup_service.dart';
import 'sync/sync_service.dart';
import 'sync/workspace.dart';
import 'sync/workspace_service.dart';
import 'theme.dart';
import 'widgets/qard_components.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Never throws: if Firebase is unavailable the app shows a
  // connection message instead of data (login needs Firebase).
  await SyncService.init();
  await loadLanguage();
  runApp(const QardHasanahApp());
}

/// কর্যে হাসানা / Qard Hasanah — interest-free loan tracker.
///
/// 2026-12-12 auth round: no data before sign-in (Google or
/// email). After sign-in the user works in a workspace — a personal
/// space or a group (creator = admin; borrower private details are
/// admin-only). Fresh workspaces start empty; existing data arrives
/// only through backup import or the pre-auth on-device offer.
class QardHasanahApp extends StatefulWidget {
  const QardHasanahApp({super.key, this.auth, this.workspaces, this.backups});

  /// Injectable for tests; defaults to the Firebase services.
  final AuthService? auth;
  final WorkspaceService? workspaces;
  final BackupService? backups;

  @override
  State<QardHasanahApp> createState() => _QardHasanahAppState();
}

class _QardHasanahAppState extends State<QardHasanahApp> {
  // The State's own context sits above MaterialApp, so it has no
  // Navigator ancestor. All pushes/dialogs go through this key.
  final _navigatorKey = GlobalKey<NavigatorState>();

  late final AuthService _auth = widget.auth ?? FirebaseAuthService();
  late final WorkspaceService _workspaceService =
      widget.workspaces ?? FirestoreWorkspaceService();
  late final BackupService _backups =
      widget.backups ?? FirestoreBackupService();

  ThemeMode _themeMode = ThemeMode.system;
  bool _booting = true;
  AuthUser? _user;
  UserProfile? _profile;
  List<Workspace> _workspaces = [];
  Workspace? _workspace;
  QardStore? _store;
  bool _legacyAvailable = false;
  bool _onboarded = false;
  int _tab = 0;
  StreamSubscription<AuthUser?>? _authSub;
  final _subscriptions = <StreamSubscription>[];
  // Remote IDs seen this session, so remote deletions propagate
  // without dropping local-only records still queued for push.
  final _seenPersonIds = <String>{};
  final _seenLoanIds = <String>{};

  bool get _isAdmin =>
      _workspace != null && _user != null && _workspace!.isAdmin(_user!.uid);

  String get _actorName =>
      (_profile?.name.isNotEmpty ?? false) ? _profile!.name : 'You';

  @override
  void initState() {
    super.initState();
    SyncService.onPushReceived = _openActivity;
    _boot();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _boot() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString('qard-hasanah-theme');
    final onboarded = prefs.getBool('qard-hasanah-onboarded') ?? false;
    if (mounted) {
      setState(() {
        _themeMode = switch (theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        _onboarded = onboarded;
      });
    }
    _authSub = _auth.authState.listen((user) async {
      if (!mounted) return;
      if (user == null) {
        _clearSession();
        setState(() => _booting = false);
      } else if (_user?.uid != user.uid) {
        setState(() {
          _user = user;
          _booting = true;
        });
        await _enterUser(user);
      }
    });
  }

  void _clearSession() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
    SyncService.setWorkspace(null);
    _user = null;
    _profile = null;
    _workspaces = [];
    _workspace = null;
    _store = null;
    _tab = 0;
  }

  Future<void> _enterUser(AuthUser user) async {
    try {
      var profile = await SyncService.loadProfile(user.uid);
      if (profile == null) {
        profile = UserProfile(
          uid: user.uid,
          name: (user.displayName?.trim().isNotEmpty ?? false)
              ? user.displayName!.trim()
              : user.email.split('@').first,
          email: user.email,
        );
        await SyncService.saveProfile(profile);
      }
      final workspaces = await _workspaceService.listMine(user.uid);
      final legacy = await QardStore.loadLegacy();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _workspaces = workspaces;
        _legacyAvailable = legacy != null;
        _booting = false;
      });
      if (workspaces.isNotEmpty) {
        final prefs = await SharedPreferences.getInstance();
        final lastId = prefs.getString('qard-hasanah-last-ws-${user.uid}');
        final initial = workspaces.firstWhere(
          (w) => w.id == lastId,
          orElse: () => workspaces.first,
        );
        await _openWorkspace(initial);
      }
    } catch (_) {
      if (mounted) setState(() => _booting = false);
    }
  }

  Future<void> _openWorkspace(Workspace workspace) async {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _subscriptions.clear();
    _seenPersonIds.clear();
    _seenLoanIds.clear();
    final isAdmin = _user != null && workspace.isAdmin(_user!.uid);
    SyncService.setWorkspace(workspace.id, isAdmin: isAdmin);
    final store = await QardStore.load(workspaceId: workspace.id);
    // History titles mirror (v1.0.2): the workspace doc is the
    // synced source, the store cache carries them offline. The doc
    // wins, except an admin whose local titles never reached the
    // doc (offline import) pushes them up so members receive them.
    if (workspace.historyTitles.isNotEmpty || !isAdmin) {
      store.historyTitles = workspace.historyTitles;
    } else if (store.historyTitles.isNotEmpty) {
      unawaited(
        _workspaceService
            .saveHistoryTitles(
              workspaceId: workspace.id,
              historyTitles: store.historyTitles,
            )
            .catchError((_) {}),
      );
    }
    if (!mounted) return;
    setState(() {
      _workspace = workspace;
      _store = store;
      _tab = 0;
    });
    final prefs = await SharedPreferences.getInstance();
    if (_user != null) {
      await prefs.setString('qard-hasanah-last-ws-${_user!.uid}', workspace.id);
      unawaited(
        SyncService.registerForPush(workspace.id, _user!.uid, _actorName),
      );
    }
    _subscribeSync(workspace);
  }

  /// Live sync merge. Persons arrive as public records; local
  /// private fields are preserved across the merge, and admins then
  /// fetch the private docs. Loans use last-write-wins with the
  /// losing local edit recorded in the activity feed. Stored
  /// per-person totals are never recomputed.
  void _subscribeSync(Workspace workspace) {
    final store = _store;
    if (store == null || !SyncService.available) return;
    final wsId = workspace.id;
    final isAdmin = _isAdmin;
    SyncService.flushQueue();
    _subscriptions.add(
      SyncService.personsStream(wsId).listen((remote) async {
        final remoteIds = remote.map((p) => p.id).toSet();
        final merged = <Person>[];
        for (final rp in remote) {
          final local = store.persons.where((p) => p.id == rp.id).firstOrNull;
          if (local != null && local.hasPrivateDetails) {
            rp.applyPrivate(local.toPrivateJson());
          }
          merged.add(rp);
        }
        // Keep local-only persons still queued for push; drop ones
        // that were seen remotely before and are now gone (deleted).
        for (final lp in store.persons) {
          if (!remoteIds.contains(lp.id) && !_seenPersonIds.contains(lp.id)) {
            merged.add(lp);
          }
        }
        _seenPersonIds.addAll(remoteIds);
        store.persons = merged;
        if (isAdmin) {
          final privates = await SyncService.fetchPrivateDetails(
            wsId,
            remoteIds,
          );
          for (final p in store.persons) {
            final priv = privates[p.id];
            if (priv != null) p.applyPrivate(priv);
          }
        }
        await _refresh();
      }),
    );
    _subscriptions.add(
      SyncService.loansStream(wsId).listen((remote) async {
        var changed = false;
        final remoteIds = remote.map((l) => l.id).toSet();
        for (final rl in remote) {
          final i = store.loans.indexWhere((l) => l.id == rl.id);
          if (i < 0) {
            store.upsertLoan(rl);
            changed = true;
          } else {
            final local = store.loans[i];
            final winner = resolveConflict(local, rl);
            final differs =
                rl.amountTaka != local.amountTaka ||
                rl.note != local.note ||
                rl.date != local.date ||
                rl.promisedDate != local.promisedDate ||
                rl.actualRepaymentDate != local.actualRepaymentDate ||
                rl.ordinal != local.ordinal;
            if (winner == rl && differs) {
              store.appendActivity(
                ActivityEvent(
                  id: 'e-sync-${local.id}-${DateTime.now().millisecondsSinceEpoch}',
                  actorName: 'Sync',
                  action: 'edited loan',
                  personId: local.personId,
                  amountTaka: local.amountTaka,
                  at: DateTime.now(),
                ),
              );
              store.upsertLoan(rl);
              changed = true;
            }
          }
        }
        final before = store.loans.length;
        store.loans.removeWhere(
          (l) => !remoteIds.contains(l.id) && _seenLoanIds.contains(l.id),
        );
        if (store.loans.length != before) changed = true;
        _seenLoanIds.addAll(remoteIds);
        if (changed) await _refresh();
      }),
    );
    _subscriptions.add(
      SyncService.activityStream(wsId).listen((remote) async {
        var changed = false;
        for (final re in remote) {
          if (!store.activity.any((e) => e.id == re.id)) {
            store.appendActivity(re);
            changed = true;
          }
        }
        if (changed) await _refresh();
      }),
    );
  }

  List<ActivityEvent> _activityEvents(QardStore store) =>
      store.activity.isNotEmpty
      ? store.activity
      : activityFromLoans(store.loans);

  Future<void> _refresh() async {
    await _store?.save();
    if (mounted) setState(() {});
  }

  Future<void> _setTheme(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('qard-hasanah-theme', switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
    if (mounted) setState(() => _themeMode = mode);
  }

  Future<void> _dismissOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('qard-hasanah-onboarded', true);
    if (mounted) setState(() => _onboarded = true);
  }

  void _recordActivity({
    required String action,
    required String personId,
    required int amountTaka,
    String personLabel = '',
  }) {
    final store = _store;
    if (store == null) return;
    _recordActivityOn(
      store,
      _workspace,
      action: action,
      personId: personId,
      amountTaka: amountTaka,
      personLabel: personLabel,
    );
  }

  void _recordActivityOn(
    QardStore store,
    Workspace? ws, {
    required String action,
    required String personId,
    required int amountTaka,
    String personLabel = '',
  }) {
    final event = ActivityEvent(
      id: 'e-$personId-${DateTime.now().millisecondsSinceEpoch}',
      actorName: _actorName,
      action: action,
      personId: personId,
      amountTaka: amountTaka,
      at: DateTime.now(),
      personLabel: personLabel,
    );
    store.appendActivity(event);
    if (ws != null) unawaited(SyncService.pushActivity(ws.id, event));
  }

  Future<void> _saveLoan(Person person, Loan loan) async {
    final store = _store;
    if (store == null) return;
    final isNew = !store.loans.any((l) => l.id == loan.id);
    store.upsertLoan(loan);
    _recordActivity(
      action: isNew
          ? 'added loan'
          : (loan.isRepaid ? 'recorded repayment' : 'edited loan'),
      personId: person.id,
      amountTaka: loan.amountTaka,
      personLabel: person.ordinalLabel,
    );
    await _refresh();
    await SyncService.queueLoan(loan);
  }

  Future<void> _savePerson(Person person, {bool isNew = false}) async {
    final store = _store;
    if (store == null) return;
    store.upsertPerson(person);
    _recordActivity(
      action: isNew
          ? (person.isLender && !person.isBorrower
                ? 'added lender'
                : 'added borrower')
          : 'edited person',
      personId: person.id,
      amountTaka: 0,
      personLabel: person.name,
    );
    await _refresh();
    await SyncService.queuePerson(person);
  }

  void _openBorrower(Person person) {
    final store = _store;
    if (store == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => BorrowerDetailScreen(
          person: person,
          loans: store.loans,
          canDelete: _isAdmin,
          isAdmin: _isAdmin,
          onSavePerson: (p) => _savePerson(p),
          onSaveLoan: (loan) => _saveLoan(person, loan),
          onDeleteLoan: (loan) async {
            store.deleteLoan(loan.id);
            _recordActivity(
              action: 'deleted loan',
              personId: person.id,
              amountTaka: loan.amountTaka,
              personLabel: person.ordinalLabel,
            );
            await _refresh();
            final ws = _workspace;
            if (ws != null) {
              await SyncService.deleteLoan(ws.id, loan.id);
            }
          },
        ),
      ),
    );
  }

  void _openLender(Person person) {
    final store = _store;
    if (store == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => LenderDetailScreen(
          person: person,
          loans: store.loans,
          isAdmin: _isAdmin,
          onSavePerson: (p) => _savePerson(p),
          onSaveLoan: (loan) => _saveLoan(person, loan),
        ),
      ),
    );
  }

  void _openPrinciples() {
    final ws = _workspace;
    if (ws == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(t('Our Principles', 'আমাদের মূলনীতি'))),
          body: PrinciplesScreen(
            sections: ws.effectivePrinciples,
            memberNames: [
              for (final m in ws.members.values) m.name,
            ],
            isAdmin: _isAdmin,
            onSave: _savePrinciples,
          ),
        ),
      ),
    );
  }

  Future<void> _savePrinciples(List<PrincipleSection> sections) async {
    final ws = _workspace;
    if (ws == null) return;
    await _workspaceService.savePrinciples(
      workspaceId: ws.id,
      principles: sections,
    );
    if (!mounted) return;
    final updated = ws.copyWith(principles: sections);
    setState(() {
      _workspace = updated;
      _workspaces = [for (final w in _workspaces) w.id == ws.id ? updated : w];
    });
  }

  void _openActivity() {
    final store = _store;
    if (store == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(t('Activity', 'কার্যকলাপ'))),
          body: ActivityScreen(events: _activityEvents(store)),
        ),
      ),
    );
  }

  void _openProfile() {
    final profile = _profile;
    if (profile == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(t('My profile', 'আমার প্রোফাইল'))),
          body: ProfileScreen(profile: profile, onSave: _saveProfile),
        ),
      ),
    );
  }

  Future<void> _saveProfile(UserProfile profile) async {
    await SyncService.saveProfile(profile);
    // Mirror the name into every workspace member entry.
    for (final ws in _workspaces) {
      try {
        await _workspaceService.updateMemberName(
          workspaceId: ws.id,
          uid: profile.uid,
          name: profile.name,
        );
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _profile = profile;
        _workspaces = [
          for (final ws in _workspaces)
            ws.copyWith(
              members: {
                for (final e in ws.members.entries)
                  e.key: e.key == profile.uid
                      ? e.value.copyWith(name: profile.name)
                      : e.value,
              },
            ),
        ];
        final current = _workspace;
        if (current != null) {
          _workspace = _workspaces.firstWhere(
            (w) => w.id == current.id,
            orElse: () => current,
          );
        }
      });
    }
  }

  Future<void> _signOut() async {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    await _auth.signOut();
  }

  // ---- Workspace lifecycle -------------------------------------------

  Future<void> _applyImport(String? importJson, bool importLegacy) async {
    final store = _store;
    final ws = _workspace;
    if (store == null || ws == null) return;
    final wantsImport =
        (importJson != null && importJson.trim().isNotEmpty) || importLegacy;
    if (wantsImport && (store.persons.isNotEmpty || store.loans.isNotEmpty)) {
      // Importing over existing data: keep the previous state as a
      // snapshot first. (Fresh spaces are empty — nothing to save.)
      await _createBackupFor(
        ws,
        label:
            '${t('Before restore', 'ফিরিয়ে আনার আগে')} — ${stampLabel(DateTime.now())}',
      );
    }
    var applied = false;
    if (importJson != null && importJson.trim().isNotEmpty) {
      applied = store.importJson(importJson);
    } else if (importLegacy) {
      final legacy = await QardStore.loadLegacy();
      if (legacy != null) {
        store.persons = legacy.persons;
        store.loans = legacy.loans;
        store.activity = legacy.activity;
        store.historyTitles = legacy.historyTitles;
        applied = true;
        await QardStore.clearLegacy();
        if (mounted) setState(() => _legacyAvailable = false);
      }
    }
    if (applied) {
      _recordActivity(action: 'imported backup', personId: '', amountTaka: 0);
      await _refresh();
      await SyncService.pushAll(ws.id, store, includePrivate: _isAdmin);
      // Imported history titles sync through the workspace doc;
      // only the admin may write them (rules).
      if (_isAdminOf(ws)) {
        unawaited(
          _workspaceService
              .saveHistoryTitles(
                workspaceId: ws.id,
                historyTitles: store.historyTitles,
              )
              .catchError((_) {}),
        );
        if (mounted) {
          final updated = ws.copyWith(historyTitles: store.historyTitles);
          setState(() {
            _workspace = updated;
            _workspaces = [
              for (final w in _workspaces) w.id == ws.id ? updated : w,
            ];
          });
        }
      }
    }
  }

  Future<void> _createPersonal(String? importJson, bool importLegacy) async {
    final user = _user;
    if (user == null) return;
    final ws = await _workspaceService.createPersonal(
      uid: user.uid,
      name: _actorName,
    );
    if (!mounted) return;
    setState(() => _workspaces = [..._workspaces, ws]);
    await _openWorkspace(ws);
    await _applyImport(importJson, importLegacy);
  }

  Future<String?> _createGroup(
    String groupName,
    String? importJson,
    bool importLegacy,
  ) async {
    final user = _user;
    if (user == null) return null;
    final ws = await _workspaceService.createGroup(
      uid: user.uid,
      memberName: _actorName,
      groupName: groupName,
    );
    if (!mounted) return ws.inviteKey;
    setState(() => _workspaces = [..._workspaces, ws]);
    await _openWorkspace(ws);
    await _applyImport(importJson, importLegacy);
    return ws.inviteKey;
  }

  Future<bool> _joinGroup(String inviteKey) async {
    final user = _user;
    if (user == null) return false;
    final ws = await _workspaceService.joinByKey(
      uid: user.uid,
      memberName: _actorName,
      inviteKey: inviteKey,
    );
    if (ws == null) return false;
    if (!mounted) return true;
    setState(() {
      _workspaces = [
        for (final w in _workspaces)
          if (w.id != ws.id) w,
        ws,
      ];
    });
    await _openWorkspace(ws);
    return true;
  }

  void _replaceWorkspace(Workspace updated) {
    if (!mounted) return;
    setState(() {
      _workspaces = [
        for (final w in _workspaces) w.id == updated.id ? updated : w,
      ];
      if (_workspace?.id == updated.id) _workspace = updated;
    });
  }

  Future<void> _removeMemberFrom(Workspace ws, String memberUid) async {
    await _workspaceService.removeMember(
      workspaceId: ws.id,
      memberUid: memberUid,
    );
    _replaceWorkspace(
      ws.copyWith(
        members: {
          for (final e in ws.members.entries)
            if (e.key != memberUid) e.key: e.value,
        },
      ),
    );
  }

  Future<void> _renameGroup(Workspace ws, String name) async {
    await _workspaceService.renameWorkspace(workspaceId: ws.id, name: name);
    _replaceWorkspace(ws.copyWith(name: name));
  }

  Future<String?> _regenerateKey(Workspace ws) async {
    final key = await _workspaceService.regenerateInviteKey(workspace: ws);
    _replaceWorkspace(ws.copyWith(inviteKey: key));
    return key;
  }

  Future<void> _leaveGroup(Workspace ws) async {
    final user = _user;
    if (user == null) return;
    await _workspaceService.leave(workspaceId: ws.id, uid: user.uid);
    if (!mounted) return;
    final wasCurrent = _workspace?.id == ws.id;
    final remaining = _workspaces.where((w) => w.id != ws.id).toList();
    setState(() {
      _workspaces = remaining;
      if (wasCurrent) {
        _workspace = null;
        _store = null;
      }
    });
    if (wasCurrent) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      if (remaining.isNotEmpty) await _openWorkspace(remaining.first);
    }
  }

  Future<void> _deleteGroup(Workspace ws) async {
    await _workspaceService.deleteWorkspace(workspace: ws);
    if (!mounted) return;
    final wasCurrent = _workspace?.id == ws.id;
    final remaining = _workspaces.where((w) => w.id != ws.id).toList();
    setState(() {
      _workspaces = remaining;
      if (wasCurrent) {
        _workspace = null;
        _store = null;
      }
    });
    if (wasCurrent) {
      _navigatorKey.currentState?.popUntil((route) => route.isFirst);
      if (remaining.isNotEmpty) await _openWorkspace(remaining.first);
    }
  }

  // ---- Backups -------------------------------------------------------

  bool _isAdminOf(Workspace ws) => _user != null && ws.isAdmin(_user!.uid);

  /// The store for [ws]: the live one when it is current, otherwise
  /// the on-device cache (last synced state on this device).
  Future<QardStore?> _storeFor(Workspace ws) async {
    if (_workspace?.id == ws.id && _store != null) return _store;
    return QardStore.load(workspaceId: ws.id);
  }

  Future<void> _createBackupFor(Workspace ws, {String label = ''}) async {
    final store = await _storeFor(ws);
    final user = _user;
    if (store == null || user == null) return;
    await _backups.createBackup(
      ws.id,
      isAdmin: _isAdminOf(ws),
      uid: user.uid,
      name: _actorName,
      label: label,
      data: store.exportJson(),
    );
    if (_workspace?.id == ws.id) {
      _recordActivity(action: 'created backup', personId: '', amountTaka: 0);
      await _refresh();
    }
  }

  Future<List<WorkspaceBackup>> _listBackupsFor(Workspace ws) =>
      _backups.listBackups(ws.id, isAdmin: _isAdminOf(ws));

  Future<bool> _restoreBackupFor(Workspace ws, WorkspaceBackup backup) =>
      _restoreInto(ws, backup.data);

  Future<void> _deleteBackupFor(Workspace ws, WorkspaceBackup backup) =>
      _backups.deleteBackup(ws.id, backup, isAdmin: _isAdminOf(ws));

  /// Restore [json] into [ws]. The current state is saved as a
  /// snapshot first ("Before restore — …") so the previous version
  /// stays accessible. Admin restore replaces: remote records
  /// absent from the backup are removed.
  Future<bool> _restoreInto(Workspace ws, String json) async {
    final store = await _storeFor(ws);
    if (store == null) return false;
    final oldPersonIds = store.persons.map((p) => p.id).toSet();
    final oldLoanIds = store.loans.map((l) => l.id).toSet();
    // Validate first: a bad backup must not trigger a snapshot.
    final probe = QardStore(
      persons: [],
      loans: [],
      storageKey: QardStore.keyForWorkspace(ws.id),
    );
    if (!probe.importJson(json)) return false;
    await _createBackupFor(
      ws,
      label: '${t('Before restore', 'ফিরিয়ে আনার আগে')} — ${stampLabel(DateTime.now())}',
    );
    final previousTitles = store.historyTitles;
    if (!store.importJson(json)) return false;
    // History titles live on the workspace doc, which only the
    // admin may write: a member's restore keeps the workspace's
    // existing titles instead of the backup's.
    if (!_isAdminOf(ws)) store.historyTitles = previousTitles;
    _recordActivityOn(
      store,
      ws,
      action: 'restored backup',
      personId: '',
      amountTaka: 0,
    );
    await store.save();
    if (_workspace?.id == ws.id && mounted) {
      setState(() => _store = store);
    }
    await SyncService.pushAll(ws.id, store, includePrivate: _isAdminOf(ws));
    if (_isAdminOf(ws)) {
      unawaited(
        _workspaceService
            .saveHistoryTitles(
              workspaceId: ws.id,
              historyTitles: store.historyTitles,
            )
            .catchError((_) {}),
      );
      if (_workspace?.id == ws.id && mounted) {
        final updated = ws.copyWith(historyTitles: store.historyTitles);
        setState(() {
          _workspace = updated;
          _workspaces = [
            for (final w in _workspaces) w.id == ws.id ? updated : w,
          ];
        });
      }
      final newPersonIds = store.persons.map((p) => p.id).toSet();
      final newLoanIds = store.loans.map((l) => l.id).toSet();
      for (final id in oldLoanIds.difference(newLoanIds)) {
        await SyncService.deleteLoan(ws.id, id);
      }
      for (final id in oldPersonIds.difference(newPersonIds)) {
        await SyncService.deletePerson(ws.id, id);
      }
    }
    return true;
  }

  Future<bool> _importBackup(String json) async {
    final ws = _workspace;
    if (ws == null) return false;
    return _restoreInto(ws, json);
  }

  void _openSettings() {
    final store = _store;
    final profile = _profile;
    final ws = _workspace;
    final user = _user;
    if (store == null || profile == null || ws == null || user == null) {
      return;
    }
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(t('Settings', 'সেটিংস'))),
          body: SettingsScreen(
            themeMode: _themeMode,
            onThemeChanged: _setTheme,
            profile: profile,
            onOpenProfile: _openProfile,
            workspaces: _workspaces,
            currentWorkspace: ws,
            currentUid: user.uid,
            onSwitchWorkspace: (next) {
              _navigatorKey.currentState?.popUntil((route) => route.isFirst);
              _openWorkspace(next);
            },
            onOpenGroup: _openGroup,
            onCreatePersonal: () => _createPersonal(null, false),
            onCreateGroup: _showCreateGroupDialog,
            onJoinGroup: _showJoinGroupDialog,
            store: store,
            onRestoreFile: _importBackup,
            onListBackups: () => _listBackupsFor(ws),
            onCreateBackup: () => _createBackupFor(ws),
            onRestoreBackup: (b) => _restoreBackupFor(ws, b),
            onDeleteBackup: (b) => _deleteBackupFor(ws, b),
            onOpenPrinciples: _openPrinciples,
            onSignOut: _signOut,
          ),
        ),
      ),
    );
  }

  void _openGroup(Workspace ws) {
    final user = _user;
    if (user == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(
              ws.isPersonal ? t('My account', 'আমার হিসাব') : ws.name,
            ),
          ),
          body: GroupDetailScreen(
            workspace: ws,
            currentUid: user.uid,
            isCurrent: ws.id == _workspace?.id,
            onSwitch: () {
              _navigatorKey.currentState?.popUntil((route) => route.isFirst);
              _openWorkspace(ws);
            },
            onRename: (name) => _renameGroup(ws, name),
            onRegenerateKey: () => _regenerateKey(ws),
            onRemoveMember: (uid) => _removeMemberFrom(ws, uid),
            onLeave: () => _leaveGroup(ws),
            onDelete: () => _deleteGroup(ws),
            onListBackups: () => _listBackupsFor(ws),
            onCreateBackup: () => _createBackupFor(ws),
            onRestoreBackup: (b) => _restoreBackupFor(ws, b),
            onDeleteBackup: (b) => _deleteBackupFor(ws, b),
          ),
        ),
      ),
    );
  }

  Future<void> _showCreateGroupDialog() async {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Create a group', 'নতুন দল তৈরি করুন')),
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
            child: Text(t('Create group', 'দল তৈরি করুন')),
          ),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    final key = await _createGroup(name.trim(), null, false);
    if (key != null && mounted) {
      final ctx = _navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'Group created. Invite key: $key',
                'দল তৈরি হয়েছে। যোগদানের চাবি: $key',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _showJoinGroupDialog() async {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    final controller = TextEditingController();
    final key = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t('Join with a key', 'চাবি দিয়ে যোগ দিন')),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: t('Invite key', 'যোগদানের চাবি'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(t('Cancel', 'বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(t('Join', 'যোগ দিন')),
          ),
        ],
      ),
    );
    if (key == null || key.trim().isEmpty) return;
    final ok = await _joinGroup(key.trim());
    if (!ok && mounted) {
      final ctx = _navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'That key did not work — check it and try again',
                'চাবিটি কাজ করেনি — যাচাই করে আবার চেষ্টা করুন',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _addBorrower() async {
    final store = _store;
    final navContext = _navigatorKey.currentContext;
    if (store == null || navContext == null) return;
    final person = await showBorrowerDialog(
      navContext,
      null,
      isAdmin: _isAdmin,
    );
    if (!mounted || !navContext.mounted) return;
    if (person != null) await _savePerson(person, isNew: true);
  }

  Future<void> _addLoan() async {
    final store = _store;
    final navContext = _navigatorKey.currentContext;
    if (store == null || navContext == null) return;
    final borrowers = store.persons
        .where((p) => p.isBorrower)
        .toList(growable: false);
    final person = await showModalBottomSheet<Person>(
      context: navContext,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHeader(title: t('Loan for whom?', 'কার জন্য ঋণ?')),
            Flexible(
              child: borrowers.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(t('Add a borrower first', 'আগে একজন ঋণগ্রহীতা যোগ করুন')),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: borrowers.length,
                      itemBuilder: (context, i) {
                        final p = borrowers[i];
                        return ListTile(
                          leading: PersonAvatar(p.name),
                          title: Text(p.name),
                          subtitle: Text(p.ordinalLabel),
                          onTap: () => Navigator.pop(context, p),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || !navContext.mounted) return;
    if (person != null) {
      final count = store.loans
          .where((l) => l.personId == person.id && l.kind == 'borrow')
          .length;
      final loan = await showLoanDialog(
        navContext,
        person.id,
        null,
        ordinal: loanOrdinal(count + 1),
      );
      if (!mounted || !navContext.mounted) return;
      if (loan != null) await _saveLoan(person, loan);
    }
  }

  Future<void> _addLender() async {
    final store = _store;
    final navContext = _navigatorKey.currentContext;
    if (store == null || navContext == null) return;
    final person = await showBorrowerDialog(
      navContext,
      null,
      isAdmin: _isAdmin,
      forLender: true,
    );
    if (!mounted || !navContext.mounted) return;
    if (person != null) await _savePerson(person, isNew: true);
  }

  /// Lenders-tab twin of [_addLoan]: pick a lender, then record
  /// funds they gave (kind 'lend').
  Future<void> _addFund() async {
    final store = _store;
    final navContext = _navigatorKey.currentContext;
    if (store == null || navContext == null) return;
    final lenders = store.persons
        .where((p) => p.isLender)
        .toList(growable: false);
    final person = await showModalBottomSheet<Person>(
      context: navContext,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHeader(title: t('Fund from whom?', 'কার কাছ থেকে তহবিল?')),
            Flexible(
              child: lenders.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(t('Add a lender first', 'আগে একজন ঋণদাতা যোগ করুন')),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: lenders.length,
                      itemBuilder: (context, i) {
                        final p = lenders[i];
                        return ListTile(
                          leading: PersonAvatar(p.name),
                          title: Text(p.name),
                          subtitle: Text(p.ordinalLabel),
                          onTap: () => Navigator.pop(context, p),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
    if (!mounted || !navContext.mounted) return;
    if (person != null) {
      final count = store.loans
          .where((l) => l.personId == person.id && l.kind == 'lend')
          .length;
      final loan = await showLoanDialog(
        navContext,
        person.id,
        null,
        kind: 'lend',
        ordinal: loanOrdinal(count + 1),
      );
      if (!mounted || !navContext.mounted) return;
      if (loan != null) await _saveLoan(person, loan);
    }
  }

  /// The centre + dial follows the tab (v1.0.2): Borrowers offers
  /// giving a loan and adding a borrower; Lenders offers adding
  /// funds and adding a lender; Home and History offer all four.
  List<QardDialAction> _dialActions() {
    final giveLoan = QardDialAction(
      icon: Icons.add_circle_outline,
      label: t('Give loan', 'ঋণ দিন'),
      onTap: _addLoan,
    );
    final newBorrower = QardDialAction(
      icon: Icons.person_add_outlined,
      label: t('New borrower', 'নতুন ঋণ গ্রহণকারী'),
      onTap: _addBorrower,
    );
    final addFund = QardDialAction(
      icon: Icons.account_balance_wallet_outlined,
      label: t('Add fund', 'তহবিল যোগ করুন'),
      onTap: _addFund,
    );
    final newLender = QardDialAction(
      icon: Icons.person_add_alt_1_outlined,
      label: t('New lender', 'নতুন ঋণদাতা'),
      onTap: _addLender,
    );
    switch (_tab) {
      case 1:
        return [giveLoan, newBorrower];
      case 2:
        return [addFund, newLender];
      default:
        return [giveLoan, newBorrower, addFund, newLender];
    }
  }

  // ---- Build ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) => MaterialApp(
        title: t('Qard Hasanah', 'কর্যে হাসানা'),
        navigatorKey: _navigatorKey,
        theme: QardTheme.light(),
        darkTheme: QardTheme.dark(),
        themeMode: _themeMode,
        locale: Locale(lang),
        supportedLocales: const [Locale('en'), Locale('bn')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(builder: (context) => _home(context)),
      ),
    );
  }

  Widget _home(BuildContext context) {
    if (_booting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // No Firebase and no injected auth (tests): login is impossible,
    // and no data may show without it.
    if (_user == null) {
      if (widget.auth == null && !SyncService.available) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                t(
                  'No internet connection.\nSign-in needs a '
                      'connection — please try again.',
                  'ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না।\nসাইন ইন করতে সংযোগ দরকার — আবার চেষ্টা করুন।',
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      }
      return LoginScreen(auth: _auth);
    }
    final ws = _workspace;
    final store = _store;
    if (ws == null || store == null) {
      return WorkspaceSetupScreen(
        memberName: _actorName,
        legacyAvailable: _legacyAvailable,
        onCreatePersonal: _createPersonal,
        onCreateGroup: _createGroup,
        onJoin: _joinGroup,
        onSignOut: _signOut,
      );
    }
    return _shell(context, ws, store);
  }

  Widget _shell(BuildContext context, Workspace ws, QardStore store) {
    return Scaffold(
      // HisabBoi top bar: logo + name, workspace pill (dropdown),
      // activity bell, settings gear (Round 3 replaced the avatar;
      // the profile now lives inside settings).
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            QardLogo(size: 34),
            SizedBox(width: 9),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('কর্যে হাসানা'),
              ),
            ),
          ],
        ),
        actions: [
          _workspacePill(context, ws),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: t('Activity', 'কার্যকলাপ'),
            onPressed: _openActivity,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: t('Settings', 'সেটিংস'),
              onPressed: _openSettings,
            ),
          ),
        ],
      ),
      body: _body(store),
      floatingActionButton: QardSpeedDial(actions: _dialActions()),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            _navItem(0, Icons.home_outlined, Icons.home, t('Home', 'হোম')),
            _navItem(1, Icons.people_outlined, Icons.people, t('Borrowers', 'ঋণগ্রহীতা')),
            const SizedBox(width: 72),
            _navItem(2, Icons.handshake_outlined, Icons.handshake, t('Lenders', 'ঋণদাতা')),
            _navItem(3, Icons.history_outlined, Icons.history, t('History', 'ইতিহাস')),
          ],
        ),
      ),
    );
  }

  Widget _navItem(
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final scheme = Theme.of(_navigatorKey.currentContext!).colorScheme;
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? scheme.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(
                  selected ? selectedIcon : icon,
                  size: 24,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface.withAlpha(179),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? scheme.onSurface
                      : scheme.onSurface.withAlpha(179),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Workspace pill: current space name; tap switches workspace
  /// (or opens settings when there is only one).
  Widget _workspacePill(BuildContext context, Workspace ws) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: scheme.outlineVariant.withAlpha(140)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => _showWorkspaceSwitcher(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  ws.isPersonal ? Icons.person_outline : Icons.group_outlined,
                  size: 15,
                  color: scheme.primary,
                ),
                const SizedBox(width: 5),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 84),
                  child: Text(
                    ws.isPersonal ? t('My account', 'আমার হিসাব') : ws.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.arrow_drop_down,
                  size: 16,
                  color: scheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showWorkspaceSwitcher(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SheetHeader(title: t('Switch group', 'দল বদলান')),
            for (final ws in _workspaces)
              ListTile(
                leading: Icon(
                  ws.isPersonal ? Icons.person_outline : Icons.group_outlined,
                ),
                title: Text(
                  ws.isPersonal ? t('My account', 'আমার হিসাব') : ws.name,
                ),
                subtitle: Text(workspaceSubtitle(ws, _user?.uid ?? '')),
                trailing: ws.id == _workspace?.id
                    ? const Icon(Icons.check, color: QardColors.emerald)
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  if (ws.id != _workspace?.id) _openWorkspace(ws);
                },
              ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text(t('Manage groups', 'দল পরিচালনা')),
              onTap: () {
                Navigator.pop(sheetContext);
                _openSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(QardStore store) {
    switch (_tab) {
      case 1:
        return BorrowersScreen(
          persons: store.persons,
          loans: store.loans,
          onOpenPerson: _openBorrower,
          onAddBorrower: _addBorrower,
        );
      case 2:
        return LendersScreen(
          persons: store.persons,
          loans: store.loans,
          onOpenPerson: _openLender,
          onAddLender: _addLender,
        );
      case 3:
        return HistoryScreen(
          persons: store.persons,
          loans: store.loans,
          historyTitles: store.historyTitles,
        );
      case 0:
      default:
        return Column(
          children: [
            if (!_onboarded)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: OnboardingScreen(onDismiss: _dismissOnboarding),
              ),
            Expanded(
              child: HomeScreen(
                persons: store.persons,
                loans: store.loans,
                memberName: _actorName,
                onOpenPerson: _openBorrower,
                onOpenPrinciples: _openPrinciples,
              ),
            ),
          ],
        );
    }
  }
}
