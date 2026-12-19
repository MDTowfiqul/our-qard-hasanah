import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/models.dart';
import 'package:qard_hasanah/i18n.dart';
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

  test('history titles round-trip through export and import', () async {
    SharedPreferences.setMockInitialValues({});
    final s = await QardStore.load();
    s.historyTitles = ['করযে হাসানা সংগঠনের যাত্রা শুরু', '১ম ব্যক্তিকে ২৫০০ টাকা ঋণ প্রদান'];
    final json = s.exportJson();
    expect(json, contains('historyTitles'));
    final s2 = QardStore(persons: [], loans: []);
    expect(s2.importJson(json), isTrue);
    expect(s2.historyTitles, s.historyTitles);
    await s.save();
    expect((await QardStore.load()).historyTitles, s.historyTitles);
  });

  test('old backups without historyTitles import as empty history', () async {
    SharedPreferences.setMockInitialValues({});
    final s = QardStore(persons: [], loans: []);
    expect(
      s.importJson('{"version":1,"persons":[],"loans":[],"activity":[]}'),
      isTrue,
    );
    expect(s.historyTitles, isEmpty);
    expect(s.exportJson(), isNot(contains('historyTitles')));
  });

  test('bnDigits converts Latin digits to Bengali digits', () {
    expect(bnDigits(2500), '২৫০০');
    expect(bnDigits(0), '০');
    expect(bnDigits('2026'), '২০২৬');
  });
}
