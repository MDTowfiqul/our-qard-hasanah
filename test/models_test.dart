import 'package:flutter_test/flutter_test.dart';

import 'package:qard_hasanah/models.dart';

void main() {
  test('Person round-trips through JSON with all Notion fields', () {
    final p = Person(
        id: 'b01',
        ordinalLabel: '১ম ব্যক্তি',
        name: 'তানভীর রবিন',
        status: 'Done',
        phone: '',
        fatherOrHusbandName: '',
        expenseCategory: 'ব্যক্তিগত',
        witnessName: 'MD. Towfiqul Islam',
        witnessPhone: '',
        presentAddress: '',
        permanentAddress: '',
        totalTaka: 3500,
        roles: {'borrower'},
        created: 0);
    expect(Person.fromJson(p.toJson()).name, 'তানভীর রবিন');
    expect(Person.fromJson(p.toJson()).totalTaka, 3500);
  });

  test('Loan round-trips; repaid means actualRepaymentDate is set', () {
    final l = Loan(
        id: 'l1',
        personId: 'b01',
        kind: 'borrow',
        ordinal: '১ম বার',
        amountTaka: 2500,
        date: '2022-08-26',
        promisedDate: '2023-08-26',
        actualRepaymentDate: null,
        note: '',
        created: 0);
    expect(Loan.fromJson(l.toJson()).amountTaka, 2500);
    expect(l.isRepaid, isFalse);
  });

  test('formatTaka uses Taka, never dollars', () {
    expect(formatTaka(3500), '৳3,500');
    expect(formatTaka(3500).contains('\$'), isFalse);
  });
}
