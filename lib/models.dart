// Models. Data is plain JSON, so it works identically on web, Android,
// iOS, Windows, macOS and Linux.
//
// Privacy split (2026-12-12 auth round): a Person's fields divide
// into PUBLIC fields (name, ordinal, status, expense category, stored
// total, roles) that every workspace member may see, and PRIVATE
// fields (phone, family/address/witness details, social contacts)
// that only the workspace admin may see. In Firestore the public
// half lives at persons/{id} and the private half at
// persons/{id}/private/details (admin-only in the rules). Locally
// and in backup JSON the two halves stay merged in one record; the
// split happens only at the sync boundary (see toPublicJson /
// toPrivateJson / fromSplit).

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
    this.whatsapp = '',
    this.messenger = '',
    this.telegram = '',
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
  // Social contacts (private, admin-only). Stored as entered — a
  // full URL or a bare number/username; lib/contacts.dart normalizes
  // them into tap-to-contact links.
  String whatsapp;
  String messenger;
  String telegram;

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
    whatsapp: j['whatsapp'] as String? ?? '',
    messenger: j['messenger'] as String? ?? '',
    telegram: j['telegram'] as String? ?? '',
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
    'whatsapp': whatsapp,
    'messenger': messenger,
    'telegram': telegram,
  };

  /// Fields every workspace member may see — written to
  /// `persons/{id}` in Firestore.
  Map<String, dynamic> toPublicJson() => {
    'id': id,
    'ordinalLabel': ordinalLabel,
    'name': name,
    'status': status,
    'expenseCategory': expenseCategory,
    'totalTaka': totalTaka,
    'roles': roles.toList(),
    'created': created,
  };

  /// Admin-only fields — written to `persons/{id}/private/details`.
  Map<String, dynamic> toPrivateJson() => {
    'personId': id,
    'phone': phone,
    'fatherOrHusbandName': fatherOrHusbandName,
    'witnessName': witnessName,
    'witnessPhone': witnessPhone,
    'presentAddress': presentAddress,
    'permanentAddress': permanentAddress,
    'whatsapp': whatsapp,
    'messenger': messenger,
    'telegram': telegram,
  };

  /// True when any private field carries a value worth syncing.
  bool get hasPrivateDetails =>
      phone.isNotEmpty ||
      fatherOrHusbandName.isNotEmpty ||
      witnessName.isNotEmpty ||
      witnessPhone.isNotEmpty ||
      presentAddress.isNotEmpty ||
      permanentAddress.isNotEmpty ||
      whatsapp.isNotEmpty ||
      messenger.isNotEmpty ||
      telegram.isNotEmpty;

  /// Merge a private-details document into this person (admin
  /// devices only — non-admins never receive it).
  void applyPrivate(Map<String, dynamic> j) {
    phone = j['phone'] as String? ?? phone;
    fatherOrHusbandName =
        j['fatherOrHusbandName'] as String? ?? fatherOrHusbandName;
    witnessName = j['witnessName'] as String? ?? witnessName;
    witnessPhone = j['witnessPhone'] as String? ?? witnessPhone;
    presentAddress = j['presentAddress'] as String? ?? presentAddress;
    permanentAddress = j['permanentAddress'] as String? ?? permanentAddress;
    whatsapp = j['whatsapp'] as String? ?? whatsapp;
    messenger = j['messenger'] as String? ?? messenger;
    telegram = j['telegram'] as String? ?? telegram;
  }

  /// Rebuild a person from its split Firestore documents. [private]
  /// is null on non-admin devices (fields stay empty).
  factory Person.fromSplit(
    Map<String, dynamic> public, [
    Map<String, dynamic>? private,
  ]) {
    final p = Person.fromJson(public);
    if (private != null) p.applyPrivate(private);
    return p;
  }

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
    '১ম',
    '২য়',
    '৩য়',
    '৪র্থ',
    '৫ম',
    '৬ষ্ঠ',
    '৭ম',
    '৮ম',
    '৯ম',
    '১০ম',
    '১১তম',
    '১২তম',
    '১৩তম',
    '১৪তম',
    '১৫তম',
    '১৬তম',
    '১৭তম',
    '১৮তম',
    '১৯তম',
    '২০তম',
    '২১তম',
    '২২তম',
    '২৩তম',
    '২৪তম',
    '২৫তম',
    '২৬তম',
    '২৭তম',
    '২৮তম',
    '২৯তম',
    '৩০তম',
  ];
  if (n >= 1 && n <= ordinals.length) return '${ordinals[n - 1]} ব্যক্তি';
  return '$nতম ব্যক্তি';
}

String uid() =>
    '${DateTime.now().millisecondsSinceEpoch}${(DateTime.now().microsecond % 1000)}';

/// Loan ordinal label for the nth loan, e.g. 1 -> '১ম বার'.
String loanOrdinal(int n) {
  const ordinals = [
    '১ম',
    '২য়',
    '৩য়',
    '৪র্থ',
    '৫ম',
    '৬ষ্ঠ',
    '৭ম',
    '৮ম',
    '৯ম',
    '১০ম',
    '১১তম',
    '১২তম',
    '১৩তম',
    '১৪তম',
    '১৫তম',
    '১৬তম',
    '১৭তম',
    '১৮তম',
    '১৯তম',
    '২০তম',
  ];
  if (n >= 1 && n <= ordinals.length) return '${ordinals[n - 1]} বার';
  return '$nতম বার';
}
