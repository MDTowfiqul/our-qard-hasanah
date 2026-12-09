// Models. Data is plain JSON, so it works identically on web, Android,
// iOS, Windows, macOS and Linux. No server, no account (Phase 1).

/// A person in the Qard Hasanah system. One [Person] per real person —
/// someone who is both a borrower and a lender (Tamim, Zahidul Islam,
/// Nadim) is a single record with both roles, never two records.
class Person {
  Person({
    required this.id,
    required this.ordinalLabel,
    required this.name,
    required this.status,
    required this.phone,
    required this.fatherOrHusbandName,
    required this.expenseCategory,
    required this.witnessName,
    required this.witnessPhone,
    required this.presentAddress,
    required this.permanentAddress,
    required this.totalTaka,
    required this.roles,
    required this.created,
  });

  final String id;
  String ordinalLabel;
  String name;
  // Borrowers only: 'Done' | 'In progress' | 'Not started'.
  // Lenders have '' — Notion lenders have no Status column.
  String status;
  String phone;
  String fatherOrHusbandName;
  String expenseCategory;
  String witnessName;
  String witnessPhone;
  String presentAddress;
  String permanentAddress;
  // Stored total, copied from Notion as-is. NEVER computed from loans.
  int? totalTaka;
  Set<String> roles; // 'borrower' and/or 'lender'
  final int created;

  factory Person.fromJson(Map<String, dynamic> j) => Person(
        id: j['id'] as String,
        ordinalLabel: j['ordinalLabel'] as String? ?? '',
        name: j['name'] as String,
        status: j['status'] as String? ?? '',
        phone: j['phone'] as String? ?? '',
        fatherOrHusbandName: j['fatherOrHusbandName'] as String? ?? '',
        expenseCategory: j['expenseCategory'] as String? ?? '',
        witnessName: j['witnessName'] as String? ?? '',
        witnessPhone: j['witnessPhone'] as String? ?? '',
        presentAddress: j['presentAddress'] as String? ?? '',
        permanentAddress: j['permanentAddress'] as String? ?? '',
        totalTaka: j['totalTaka'] as int?,
        roles: ((j['roles'] as List?) ?? const ['borrower'])
            .map((e) => e.toString())
            .toSet(),
        created: j['created'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'ordinalLabel': ordinalLabel,
        'name': name,
        'status': status,
        'phone': phone,
        'fatherOrHusbandName': fatherOrHusbandName,
        'expenseCategory': expenseCategory,
        'witnessName': witnessName,
        'witnessPhone': witnessPhone,
        'presentAddress': presentAddress,
        'permanentAddress': permanentAddress,
        'totalTaka': totalTaka,
        'roles': roles.toList(),
        'created': created,
      };

  bool get isBorrower => roles.contains('borrower');
  bool get isLender => roles.contains('lender');
}

/// One loan event for a person. `kind` is 'borrow' (taken by the person)
/// or 'lend' (given by the person, lender history — amount + date only).
class Loan {
  Loan({
    required this.id,
    required this.personId,
    required this.kind,
    required this.ordinal,
    required this.amountTaka,
    required this.date,
    required this.promisedDate,
    required this.actualRepaymentDate,
    required this.note,
    required this.created,
  });

  final String id;
  final String personId;
  String kind;
  String ordinal; // e.g. '১ম বার'
  int amountTaka;
  String date; // yyyy-MM-dd — taken date (borrow) or given date (lend)
  String? promisedDate; // borrow only, yyyy-MM-dd
  String? actualRepaymentDate; // borrow only, yyyy-MM-dd
  String note; // মন্তব্য
  final int created;

  bool get isRepaid => actualRepaymentDate != null;

  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
        id: j['id'] as String,
        personId: j['personId'] as String,
        kind: j['kind'] as String? ?? 'borrow',
        ordinal: j['ordinal'] as String? ?? '',
        amountTaka: j['amountTaka'] as int? ?? 0,
        date: j['date'] as String? ?? '',
        promisedDate: j['promisedDate'] as String?,
        actualRepaymentDate: j['actualRepaymentDate'] as String?,
        note: j['note'] as String? ?? '',
        created: j['created'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'personId': personId,
        'kind': kind,
        'ordinal': ordinal,
        'amountTaka': amountTaka,
        'date': date,
        'promisedDate': promisedDate,
        'actualRepaymentDate': actualRepaymentDate,
        'note': note,
        'created': created,
      };
}

/// A history event, derived from a loan — never stored separately.
class HistoryEvent {
  HistoryEvent({
    required this.id,
    required this.date,
    required this.personId,
    required this.kind,
    required this.amountTaka,
    required this.title,
  });

  final String id;
  final String date; // yyyy-MM-dd
  final String personId;
  final String kind; // 'given' | 'repaid'
  final int amountTaka;
  final String title;

  factory HistoryEvent.fromLoan(Loan loan, Person person) {
    final repaid = loan.isRepaid;
    return HistoryEvent(
      id: 'h-${loan.id}',
      date: repaid ? loan.actualRepaymentDate! : loan.date,
      personId: loan.personId,
      kind: repaid ? 'repaid' : 'given',
      amountTaka: loan.amountTaka,
      title: repaid
          ? '${person.ordinalLabel}কে ${loan.amountTaka} টাকা ফেরত প্রদান'
          : '${person.ordinalLabel}কে ${loan.amountTaka} টাকা ঋণ প্রদান',
    );
  }
}

/// Format an integer Taka amount, e.g. 3500 -> '৳3,500'. Never dollars.
String formatTaka(int amountTaka) {
  final negative = amountTaka < 0;
  var digits = amountTaka.abs().toString();
  final parts = <String>[];
  while (digits.length > 3) {
    parts.insert(0, digits.substring(digits.length - 3));
    digits = digits.substring(0, digits.length - 3);
  }
  parts.insert(0, digits);
  return '${negative ? '-' : ''}৳${parts.join(',')}';
}

/// Bengali ordinal label for the nth person, e.g. 1 -> '১ম ব্যক্তি'.
String bengaliOrdinal(int n) {
  const ordinals = [
    '১ম', '২য়', '৩য়', '৪র্থ', '৫ম', '৬ষ্ঠ', '৭ম', '৮ম', '৯ম', '১০ম',
    '১১তম', '১২তম', '১৩তম', '১৪তম', '১৫তম', '১৬তম', '১৭তম', '১৮তম',
    '১৯তম', '২০তম', '২১তম', '২২তম', '২৩তম', '২৪তম', '২৫তম', '২৬তম',
    '২৭তম', '২৮তম', '২৯তম', '৩০তম',
  ];
  if (n >= 1 && n <= ordinals.length) return '${ordinals[n - 1]} ব্যক্তি';
  return '$nতম ব্যক্তি';
}

String uid() =>
    '${DateTime.now().millisecondsSinceEpoch}${(DateTime.now().microsecond % 1000)}';

/// Loan ordinal label for the nth loan, e.g. 1 -> '১ম বার'.
String loanOrdinal(int n) {
  const ordinals = [
    '১ম', '২য়', '৩য়', '৪র্থ', '৫ম', '৬ষ্ঠ', '৭ম', '৮ম', '৯ম', '১০ম',
    '১১তম', '১২তম', '১৩তম', '১৪তম', '১৫তম', '১৬তম', '১৭তম', '১৮তম',
    '১৯তম', '২০তম',
  ];
  if (n >= 1 && n <= ordinals.length) return '${ordinals[n - 1]} বার';
  return '$nতম বার';
}
