import 'models.dart';

/// Card status for one person, computed from their loans — never stored.
/// Miss a deadline = 1 yellow card; 2 yellows = 1 red card.
/// Yellow stops large loans; red stops all loans.
class CardResult {
  const CardResult({
    required this.yellow,
    required this.red,
    required this.largeLoansStopped,
    required this.loansStopped,
  });

  final int yellow;
  final int red;
  final bool largeLoansStopped;
  final bool loansStopped;
}

class CardCalculator {
  static CardResult cardsFor(
      String personId, List<Loan> loans, DateTime today) {
    final day = DateTime(today.year, today.month, today.day);
    var overdue = 0;
    for (final loan in loans) {
      if (loan.personId != personId) continue;
      if (loan.kind != 'borrow') continue;
      if (loan.isRepaid) continue;
      final promised = loan.promisedDate == null
          ? null
          : DateTime.tryParse(loan.promisedDate!);
      if (promised != null && promised.isBefore(day)) overdue++;
    }
    final red = overdue ~/ 2;
    final yellow = overdue % 2;
    return CardResult(
      yellow: yellow,
      red: red,
      largeLoansStopped: yellow > 0,
      loansStopped: red > 0,
    );
  }
}

/// Difference between the sum of a person's borrow-loans and their stored
/// total. Returns null when there is no stored total or the sums match.
/// The stored total is NEVER overwritten — a non-null result is a flag
/// for the user to check, not an error to fix silently.
int? totalMismatch(Person person, List<Loan> loans) {
  final stored = person.totalTaka;
  if (stored == null) return null;
  var sum = 0;
  for (final loan in loans) {
    if (loan.personId == person.id && loan.kind == 'borrow') {
      sum += loan.amountTaka;
    }
  }
  if (sum == stored) return null;
  return sum - stored;
}
