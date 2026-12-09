// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../models.dart';

/// Amount must be a positive integer in Taka. Returns an error string
/// for 0, negative, decimal, dollar, or comma-formatted input, and null
/// for a valid integer.
String? validateAmount(String input) {
  final value = input.trim();
  if (value.isEmpty) return 'পরিমাণ লিখুন';
  if (value.contains('\$') || value.contains(',') || value.contains('.')) {
    return 'শুধু পূর্ণ সংখ্যা লিখুন (৳)';
  }
  final amount = int.tryParse(value);
  if (amount == null || amount <= 0) return 'সঠিক পরিমাণ লিখুন';
  return null;
}

/// The promised or actual repayment date must not be before the taken
/// date. Returns an error string, or null when the dates are valid.
String? validateLoanDates(String taken, String? promised, String? actual) {
  final takenDate = DateTime.tryParse(taken);
  if (takenDate == null) return 'সঠিক তারিখ লিখুন';
  if (promised != null && promised.isNotEmpty) {
    final p = DateTime.tryParse(promised);
    if (p == null || p.isBefore(takenDate)) {
      return 'পরিশোধের তারিখ গ্রহণের তারিখের আগে হতে পারবে না';
    }
  }
  if (actual != null && actual.isNotEmpty) {
    final a = DateTime.tryParse(actual);
    if (a == null || a.isBefore(takenDate)) {
      return 'পরিশোধের তারিখ গ্রহণের তারিখের আগে হতে পারবে না';
    }
  }
  return null;
}

String _fmt(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Future<DateTime?> _pickDate(BuildContext context, DateTime initial) =>
    showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

/// Add/edit borrower dialog. Collects the profile half of the 11
/// registration fields: নাম, পিতা/স্বামীর নাম, সাক্ষীর নাম,
/// সাক্ষীর মোবাইল নম্বর, বর্তমান ঠিকানা, স্থায়ী ঠিকানা, খরচের খাত,
/// ঋণ গ্রহনকারীর মোবাইল নম্বর. Name is required.
Future<Person?> showBorrowerDialog(BuildContext context, Person? existing) {
  final name = TextEditingController(text: existing?.name ?? '');
  final father = TextEditingController(text: existing?.fatherOrHusbandName ?? '');
  final witness = TextEditingController(text: existing?.witnessName ?? '');
  final witnessPhone =
      TextEditingController(text: existing?.witnessPhone ?? '');
  final present =
      TextEditingController(text: existing?.presentAddress ?? '');
  final permanent =
      TextEditingController(text: existing?.permanentAddress ?? '');
  final expense =
      TextEditingController(text: existing?.expenseCategory ?? '');
  final phone = TextEditingController(text: existing?.phone ?? '');
  var status = existing?.status ?? 'Not started';
  String? error;

  return showDialog<Person>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(existing == null ? 'নতুন ঋণ গ্রহণকারী' : 'ঋণ গ্রহণকারী সম্পাদনা'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'নাম'),
              ),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'অবস্থা'),
                items: const ['Done', 'In progress', 'Not started']
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (v) => setState(() => status = v ?? status),
              ),
              TextField(
                controller: father,
                decoration:
                    const InputDecoration(labelText: 'পিতা/স্বামীর নাম'),
              ),
              TextField(
                controller: witness,
                decoration: const InputDecoration(labelText: 'সাক্ষীর নাম'),
              ),
              TextField(
                controller: witnessPhone,
                keyboardType: TextInputType.phone,
                decoration:
                    const InputDecoration(labelText: 'সাক্ষীর মোবাইল নম্বর'),
              ),
              TextField(
                controller: present,
                decoration: const InputDecoration(labelText: 'বর্তমান ঠিকানা'),
              ),
              TextField(
                controller: permanent,
                decoration: const InputDecoration(labelText: 'স্থায়ী ঠিকানা'),
              ),
              TextField(
                controller: expense,
                decoration: const InputDecoration(labelText: 'খরচের খাত'),
              ),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                    labelText: 'ঋণ গ্রহনকারীর মোবাইল নম্বর'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!,
                      style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () {
              if (name.text.trim().isEmpty) {
                setState(() => error = 'নাম লিখুন');
                return;
              }
              Navigator.pop(
                context,
                Person(
                  id: existing?.id ?? uid(),
                  ordinalLabel: existing?.ordinalLabel ?? 'নতুন ব্যক্তি',
                  name: name.text.trim(),
                  status: status,
                  phone: phone.text.trim(),
                  fatherOrHusbandName: father.text.trim(),
                  expenseCategory: expense.text.trim(),
                  witnessName: witness.text.trim(),
                  witnessPhone: witnessPhone.text.trim(),
                  presentAddress: present.text.trim(),
                  permanentAddress: permanent.text.trim(),
                  totalTaka: existing?.totalTaka,
                  roles: existing?.roles ?? {'borrower'},
                  created: existing?.created ??
                      DateTime.now().millisecondsSinceEpoch,
                ),
              );
            },
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    ),
  );
}

