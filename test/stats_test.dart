// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter_test/flutter_test.dart';

import 'package:qard_hasanah/i18n.dart';
import 'package:qard_hasanah/models.dart';
import 'package:qard_hasanah/stats.dart';

Person _person(String id, Set<String> roles, {String status = ''}) => Person(
      id: id,
      ordinalLabel: '১ম ব্যক্তি',
      name: 'নাম $id',
      status: status,
      phone: '',
      fatherOrHusbandName: '',
      expenseCategory: '',
      witnessName: '',
      witnessPhone: '',
      presentAddress: '',
      permanentAddress: '',
      totalTaka: null,
      roles: roles,
      created: 0,
    );

Loan _loan(String id, String personId, String kind, int amount,
        {String date = '2026-01-01', String? promised, String? repaid}) =>
    Loan(
      id: id,
      personId: personId,
      kind: kind,
      ordinal: '১ম বার',
      amountTaka: amount,
      date: date,
      promisedDate: promised,
      actualRepaymentDate: repaid,
      note: '',
      created: 0,
    );

void main() {
  final today = DateTime(2026, 12, 12);

  test('homeStats computes given, repaid, outstanding from loans', () {
    final persons = [
      _person('b1', {'borrower'}),
      _person('l1', {'lender'}),
    ];
    final loans = [
      _loan('1', 'l1', 'lend', 10000),
      _loan('2', 'l1', 'lend', 1000),
      _loan('3', 'b1', 'borrow', 2500, promised: '2023-08-26'),
      _loan('4', 'b1', 'borrow', 1000, promised: '2023-08-26'),
      _loan('5', 'b1', 'borrow', 500, repaid: '2026-01-02'),
    ];
    final s = homeStats(persons, loans, today);
    expect(s.givenOut, 11000);
    // মোট পরিশোধ is computed from repaid borrow-loans, never hardcoded.
    expect(s.repaid, 500);
    expect(s.outstanding, 3500);
    expect(s.overduePeople, 1);
    expect(s.redCards, 1); // 2 overdue unpaid = 1 red
    expect(s.yellowCards, 0);
  });

  test('homeStats is all zeros with no loans', () {
    final s = homeStats(const [], const [], today);
    expect(s.givenOut, 0);
    expect(s.repaid, 0);
    expect(s.outstanding, 0);
    expect(s.overduePeople, 0);
  });

  test('borrowerSummary sums outstanding/repaid and counts overdue', () {
    final persons = [
      _person('b1', {'borrower'}),
      _person('b2', {'borrower'}),
      _person('l1', {'lender'}),
    ];
    final loans = [
      _loan('1', 'b1', 'borrow', 2000, promised: '2026-01-01'),
      _loan('2', 'b2', 'borrow', 3000, promised: '2027-01-01'),
      _loan('3', 'b2', 'borrow', 700, repaid: '2026-02-01'),
      _loan('4', 'l1', 'lend', 9999),
    ];
    final s = borrowerSummary(persons, loans, today);
    expect(s.outstanding, 5000);
    expect(s.repaid, 700);
    expect(s.overduePeople, 1);
    expect(s.borrowerCount, 2);
  });

  test('lenderSummary sums given and counts members/loans', () {
    final persons = [
      _person('l1', {'lender'}),
      _person('l2', {'borrower', 'lender'}),
      _person('b1', {'borrower'}),
    ];
    final loans = [
      _loan('1', 'l1', 'lend', 10000),
      _loan('2', 'l2', 'lend', 500),
      _loan('3', 'b1', 'borrow', 2500),
    ];
    final s = lenderSummary(persons, loans);
    expect(s.givenOut, 10500);
    expect(s.memberCount, 2);
    expect(s.loanCount, 2);
  });

  test('greetingFor picks the greeting by hour, in the UI language', () {
    addTearDown(() => langNotifier.value = 'en');
    expect(greetingFor(DateTime(2026, 1, 1, 6)), 'Good morning');
    expect(greetingFor(DateTime(2026, 1, 1, 13)), 'Good noon');
    expect(greetingFor(DateTime(2026, 1, 1, 16)), 'Good afternoon');
    expect(greetingFor(DateTime(2026, 1, 1, 19)), 'Good evening');
    expect(greetingFor(DateTime(2026, 1, 1, 23)), 'Good night');
    langNotifier.value = 'bn';
    expect(greetingFor(DateTime(2026, 1, 1, 6)), 'শুভ সকাল');
    expect(greetingFor(DateTime(2026, 1, 1, 13)), 'শুভ দুপুর');
    expect(greetingFor(DateTime(2026, 1, 1, 16)), 'শুভ বিকাল');
    expect(greetingFor(DateTime(2026, 1, 1, 19)), 'শুভ সন্ধ্যা');
    expect(greetingFor(DateTime(2026, 1, 1, 23)), 'শুভ রাত');
  });
}
