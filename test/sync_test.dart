import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/models.dart';
import 'package:qard_hasanah/seed.dart';
import 'package:qard_hasanah/store.dart';
import 'package:qard_hasanah/sync/activity.dart';
import 'package:qard_hasanah/sync/sync_service.dart';
import 'package:qard_hasanah/sync/workspace.dart';

void main() {
  test('activity describes who did what, in Taka', () {
    final e = ActivityEvent(
        id: 'e1',
        actorName: 'Towfiqul',
        action: 'added loan',
        personId: 'b01',
        amountTaka: 2500,
        at: DateTime(2026, 12, 9));
    expect(e.describe(), contains('Towfiqul'));
    expect(e.describe(), contains('৳2,500'));
    expect(e.describe().contains('\$'), isFalse);
  });

  test('activityFromLoans derives one event per loan', () {
    final loans = [
      Loan(
          id: 'l1',
          personId: 'b01',
          kind: 'borrow',
          ordinal: '১ম বার',
          amountTaka: 2500,
          date: '2022-08-26',
          promisedDate: null,
          actualRepaymentDate: null,
          note: '',
          created: 0),
    ];
    final events = activityFromLoans(loans);
    expect(events.length, 1);
    expect(events.first.amountTaka, 2500);
    expect(events.first.describe(), contains('৳2,500'));
  });

  test('activity round-trips through the store and caps at 200', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await QardStore.load();
    for (var i = 0; i < 205; i++) {
      s.appendActivity(ActivityEvent(
          id: 'e$i',
          actorName: 'You',
          action: 'added loan',
          personId: 'b01',
          amountTaka: 100,
          at: DateTime(2026, 12, 9)));
    }
    expect(s.activity.length, 200);
    expect(s.activity.first.id, 'e5');
    await s.save();
    final s2 = await QardStore.load();
    expect(s2.activity.length, 200);
    expect(s2.activity.first.id, 'e5');
  });

  test('access key is 6 unambiguous characters', () {
    final key = generateAccessKey();
    expect(key.length, 6);
    expect(key.contains(RegExp(r'[0O1I]')), isFalse);
    expect(key, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
  });

  test('joining with a wrong key returns null', () async {
    expect(await joinWorkspace('WRONG!'), isNull);
  });

  test('joining with a well-formed key returns null until Task 19', () async {
    // No Firestore lookup yet — the stub cannot find any workspace.
    expect(await joinWorkspace('ABCDEF'), isNull);
  });

  test('workspace round-trips through JSON', () {
    final w = Workspace(
        id: 'w1',
        name: 'কর্যে হাসানা',
        accessKey: 'ABCDEF',
        memberNames: ['Towfiqul', 'Tamim']);
    final back = Workspace.fromJson(w.toJson());
    expect(back.id, 'w1');
    expect(back.accessKey, 'ABCDEF');
    expect(back.memberNames, ['Towfiqul', 'Tamim']);
  });

  test('sync service is initialised only when Firebase config is present',
      () async {
    // With the config compiled in, SyncService.init() completes.
    // In tests there is no Firebase platform plugin, so the service
    // reports unavailable — but init itself must complete normally
    // and the app must keep working offline.
    await SyncService.init();
    expect(SyncService.configPresent, isTrue);
  });

  test('sync service options match the verified Firebase project', () {
    expect(SyncService.firebaseOptions.projectId, 'qard-hasanah-a43c7');
    expect(SyncService.firebaseOptions.appId,
        '1:459340972317:android:01ddf6d85e26ff656261f4');
    expect(SyncService.firebaseOptions.messagingSenderId, '459340972317');
  });

  test('streams are empty and pushes are no-ops when Firebase is unavailable',
      () async {
    await SyncService.init();
    expect(SyncService.available, isFalse);
    expect(await SyncService.personsStream('w1').first, isEmpty);
    expect(await SyncService.loansStream('w1').first, isEmpty);
    expect(await SyncService.activityStream('w1').first, isEmpty);
    // Must complete normally, not throw.
    await SyncService.pushPerson('w1', seedPersons().first);
    await SyncService.pushLoan('w1', seedLoans().first);
    expect(await SyncService.findWorkspaceByKey('ABCDEF'), isNull);
  });

  test('flushing the same queued loan twice writes it once', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await QardStore.load();
    expect(s.loans.where((x) => x.id == 'q1').length, 0);
    final l = Loan(
        id: 'q1',
        personId: 'b01',
        kind: 'borrow',
        ordinal: '১ম বার',
        amountTaka: 2500,
        date: '2022-08-26',
        promisedDate: null,
        actualRepaymentDate: null,
        note: '',
        created: 0);
    await SyncService.queueLoan(l);
    await SyncService.queueLoan(l);
    await SyncService.flushQueue();
    expect((await QardStore.load()).loans.where((x) => x.id == 'q1').length,
        1);
  });

  test('offline queue survives a flush while Firebase is unavailable',
      () async {
    SharedPreferences.setMockInitialValues({});
    SyncService.setWorkspace('w-test');
    final l = Loan(
        id: 'q9',
        personId: 'b01',
        kind: 'borrow',
        ordinal: '১ম বার',
        amountTaka: 2500,
        date: '2022-08-26',
        promisedDate: null,
        actualRepaymentDate: null,
        note: '',
        created: 0);
    await SyncService.queueLoan(l);
    await SyncService.flushQueue();
    // Still queued: the next flush (when online) must retry it.
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(SyncService.queueKey);
    expect(raw, isNotNull);
    expect(raw, contains('q9'));
    expect((await QardStore.load()).loans.where((x) => x.id == 'q9').length,
        1);
    SyncService.setWorkspace(null);
  });

  test('last write wins on the same loan id', () {
    final older = Loan(
        id: 'q1',
        personId: 'b01',
        kind: 'borrow',
        ordinal: '১ম বার',
        amountTaka: 2500,
        date: '2022-08-26',
        promisedDate: null,
        actualRepaymentDate: null,
        note: 'first',
        created: 1000);
    final newer = Loan(
        id: 'q1',
        personId: 'b01',
        kind: 'borrow',
        ordinal: '১ম বার',
        amountTaka: 3000,
        date: '2022-08-26',
        promisedDate: null,
        actualRepaymentDate: null,
        note: 'second',
        created: 2000);
    expect(resolveConflict(older, newer).amountTaka, 3000);
    expect(resolveConflict(newer, older).amountTaka, 3000);
  });

  test('a new loan in the workspace creates a push payload with actor and amount',
      () {
    final payload = pushPayloadFor(ActivityEvent(
        id: 'e1',
        actorName: 'Tamim',
        action: 'added loan',
        personId: 'b01',
        amountTaka: 2500,
        at: DateTime(2026, 12, 9)));
    expect(payload['title'], contains('Tamim'));
    expect(payload['body'], contains('৳2,500'));
  });

  test('members can add but cannot delete by default', () {
    final w = Workspace(
        id: 'w1',
        name: 'Qard Hasanah',
        accessKey: 'ABC123',
        memberNames: ['Towfiqul', 'Tamim']);
    expect(w.canAdd('Tamim'), isTrue);
    expect(w.canDelete('Tamim'), isFalse);
  });

  test('the workspace creator (first member) can delete', () {
    final w = Workspace(
        id: 'w1',
        name: 'Qard Hasanah',
        accessKey: 'ABC123',
        memberNames: ['Towfiqul', 'Tamim', 'Zahidul Islam', 'Nadim']);
    expect(w.canDelete('Towfiqul'), isTrue);
    expect(w.canAdd('Towfiqul'), isTrue);
    expect(w.canDelete('Nadim'), isFalse);
    expect(w.canAdd('Ainon'), isFalse);
  });
}
