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
import 'widgets/qard_components.dart';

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
          appBar: AppBar(title: const Text('আমাদের মূলনীতি')),
          body: const PrinciplesScreen(),
        ),
      ),
    );
  }

  /// Settings lives as a pushed page (Expensy "More" pattern): the
  /// nav bar keeps the 5 daily destinations; settings opens from the
  /// AppBar action instead of taking a sixth tab.
  void _openSettings() {
    final store = _store;
    if (store == null) return;
    _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('সেটিংস')),
          body: SettingsScreen(
            onThemeChanged: _setTheme,
            store: store,
            themeMode: _themeMode,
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
  }

  Future<void> _addLoan() async {
    final store = _store;
    final navContext = _navigatorKey.currentContext;
    if (store == null || navContext == null) return;
    final borrowers =
        store.persons.where((p) => p.isBorrower).toList(growable: false);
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
              child: ListView.builder(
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'কর্যে হাসানা',
      navigatorKey: _navigatorKey,
      theme: QardTheme.light(),
      darkTheme: QardTheme.dark(),
      themeMode: _themeMode,
      home: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return Scaffold(
            // HisabBoi top bar: logo mark + name, workspace pill,
            // theme toggle, avatar square (opens settings).
            appBar: AppBar(
              titleSpacing: 16,
              title: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QardLogo(size: 34),
                  SizedBox(width: 9),
                  // Scale-to-fit: at 360px the workspace pill + toggle
                  // + avatar leave a narrow title slot.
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
                _workspacePill(context),
                IconButton(
                  icon: Icon(isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined),
                  tooltip: isDark ? 'লাইট থিম' : 'ডার্ক থিম',
                  onPressed: () =>
                      _setTheme(isDark ? ThemeMode.light : ThemeMode.dark),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Tooltip(
                    message: 'সেটিংস',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap:
                          _loading || _store == null ? null : _openSettings,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          SyncService.currentMemberName.isEmpty
                              ? 'ত'
                              : SyncService.currentMemberName[0],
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
            body: _loading || _store == null
                ? const Center(child: CircularProgressIndicator())
                : _body(_store!),
            floatingActionButton: _loading || _store == null
                ? null
                : QardSpeedDial(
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
            floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
            bottomNavigationBar: _loading || _store == null
                ? null
                : NavigationBar(
                    selectedIndex: _tab,
                    onDestinationSelected: (i) => setState(() => _tab = i),
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home),
                        label: 'হোম',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.people_outlined),
                        selectedIcon: Icon(Icons.people),
                        label: 'ঋণগ্রহীতা',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.handshake_outlined),
                        selectedIcon: Icon(Icons.handshake),
                        label: 'ঋণদাতা',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.history_outlined),
                        selectedIcon: Icon(Icons.history),
                        label: 'ইতিহাস',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.notifications_outlined),
                        selectedIcon: Icon(Icons.notifications),
                        label: 'কার্যকলাপ',
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }

  /// Workspace switcher pill (HisabBoi pattern). Shows sync state;
  /// tapping opens settings where the workspace is managed. The
  /// label deliberately avoids the app name (title already shows it).
  Widget _workspacePill(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final joined = _workspace != null;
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
          onTap: _loading || _store == null ? null : _openSettings,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  joined ? Icons.group_outlined : Icons.phone_android_outlined,
                  size: 15,
                  color: scheme.primary,
                ),
                const SizedBox(width: 5),
                Text(
                  joined ? 'ওয়ার্কস্পেস' : 'লোকাল',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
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
      case 4:
        return ActivityScreen(events: _activityEvents(store));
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
                memberName: SyncService.currentMemberName,
                onOpenPerson: _openBorrower,
                onOpenPrinciples: _openPrinciples,
              ),
            ),
          ],
        );
    }
  }
}
