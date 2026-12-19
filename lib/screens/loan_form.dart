// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../i18n.dart';
import '../models.dart';
import '../widgets/qard_components.dart';

/// Amount must be a positive integer in Taka. Returns an error string
/// for 0, negative, decimal, dollar, or comma-formatted input, and null
/// for a valid integer.
String? validateAmount(String input) {
  final value = input.trim();
  if (value.isEmpty) return t('Enter an amount', 'পরিমাণ লিখুন');
  if (value.contains('\$') || value.contains(',') || value.contains('.')) {
    return t('Whole numbers only (৳)', 'শুধু পূর্ণ সংখ্যা লিখুন (৳)');
  }
  final amount = int.tryParse(value);
  if (amount == null || amount <= 0) {
    return t('Enter a valid amount', 'সঠিক পরিমাণ লিখুন');
  }
  return null;
}

/// The promised or actual repayment date must not be before the taken
/// date. Returns an error string, or null when the dates are valid.
String? validateLoanDates(String taken, String? promised, String? actual) {
  final takenDate = DateTime.tryParse(taken);
  if (takenDate == null) return t('Enter a valid date', 'সঠিক তারিখ লিখুন');
  if (promised != null && promised.isNotEmpty) {
    final p = DateTime.tryParse(promised);
    if (p == null || p.isBefore(takenDate)) {
      return t(
        'Repayment date cannot be before the date taken',
        'পরিশোধের তারিখ গ্রহণের তারিখের আগে হতে পারবে না',
      );
    }
  }
  if (actual != null && actual.isNotEmpty) {
    final a = DateTime.tryParse(actual);
    if (a == null || a.isBefore(takenDate)) {
      return t(
        'Repayment date cannot be before the date taken',
        'পরিশোধের তারিখ গ্রহণের তারিখের আগে হতে পারবে না',
      );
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

/// Bottom-sheet shell for the add/edit forms (Expensy pattern: forms
/// slide up as sheets, never as centered dialogs). Draggable, scrolls
/// above the keyboard, full-width primary action at the bottom.
Widget _sheetScaffold({
  required BuildContext context,
  required String title,
  String? subtitle,
  required List<Widget> fields,
  String? error,
  required VoidCallback onCancel,
  required VoidCallback onSave,
}) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetHeader(title: title, subtitle: subtitle),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...fields,
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                child: Text(t('Cancel', 'বাতিল')),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: onSave,
                child: Text(t('Save', 'সংরক্ষণ')),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Shared date field: tap opens the date picker (Expensy
/// FintechDateField pattern — the field itself is the picker).
Widget _dateField({
  required BuildContext context,
  required TextEditingController controller,
  required String label,
  required void Function() refresh,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: TextField(
      controller: controller,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.calendar_today_outlined),
      ),
      onTap: () async {
        final initial = DateTime.tryParse(controller.text) ?? DateTime.now();
        final picked = await _pickDate(context, initial);
        if (picked != null) {
          controller.text = _fmt(picked);
          refresh();
        }
      },
    ),
  );
}

/// Add/edit person sheet. Collects the profile half of the 11
/// registration fields plus social contacts. Private fields (phone,
/// family/address/witness, WhatsApp/Messenger/Telegram) are shown
/// only to the workspace admin — non-admin members edit the public
/// fields (name, status, expense category) and never see the rest.
/// Name is required. With [forLender] the sheet creates a lender
/// instead: borrower-only fields (status, expense category,
/// witness) are hidden and a new person gets the lender role;
/// editing keeps the person's existing roles either way.
Future<Person?> showBorrowerDialog(
  BuildContext context,
  Person? existing, {
  bool isAdmin = true,
  bool forLender = false,
}) {
  final name = TextEditingController(text: existing?.name ?? '');
  final father = TextEditingController(
    text: existing?.fatherOrHusbandName ?? '',
  );
  final witness = TextEditingController(text: existing?.witnessName ?? '');
  final witnessPhone = TextEditingController(
    text: existing?.witnessPhone ?? '',
  );
  final present = TextEditingController(text: existing?.presentAddress ?? '');
  final permanent = TextEditingController(
    text: existing?.permanentAddress ?? '',
  );
  final expense = TextEditingController(text: existing?.expenseCategory ?? '');
  final phone = TextEditingController(text: existing?.phone ?? '');
  final whatsapp = TextEditingController(text: existing?.whatsapp ?? '');
  final messenger = TextEditingController(text: existing?.messenger ?? '');
  final telegram = TextEditingController(text: existing?.telegram ?? '');
  var status = existing?.status ?? 'Not started';
  String? error;

  return showModalBottomSheet<Person>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _sheetScaffold(
          context: context,
          title: existing == null
              ? (forLender
                    ? t('New lender', 'নতুন ঋণদাতা')
                    : t('New borrower', 'নতুন ঋণ গ্রহণকারী'))
              : (forLender
                    ? t('Edit lender', 'ঋণদাতা সম্পাদনা')
                    : t('Edit borrower', 'ঋণ গ্রহণকারী সম্পাদনা')),
          fields: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: t('Name', 'নাম')),
            ),
            if (!forLender) ...[
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: InputDecoration(labelText: t('Status', 'অবস্থা')),
                items: const [
                  'Done',
                  'In progress',
                  'Not started',
                ]
                    .map(
                      (s) =>
                          DropdownMenuItem(value: s, child: Text(statusLabel(s))),
                    )
                    .toList(),
                onChanged: (v) => setState(() => status = v ?? status),
              ),
              TextField(
                controller: expense,
                decoration: InputDecoration(
                  labelText: t('Expense category', 'খরচের খাত'),
                ),
              ),
            ],
            if (isAdmin) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.lock_outline, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    t(
                      'Private details — admin only',
                      'ব্যক্তিগত তথ্য — শুধু অ্যাডমিন দেখতে পাবেন',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: forLender
                      ? t('Mobile number', 'মোবাইল নম্বর')
                      : t('Borrower mobile number', 'ঋণ গ্রহনকারীর মোবাইল নম্বর'),
                ),
              ),
              TextField(
                controller: whatsapp,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: t('WhatsApp number', 'WhatsApp নম্বর'),
                ),
              ),
              TextField(
                controller: messenger,
                decoration: InputDecoration(
                  labelText: t(
                    'Messenger (username or link)',
                    'Messenger (ইউজারনেম বা লিংক)',
                  ),
                ),
              ),
              TextField(
                controller: telegram,
                decoration: InputDecoration(
                  labelText: t(
                    'Telegram (username or link)',
                    'Telegram (ইউজারনেম বা লিংক)',
                  ),
                ),
              ),
              TextField(
                controller: father,
                decoration: InputDecoration(
                  labelText: t('Father / husband name', 'পিতা/স্বামীর নাম'),
                ),
              ),
              if (!forLender) ...[
                TextField(
                  controller: witness,
                  decoration: InputDecoration(
                    labelText: t('Witness name', 'সাক্ষীর নাম'),
                  ),
                ),
                TextField(
                  controller: witnessPhone,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: t('Witness mobile', 'সাক্ষীর মোবাইল নম্বর'),
                  ),
                ),
              ],
              TextField(
                controller: present,
                decoration: InputDecoration(
                  labelText: t('Present address', 'বর্তমান ঠিকানা'),
                ),
              ),
              TextField(
                controller: permanent,
                decoration: InputDecoration(
                  labelText: t('Permanent address', 'স্থায়ী ঠিকানা'),
                ),
              ),
            ],
          ],
          error: error,
          onCancel: () => Navigator.pop(context),
          onSave: () {
            if (name.text.trim().isEmpty) {
              setState(() => error = t('Enter a name', 'নাম লিখুন'));
              return;
            }
            Navigator.pop(
              context,
              Person(
                id: existing?.id ?? uid(),
                ordinalLabel: existing?.ordinalLabel ?? t('New person', 'নতুন ব্যক্তি'),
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
                roles: existing?.roles ?? (forLender ? {'lender'} : {'borrower'}),
                created:
                    existing?.created ?? DateTime.now().millisecondsSinceEpoch,
                whatsapp: isAdmin
                    ? whatsapp.text.trim()
                    : (existing?.whatsapp ?? ''),
                messenger: isAdmin
                    ? messenger.text.trim()
                    : (existing?.messenger ?? ''),
                telegram: isAdmin
                    ? telegram.text.trim()
                    : (existing?.telegram ?? ''),
              ),
            );
          },
        ),
      ),
    ),
  );
}

