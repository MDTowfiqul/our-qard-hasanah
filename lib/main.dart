// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth/auth_service.dart';
import 'auth/profile.dart';
import 'models.dart';
import 'screens/activity_screen.dart';
import 'screens/borrower_detail_screen.dart';
import 'screens/borrowers_screen.dart';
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
  const QardHasanahApp({super.key, this.auth, this.workspaces});

  /// Injectable for tests; defaults to the Firebase services.
  final AuthService? auth;
  final WorkspaceService? workspaces;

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
      (_profile?.name.isNotEmpty ?? false) ? _profile!.name : 'আপনি';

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
    final ws = _workspace;
    if (store == null) return;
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
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('আমাদের মূলনীতি')),
          body: const PrinciplesScreen(),
        ),
      ),
    );
  }

  void _openActivity() {
    final store = _store;
    if (store == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('কার্যকলাপ')),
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
          appBar: AppBar(title: const Text('আমার প্রোফাইল')),
          body: ProfileScreen(
            profile: profile,
            onSave: _saveProfile,
            onOpenSettings: _openSettings,
            onOpenPrinciples: _openPrinciples,
            onSignOut: _signOut,
          ),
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
    var applied = false;
    if (importJson != null && importJson.trim().isNotEmpty) {
      applied = store.importJson(importJson);
    } else if (importLegacy) {
      final legacy = await QardStore.loadLegacy();
      if (legacy != null) {
        store.persons = legacy.persons;
        store.loans = legacy.loans;
        store.activity = legacy.activity;
        applied = true;
        await QardStore.clearLegacy();
        if (mounted) setState(() => _legacyAvailable = false);
      }
    }
    if (applied) {
      _recordActivity(action: 'imported backup', personId: '', amountTaka: 0);
      await _refresh();
      await SyncService.pushAll(ws.id, store, includePrivate: _isAdmin);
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

  Future<void> _removeMember(String memberUid) async {
    final ws = _workspace;
    if (ws == null) return;
    await _workspaceService.removeMember(
      workspaceId: ws.id,
      memberUid: memberUid,
    );
    final updated = ws.copyWith(
      members: {
        for (final e in ws.members.entries)
          if (e.key != memberUid) e.key: e.value,
      },
    );
    if (!mounted) return;
    setState(() {
      _workspace = updated;
      _workspaces = [for (final w in _workspaces) w.id == ws.id ? updated : w];
    });
  }

  Future<void> _leaveWorkspace() async {
    final ws = _workspace;
    final user = _user;
    if (ws == null || user == null) return;
    await _workspaceService.leave(workspaceId: ws.id, uid: user.uid);
    if (!mounted) return;
    final remaining = _workspaces.where((w) => w.id != ws.id).toList();
    setState(() {
      _workspaces = remaining;
      _workspace = null;
      _store = null;
    });
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (remaining.isNotEmpty) await _openWorkspace(remaining.first);
  }

  Future<bool> _importBackup(String json) async {
    final store = _store;
    final ws = _workspace;
    if (store == null || ws == null) return false;
    final oldPersonIds = store.persons.map((p) => p.id).toSet();
    final oldLoanIds = store.loans.map((l) => l.id).toSet();
    if (!store.importJson(json)) return false;
    _recordActivity(action: 'imported backup', personId: '', amountTaka: 0);
    await _refresh();
    await SyncService.pushAll(ws.id, store, includePrivate: _isAdmin);
    // Admin import replaces: remove remote records the backup does
    // not contain, so they do not stream back.
    if (_isAdmin) {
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

  void _openSettings() {
    final store = _store;
    final profile = _profile;
    final ws = _workspace;
    if (store == null || profile == null || ws == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('সেটিংস')),
          body: SettingsScreen(
            onThemeChanged: _setTheme,
            store: store,
            themeMode: _themeMode,
            profile: profile,
            workspace: ws,
            workspaces: _workspaces,
            onSwitchWorkspace: (next) {
              _navigatorKey.currentState?.popUntil((route) => route.isFirst);
              _openWorkspace(next);
            },
            onCreatePersonal: () => _createPersonal(null, false),
            onCreateGroup: (name) => _createGroup(name, null, false),
            onJoinGroup: _joinGroup,
            onRemoveMember: _removeMember,
            onLeaveWorkspace: _leaveWorkspace,
            onImportBackup: _importBackup,
            onSignOut: _signOut,
            onOpenPrinciples: _openPrinciples,
          ),
        ),
      ),
    );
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
            const SheetHeader(title: 'কার জন্য ঋণ?'),
            Flexible(
              child: borrowers.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('আগে একজন ঋণগ্রহীতা যোগ করুন'),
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

  // ---- Build ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'কর্যে হাসানা',
      navigatorKey: _navigatorKey,
      theme: QardTheme.light(),
      darkTheme: QardTheme.dark(),
      themeMode: _themeMode,
      home: Builder(builder: (context) => _home(context)),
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
        return const Scaffold(
          body: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না।\n'
                'সাইন ইন করতে সংযোগ দরকার — আবার চেষ্টা করুন।',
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
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      // HisabBoi top bar: logo + name, workspace pill, activity
      // bell, avatar (opens profile). Theme toggle lives in
      // settings now — the bell took its place (360px bar).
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
            tooltip: 'কার্যকলাপ',
            onPressed: _openActivity,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Tooltip(
              message: 'আমার প্রোফাইল',
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: _openProfile,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _profile?.initial ?? '?',
                    style: TextStyle(
                      fontFamily: QardFonts.serif,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: _body(store),
      floatingActionButton: QardSpeedDial(
        actions: [
          QardDialAction(
            icon: Icons.person_add_outlined,
            label: 'নতুন ঋণ গ্রহণকারী',
            onTap: _addBorrower,
          ),
          QardDialAction(
            icon: Icons.add_circle_outline,
            label: 'ঋণ যোগ করুন',
            onTap: _addLoan,
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
            _navItem(0, Icons.home_outlined, Icons.home, 'হোম'),
            _navItem(1, Icons.people_outlined, Icons.people, 'ঋণগ্রহীতা'),
            const SizedBox(width: 72),
            _navItem(2, Icons.handshake_outlined, Icons.handshake, 'ঋণদাতা'),
            _navItem(3, Icons.history_outlined, Icons.history, 'ইতিহাস'),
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
          onTap: _workspaces.length > 1
              ? () => _showWorkspaceSwitcher(context)
              : _openSettings,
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
                    ws.isPersonal ? 'আমার হিসাব' : ws.name,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
            const SheetHeader(title: 'ওয়ার্কস্পেস বদলান'),
            for (final ws in _workspaces)
              ListTile(
                leading: Icon(
                  ws.isPersonal ? Icons.person_outline : Icons.group_outlined,
                ),
                title: Text(ws.name),
                subtitle: Text(
                  ws.isPersonal ? 'ব্যক্তিগত' : '${ws.members.length} জন সদস্য',
                ),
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
              title: const Text('ওয়ার্কস্পেস পরিচালনা'),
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
        );
      case 3:
        return HistoryScreen(persons: store.persons, loans: store.loans);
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
