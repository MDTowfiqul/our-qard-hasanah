// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'screens/activity_screen.dart';
import 'screens/borrower_detail_screen.dart';
import 'screens/borrowers_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/lenders_screen.dart';
import 'screens/loan_form.dart';
import 'screens/onboarding_screen.dart';
import 'screens/principles_screen.dart';
import 'screens/settings_screen.dart';
import 'seed.dart';
import 'store.dart';
import 'sync/activity.dart';
import 'sync/sync_service.dart';
import 'sync/workspace.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Never throws: if Firebase is unavailable the app works offline
  // on its local store (see SyncService.init).
  await SyncService.init();
  runApp(const QardHasanahApp());
}

/// কর্যে হাসানা / Qard Hasanah — interest-free loan tracker.
/// Phase 1: local-first, offline, SharedPreferences JSON storage.
class QardHasanahApp extends StatefulWidget {
  const QardHasanahApp({super.key});

  @override
  State<QardHasanahApp> createState() => _QardHasanahAppState();
}

class _QardHasanahAppState extends State<QardHasanahApp> {
  // The State's own context sits above MaterialApp, so it has no
  // Navigator ancestor. All pushes/dialogs go through this key instead;
  // using Navigator.of(context) here crashes on a real phone too.
  final _navigatorKey = GlobalKey<NavigatorState>();

  QardStore? _store;
  bool _loading = true;
  int _tab = 0;
  ThemeMode _themeMode = ThemeMode.system;
  bool _onboarded = false;
  Workspace? _workspace;
  final _subscriptions = <StreamSubscription>[];

  @override
  void initState() {
    super.initState();
    // A push received while the app is open opens the Activity tab.
    SyncService.onPushReceived = () {
      if (mounted) setState(() => _tab = 4);
    };
    _load();
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final store = await QardStore.load();
    if (store.persons.isEmpty) {
      store.persons = seedPersons();
      store.loans = seedLoans();
      await store.save();
    }
    final prefs = await SharedPreferences.getInstance();
    final theme = prefs.getString('qard-hasanah-theme');
    final onboarded = prefs.getBool('qard-hasanah-onboarded') ?? false;
    // Restore the joined workspace so queued writes go to it.
    final wsRaw = prefs.getString('qard-hasanah-workspace');
    Workspace? workspace;
    if (wsRaw != null) {
      try {
        workspace = Workspace.fromJson(jsonDecode(wsRaw) as Map<String, dynamic>);
        SyncService.setWorkspace(workspace.id);
      } catch (_) {
        // Corrupt saved workspace: stay local-only.
      }
    }
    // Restore who is using this device (Task 22 roles).
    final memberName = prefs.getString('qard-hasanah-member-name');
    if (memberName != null && memberName.isNotEmpty) {
      SyncService.setMemberName(memberName);
    }
    if (mounted) {
      setState(() {
        _store = store;
        _workspace = workspace;
        _themeMode = switch (theme) {
          'light' => ThemeMode.light,
          'dark' => ThemeMode.dark,
          _ => ThemeMode.system,
        };
        _onboarded = onboarded;
        _loading = false;
      });
    }
    // Join the live sync streams for the restored workspace.
    if (workspace != null) _subscribeSync(workspace);
  }

