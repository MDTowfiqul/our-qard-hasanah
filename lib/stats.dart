import 'cards.dart';
import 'i18n.dart';
import 'models.dart';

/// Display aggregates for the HisabBoi-style stat cards. These are
/// sums over loans for display only — they never read or write the
/// stored per-person totals (those stay exactly as recorded; a
/// mismatch is flagged, never "fixed" by summing).

class HomeStats {
  const HomeStats({
    required this.givenOut,
    required this.repaid,
    required this.outstanding,
    required this.overduePeople,
    required this.yellowCards,
    required this.redCards,
  });

  /// Total lent out by members (kind == 'lend').
  final int givenOut;

  /// মোট পরিশোধ — computed from repaid borrow-loans. Never a
  /// hardcoded ৳0 (the Dec 10 unslop fix).
  final int repaid;

  /// বাকি আছে / মোট পাওনা — unpaid borrow-loans still to get back.
  final int outstanding;

  /// Borrowers with at least one overdue unpaid loan.
  final int overduePeople;
  final int yellowCards;
  final int redCards;
}

HomeStats homeStats(List<Person> persons, List<Loan> loans, DateTime today) {
  var givenOut = 0;
  var repaid = 0;
  var outstanding = 0;
  for (final loan in loans) {
    if (loan.kind == 'lend') givenOut += loan.amountTaka;
    if (loan.kind == 'borrow') {
      if (loan.isRepaid) {
        repaid += loan.amountTaka;
      } else {
        outstanding += loan.amountTaka;
      }
    }
  }
  var overduePeople = 0;
  var yellow = 0;
  var red = 0;
  for (final person in persons.where((p) => p.isBorrower)) {
    final cards = CardCalculator.cardsFor(person.id, loans, today);
    yellow += cards.yellow;
    red += cards.red;
    if (cards.yellow > 0 || cards.red > 0) overduePeople++;
  }
  return HomeStats(
    givenOut: givenOut,
    repaid: repaid,
    outstanding: outstanding,
    overduePeople: overduePeople,
    yellowCards: yellow,
    redCards: red,
  );
}

class BorrowerSummary {
  const BorrowerSummary({
    required this.outstanding,
    required this.repaid,
    required this.overduePeople,
    required this.borrowerCount,
  });

  final int outstanding;
  final int repaid;
  final int overduePeople;
  final int borrowerCount;
}

BorrowerSummary borrowerSummary(
    List<Person> persons, List<Loan> loans, DateTime today) {
  var outstanding = 0;
  var repaid = 0;
  for (final loan in loans.where((l) => l.kind == 'borrow')) {
    if (loan.isRepaid) {
      repaid += loan.amountTaka;
    } else {
      outstanding += loan.amountTaka;
    }
  }
  final borrowers = persons.where((p) => p.isBorrower).toList();
  var overduePeople = 0;
  for (final person in borrowers) {
    final cards = CardCalculator.cardsFor(person.id, loans, today);
    if (cards.yellow > 0 || cards.red > 0) overduePeople++;
  }
  return BorrowerSummary(
    outstanding: outstanding,
    repaid: repaid,
    overduePeople: overduePeople,
    borrowerCount: borrowers.length,
  );
}

class LenderSummary {
  const LenderSummary({
    required this.givenOut,
    required this.memberCount,
    required this.loanCount,
  });

  final int givenOut;
  final int memberCount;
  final int loanCount;
}

LenderSummary lenderSummary(List<Person> persons, List<Loan> loans) {
  final given = loans.where((l) => l.kind == 'lend').toList();
  return LenderSummary(
    givenOut: given.fold<int>(0, (s, l) => s + l.amountTaka),
    memberCount: persons.where((p) => p.isLender).length,
    loanCount: given.length,
  );
}

/// Greeting for the home header, by local hour.
String greetingFor(DateTime now) {
  final h = now.hour;
  if (h >= 5 && h < 12) return t('Good morning', 'শুভ সকাল');
  if (h >= 12 && h < 15) return t('Good noon', 'শুভ দুপুর');
  if (h >= 15 && h < 18) return t('Good afternoon', 'শুভ বিকাল');
  if (h >= 18 && h < 21) return t('Good evening', 'শুভ সন্ধ্যা');
  return t('Good night', 'শুভ রাত');
}
