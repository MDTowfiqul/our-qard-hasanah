import 'package:flutter_test/flutter_test.dart';

import 'package:qard_hasanah/cards.dart';
import 'package:qard_hasanah/models.dart';

void main() {
  test('overdue unpaid loans give yellow cards; 2 yellows give 1 red', () {
    final loans = [
      Loan(
          id: 'a',
          personId: 'b04',
          kind: 'borrow',
          ordinal: '১ম বার',
          amountTaka: 2000,
          date: '2022-11-12',
          promisedDate: '2022-11-19',
          actualRepaymentDate: null,
          note: '',
          created: 0),
      Loan(
          id: 'b',
          personId: 'b04',
          kind: 'borrow',
          ordinal: '২য় বার',
          amountTaka: 1500,
          date: '2023-01-29',
          promisedDate: '2023-03-29',
          actualRepaymentDate: null,
          note: '',
          created: 0),
    ];
    final r = CardCalculator.cardsFor('b04', loans, DateTime(2026, 12, 9));
    expect(r.yellow, 0);
    expect(r.red, 1);
    expect(r.loansStopped, isTrue);
  });

  test('a repaid loan gives no card, even if it was late', () {
    final loans = [
      Loan(
          id: 'a',
          personId: 'b01',
          kind: 'borrow',
          ordinal: '১ম বার',
          amountTaka: 2500,
          date: '2022-08-26',
          promisedDate: '2023-08-26',
          actualRepaymentDate: '2023-09-01',
          note: '',
          created: 0),
    ];
    expect(
        CardCalculator.cardsFor('b01', loans, DateTime(2026, 12, 9)).yellow,
        0);
  });

  test('stored total mismatch is flagged, never overwritten', () {
    final p = Person(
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
        created: 0);
    final loans = [
      Loan(
          id: 'a',
          personId: 'b01',
          kind: 'borrow',
          ordinal: '১ম বার',
          amountTaka: 2500,
          date: '2022-08-26',
          promisedDate: '2023-08-26',
          actualRepaymentDate: null,
          note: '',
          created: 0),
      Loan(
          id: 'b',
          personId: 'b01',
          kind: 'borrow',
          ordinal: '২য় বার',
          amountTaka: 1000,
          date: '2022-09-04',
          promisedDate: '2023-08-26',
          actualRepaymentDate: null,
          note: '',
          created: 0),
      Loan(
          id: 'c',
          personId: 'b01',
          kind: 'borrow',
          ordinal: '৩য় বার',
          amountTaka: 2000,
          date: '2025-09-14',
          promisedDate: null,
          actualRepaymentDate: null,
          note: '',
          created: 0),
    ];
    expect(totalMismatch(p, loans), 2000); // 5500 - 3500
    expect(p.totalTaka, 3500); // stored total unchanged
  });
}
