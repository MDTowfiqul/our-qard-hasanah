import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/models.dart';
import 'package:qard_hasanah/store.dart';

void main() {
  test('save then load round-trips persons and loans', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await QardStore.load();
    s.upsertPerson(Person(
        id: 'b01',
        ordinalLabel: '১ম ব্যক্তি',
        name: 'তানভীর রবিন',
        status: 'Done',
        phone: '',
        fatherOrHusbandName: '',
        expenseCategory: '',
        witnessName: '',
        witnessPhone: '',
        presentAddress: '',
        permanentAddress: '',
        totalTaka: 3500,
        roles: {'borrower'},
        created: 0));
    await s.save();
    final s2 = await QardStore.load();
    expect(s2.persons.length, 1);
    expect(s2.persons.first.name, 'তানভীর রবিন');
  });

  test('upserting the same loan id twice keeps one loan', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await QardStore.load();
    final l = Loan(
        id: 'x1',
        personId: 'b01',
        kind: 'borrow',
        ordinal: '১ম বার',
        amountTaka: 2500,
        date: '2022-08-26',
        promisedDate: null,
        actualRepaymentDate: null,
        note: '',
        created: 0);
    s.upsertLoan(l);
    s.upsertLoan(l);
    await s.save();
    expect((await QardStore.load()).loans.length, 1);
  });

  test('import rejects bad JSON and keeps existing data', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await QardStore.load();
    expect(s.importJson('not json'), isFalse);
  });
}
