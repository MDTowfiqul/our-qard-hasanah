import 'package:flutter_test/flutter_test.dart';

import 'package:qard_hasanah/seed.dart';

void main() {
  test('seed has 24 borrowers and 4 lenders, with exact Notion counts', () {
    final persons = seedPersons();
    expect(persons.where((p) => p.roles.contains('borrower')).length, 24);
    expect(persons.where((p) => p.roles.contains('lender')).length, 4);
    expect(persons.where((p) => p.status == 'Done').length, 6);
    expect(persons.where((p) => p.status == 'In progress').length, 5);
    expect(persons.where((p) => p.status == 'Not started').length, 13);
    expect(
        persons.map((p) => p.name),
        containsAll([
          'তানভীর রবিন',
          'কাউসার আহমেদ',
          'অন্তর নাথ',
          'মোঃ তৌফিকুল ইসলাম',
          'তামিম',
          'মোঃ জাহিদুল ইসলাম',
          'আশরাফুল ইসলাম নাদিম',
        ]));
  });

  test('a person in both lists is one Person with both roles', () {
    final tamim = seedPersons().where((p) => p.name == 'তামিম').toList();
    expect(tamim.length, 1);
    expect(tamim.first.roles, containsAll(['borrower', 'lender']));
  });

  test('seed loans include the verified Notion examples', () {
    final loans = seedLoans();
    expect(loans.where((l) => l.personId == 'b01').map((l) => l.amountTaka),
        containsAll([2500, 1000, 2000]));
    expect(loans.where((l) => l.personId == 'l01').map((l) => l.amountTaka),
        containsAll([10000, 1000]));
  });
}