/// Add/edit loan sheet. Collects the loan half of the registration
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
  final amount = TextEditingController(
    text: existing?.amountTaka.toString() ?? '',
  );
  final taken = TextEditingController(
    text: existing?.date ?? _fmt(DateTime.now()),
  );
  final promised = TextEditingController(text: existing?.promisedDate ?? '');
  final actual = TextEditingController(
    text: existing?.actualRepaymentDate ?? '',
  );
  final note = TextEditingController(text: existing?.note ?? '');
  String? error;

  return showModalBottomSheet<Loan>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _sheetScaffold(
          context: context,
          title: existing == null
              ? t('New loan', 'নতুন ঋণ')
              : t('Edit loan', 'ঋণ সম্পাদনা'),
          fields: [
            TextField(
              controller: amount,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: t('Loan amount (৳)', 'ঋণের পরিমাণ (৳)'),
              ),
            ),
            const SizedBox(height: 4),
            _dateField(
              context: context,
              controller: taken,
              label: isLend
                  ? t('Date given', 'ঋণ প্রদানের তারিখ')
                  : t('Date taken', 'ঋণ গ্রহনের তারিখ'),
              refresh: () => setState(() {}),
            ),
            if (!isLend)
              _dateField(
                context: context,
                controller: promised,
                label: t(
                  'Repayment date (promised)',
                  'ঋণ পরিশোধের তারিখ (ওয়াদা)',
                ),
                refresh: () => setState(() {}),
              ),
            if (!isLend)
              _dateField(
                context: context,
                controller: actual,
                label: t(
                  'Repayment date (actual)',
                  'ঋণ পরিশোধের তারিখ (প্রকৃত)',
                ),
                refresh: () => setState(() {}),
              ),
            if (!isLend)
              TextField(
                controller: note,
                decoration: InputDecoration(labelText: t('Note', 'মন্তব্য')),
              ),
          ],
          error: error,
          onCancel: () => Navigator.pop(context),
          onSave: () {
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
                ordinal: existing?.ordinal ?? ordinal ?? loanOrdinal(1),
                amountTaka: int.parse(amount.text.trim()),
                date: taken.text.trim(),
                promisedDate: isLend || promised.text.isEmpty
                    ? null
                    : promised.text.trim(),
                actualRepaymentDate: isLend || actual.text.isEmpty
                    ? null
                    : actual.text.trim(),
                note: note.text.trim(),
                created:
                    existing?.created ?? DateTime.now().millisecondsSinceEpoch,
              ),
            );
          },
        ),
      ),
    ),
  );
}