  /// Subscribe to the workspace's live Firestore streams (Task 23).
  /// Remote changes merge into the local store: persons take the
  /// strictly-newer copy, loans use last-write-wins ([resolveConflict])
  /// with the losing local edit recorded in the activity feed, and
  /// activity events merge by ID. Nothing here recomputes stored
  /// per-person totals.
  void _subscribeSync(Workspace workspace) {
    final store = _store;
    if (store == null || !SyncService.available) return;
    final wsId = workspace.id;
    // Push anything queued while offline first.
    SyncService.flushQueue();
    _subscriptions.add(SyncService.personsStream(wsId).listen((remote) async {
      var changed = false;
      for (final rp in remote) {
        final i = store.persons.indexWhere((p) => p.id == rp.id);
        if (i < 0) {
          store.upsertPerson(rp);
          changed = true;
        } else if (rp.created > store.persons[i].created) {
          store.upsertPerson(rp);
          changed = true;
        }
      }
      if (changed) await _refresh();
    }));
    _subscriptions.add(SyncService.loansStream(wsId).listen((remote) async {
      var changed = false;
      for (final rl in remote) {
        final i = store.loans.indexWhere((l) => l.id == rl.id);
        if (i < 0) {
          store.upsertLoan(rl);
          changed = true;
        } else {
          final local = store.loans[i];
          final winner = resolveConflict(local, rl);
          final differs = rl.amountTaka != local.amountTaka ||
              rl.note != local.note ||
              rl.date != local.date ||
              rl.promisedDate != local.promisedDate ||
              rl.actualRepaymentDate != local.actualRepaymentDate ||
              rl.ordinal != local.ordinal;
          if (winner == rl && differs) {
            // Remote won: the local edit is not silently dropped.
            store.appendActivity(ActivityEvent(
              id: 'e-sync-${local.id}-${DateTime.now().millisecondsSinceEpoch}',
              actorName: 'Sync',
              action: 'edited loan',
              personId: local.personId,
              amountTaka: local.amountTaka,
              at: DateTime.now(),
            ));
            store.upsertLoan(rl);
            changed = true;
          }
        }
      }
      if (changed) await _refresh();
    }));
    _subscriptions.add(SyncService.activityStream(wsId).listen((remote) async {
      var changed = false;
      for (final re in remote) {
        if (!store.activity.any((e) => e.id == re.id)) {
          store.appendActivity(re);
          changed = true;
        }
      }
      if (changed) await _refresh();
    }));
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
    await prefs.setString(
      'qard-hasanah-theme',
      switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
    if (mounted) setState(() => _themeMode = mode);
  }

  Future<void> _dismissOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('qard-hasanah-onboarded', true);
    if (mounted) setState(() => _onboarded = true);
  }