/// Add/edit loan dialog. Collects the loan half of the registration
/// fields: ঋণের পরিমাণ, ঋণ গ্রহনের তারিখ, ঋণ পরিশোধের তারিখ
/// (promised), plus মন্তব্য and the actual repayment date when editing.
/// For `kind == 'lend'` only amount + given date are shown.
Future<Loan?> showLoanDialog(
  BuildContext context,
  String personId,
  Loan? existing, {
  String kind = 'borrow',
  String? ordinal,
}) {
  final isLend = (existing?.kind ?? kind) == 'lend';
  final amount =
      TextEditingController(text: existing?.amountTaka.toString() ?? '');
  final taken = TextEditingController(
      text: existing?.date ?? _fmt(DateTime.now()));
  final promised =
      TextEditingController(text: existing?.promisedDate ?? '');
  final actual =
      TextEditingController(text: existing?.actualRepaymentDate ?? '');
  final note = TextEditingController(text: existing?.note ?? '');
  String? error;

  Future<void> pick(TextEditingController controller) async {
    final initial =
        DateTime.tryParse(controller.text) ?? DateTime.now();
    final picked = await _pickDate(context, initial);
    if (picked != null) controller.text = _fmt(picked);
  }

  return showDialog<Loan>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(existing == null ? 'নতুন ঋণ' : 'ঋণ সম্পাদনা'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ঋণের পরিমাণ (৳)'),
              ),
              TextField(
                controller: taken,
                readOnly: true,
                decoration: InputDecoration(
                    labelText:
                        isLend ? 'ঋণ প্রদানের তারিখ' : 'ঋণ গ্রহনের তারিখ'),
                onTap: () async {
                  await pick(taken);
                  setState(() {});
                },
              ),
              if (!isLend)
                TextField(
                  controller: promised,
                  readOnly: true,
                  decoration: const InputDecoration(
                      labelText: 'ঋণ পরিশোধের তারিখ (ওয়াদা)'),
                  onTap: () async {
                    await pick(promised);
                    setState(() {});
                  },
                ),
              if (!isLend)
                TextField(
                  controller: actual,
                  readOnly: true,
                  decoration: const InputDecoration(
                      labelText: 'ঋণ পরিশোধের তারিখ (প্রকৃত)'),
                  onTap: () async {
                    await pick(actual);
                    setState(() {});
                  },
                ),
              if (!isLend)
                TextField(
                  controller: note,
                  decoration: const InputDecoration(labelText: 'মন্তব্য'),
                ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(error!,
                      style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('বাতিল'),
          ),
          ElevatedButton(
            onPressed: () {
              final amountError = validateAmount(amount.text);
              if (amountError != null) {
                setState(() => error = amountError);
                return;
              }
              final dateError = isLend
                  ? validateLoanDates(taken.text, null, null)
                  : validateLoanDates(
                      taken.text,
                      promised.text.isEmpty ? null : promised.text,
                      actual.text.isEmpty ? null : actual.text,
                    );
              if (dateError != null) {
                setState(() => error = dateError);
                return;
              }
              Navigator.pop(
                context,
                Loan(
                  id: existing?.id ?? uid(),
                  personId: personId,
                  kind: existing?.kind ?? kind,
                  ordinal: existing?.ordinal ?? ordinal ?? '১ম বার',
                  amountTaka: int.parse(amount.text.trim()),
                  date: taken.text.trim(),
                  promisedDate: isLend || promised.text.isEmpty
                      ? null
                      : promised.text.trim(),
                  actualRepaymentDate: isLend || actual.text.isEmpty
                      ? null
                      : actual.text.trim(),
                  note: note.text.trim(),
                  created: existing?.created ??
                      DateTime.now().millisecondsSinceEpoch,
                ),
              );
            },
            child: const Text('সংরক্ষণ'),
          ),
        ],
      ),
    ),
  );
}
