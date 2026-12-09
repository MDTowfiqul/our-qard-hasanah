import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/models.dart';
import 'package:qard_hasanah/store.dart';
import 'package:qard_hasanah/sync/activity.dart';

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
}