  void _openBorrower(Person person) {
    final store = _store;
    if (store == null) return;
    // No workspace yet (local-only): deleting is allowed, as in
    // Phase 1. In a workspace only the admin can delete (Task 22).
    final canDelete = _workspace?.canDelete(SyncService.currentMemberName) ?? true;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => BorrowerDetailScreen(
          person: person,
          loans: store.loans,
          canDelete: canDelete,
          onSaveLoan: (loan) async {
            final isNew = !store.loans.any((l) => l.id == loan.id);
            store.upsertLoan(loan);
            store.appendActivity(ActivityEvent(
              id: 'e-${loan.id}-${DateTime.now().millisecondsSinceEpoch}',
              actorName: 'You',
              action: isNew
                  ? 'added loan'
                  : (loan.isRepaid ? 'recorded repayment' : 'edited loan'),
              personId: person.id,
              amountTaka: loan.amountTaka,
              at: DateTime.now(),
              personLabel: person.ordinalLabel,
            ));
            await _refresh();
            await SyncService.queueLoan(loan);
          },
          onDeleteLoan: (loan) {
            store.deleteLoan(loan.id);
            _refresh();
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
          onSaveLoan: (loan) async {
            final isNew = !store.loans.any((l) => l.id == loan.id);
            store.upsertLoan(loan);
            store.appendActivity(ActivityEvent(
              id: 'e-${loan.id}-${DateTime.now().millisecondsSinceEpoch}',
              actorName: 'You',
              action: isNew
                  ? 'added loan'
                  : (loan.isRepaid ? 'recorded repayment' : 'edited loan'),
              personId: person.id,
              amountTaka: loan.amountTaka,
              at: DateTime.now(),
              personLabel: person.ordinalLabel,
            ));
            await _refresh();
            await SyncService.queueLoan(loan);
          },
        ),
      ),
    );
  }

  void _openPrinciples() {
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: QardColors.teal,
            foregroundColor: Colors.white,
            title: const Text('আমাদের মূলনীতি'),
          ),
          body: const PrinciplesScreen(),
        ),
      ),
    );
  }

  Future<void> _showAddChoice() async {
    final store = _store;
    final navContext = _navigatorKey.currentContext;
    if (store == null || navContext == null) return;
    final choice = await showDialog<String>(
      context: navContext,
      builder: (context) => SimpleDialog(
        title: const Text('যোগ করুন'),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'borrower'),
            child: const Text('নতুন ঋণ গ্রহণকারী'),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, 'loan'),
            child: const Text('ঋণ যোগ করুন'),
          ),
        ],
      ),
    );
    if (!mounted || !navContext.mounted) return;
    if (choice == 'borrower') {
      final person = await showBorrowerDialog(navContext, null);
      if (!mounted || !navContext.mounted) return;
      if (person != null) {
        store.upsertPerson(person);
        store.appendActivity(ActivityEvent(
          id: 'e-${person.id}-${DateTime.now().millisecondsSinceEpoch}',
          actorName: 'You',
          action: 'added borrower',
          personId: person.id,
          amountTaka: 0,
          at: DateTime.now(),
          personLabel: person.name,
        ));
        await _refresh();
        await SyncService.queuePerson(person);
      }
    } else if (choice == 'loan') {
      final borrowers =
          store.persons.where((p) => p.isBorrower).toList(growable: false);
      final person = await showDialog<Person>(
        context: navContext,
        builder: (context) => SimpleDialog(
          title: const Text('কার জন্য ঋণ?'),
          children: [
            for (final p in borrowers)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, p),
                child: Text(p.name),
              ),
          ],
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
        if (loan != null) {
          store.upsertLoan(loan);
          store.appendActivity(ActivityEvent(
            id: 'e-${loan.id}-${DateTime.now().millisecondsSinceEpoch}',
            actorName: 'You',
            action: 'added loan',
            personId: person.id,
            amountTaka: loan.amountTaka,
            at: DateTime.now(),
            personLabel: person.ordinalLabel,
          ));
          await _refresh();
          await SyncService.queueLoan(loan);
        }
      }
    }
  }

  Widget _navButton(int index, IconData icon, String label) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: selected ? QardColors.teal : Colors.grey,
              ),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: selected ? QardColors.teal : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'কর্যে হাসানা',
      navigatorKey: _navigatorKey,
      theme: QardTheme.light(),
      darkTheme: QardTheme.dark(),
      themeMode: _themeMode,
      home: Scaffold(
        backgroundColor: QardColors.cream,
        appBar: AppBar(
          backgroundColor: QardColors.teal,
          foregroundColor: Colors.white,
          title: const Text('কর্যে হাসানা'),
        ),
        body: _loading || _store == null
            ? const Center(child: CircularProgressIndicator())
            : _body(_store!),
        bottomNavigationBar: _loading || _store == null
            ? null
            : Container(
                color: Theme.of(context).cardColor,
                child: SafeArea(
                  child: Row(
                    children: [
                      _navButton(0, Icons.home, 'হোম'),
                      _navButton(1, Icons.people, 'ঋণ গ্রহণকারী'),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: InkWell(
                            onTap: _showAddChoice,
                            child: const CircleAvatar(
                              radius: 26,
                              backgroundColor: QardColors.orange,
                              child: Icon(Icons.add,
                                  color: Colors.white, size: 30),
                            ),
                          ),
                        ),
                      ),
                      _navButton(2, Icons.handshake, 'ঋণ প্রদানকারী'),
                      _navButton(3, Icons.history, 'লেনদেনের ইতিহাস'),
                      _navButton(4, Icons.notifications, 'Activity'),
                      _navButton(5, Icons.settings, 'সেটিংস'),
                    ],
                  ),
                ),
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
        );
      case 2:
        return LendersScreen(
          persons: store.persons,
          loans: store.loans,
          onOpenPerson: _openLender,
        );
      case 3:
        return HistoryScreen(persons: store.persons, loans: store.loans);
      case 4:
        return ActivityScreen(events: _activityEvents(store));
      case 5:
        return SettingsScreen(
          onThemeChanged: _setTheme,
          store: store,
          themeMode: _themeMode,
          onOpenPrinciples: _openPrinciples,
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
                onOpenPerson: _openBorrower,
                onOpenPrinciples: _openPrinciples,
              ),
            ),
          ],
        );
    }
  }
}
