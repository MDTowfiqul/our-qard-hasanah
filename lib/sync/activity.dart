import '../i18n.dart';
import '../models.dart';

/// One activity event for the feed (Task 17). Local-only in Phase 1;
/// in Phase 2 the same shape is written to Firestore under
/// `workspaces/{workspaceId}/activity/{eventId}`.
class ActivityEvent {
  ActivityEvent({
    required this.id,
    required this.actorName,
    required this.action,
    required this.personId,
    required this.amountTaka,
    required this.at,
    this.personLabel = '',
  });

  final String id;
  // Phase 1: 'You'. Phase 2: the member's display name.
  final String actorName;
  // e.g. 'added loan', 'recorded repayment', 'edited loan',
  // 'added borrower'.
  final String action;
  final String personId;
  final int amountTaka;
  final DateTime at;
  // Display label for the person, e.g. '১ম ব্যক্তি' or a name.
  final String personLabel;

  /// Verb phrase for each stored action code, per language. Old
  /// events carry the English codes; rendering follows the UI
  /// language.
  static const _actionEn = {
    'added loan': 'added a loan of',
    'recorded repayment': 'recorded a repayment of',
    'edited loan': 'edited a loan of',
    'deleted loan': 'deleted a loan of',
    'added borrower': 'added a new borrower',
    'added lender': 'added a new lender',
    'edited person': 'edited details',
    'deleted person': 'deleted',
    'imported backup': 'restored a backup',
    'restored backup': 'restored a backup',
    'created backup': 'created a backup',
  };

  static const _actionBn = {
    'added loan': 'ঋণ যোগ করেছেন',
    'recorded repayment': 'পরিশোধ রেকর্ড করেছেন',
    'edited loan': 'ঋণ সম্পাদনা করেছেন',
    'deleted loan': 'ঋণ মুছে ফেলেছেন',
    'added borrower': 'নতুন ঋণগ্রহীতা যোগ করেছেন',
    'added lender': 'নতুন ঋণদাতা যোগ করেছেন',
    'edited person': 'তথ্য সম্পাদনা করেছেন',
    'deleted person': 'মুছে ফেলেছেন',
    'imported backup': 'ব্যাকআপ ফিরিয়ে এনেছেন',
    'restored backup': 'ব্যাকআপ ফিরিয়ে এনেছেন',
    'created backup': 'ব্যাকআপ তৈরি করেছেন',
  };

  /// Human-readable line in the UI language, always in Taka,
  /// never dollars. e.g. 'You added a loan of ৳2,500 (1st person)'
  /// / 'আপনি ৳2,500 ঋণ যোগ করেছেন (১ম ব্যক্তি)'.
  String describe() {
    final actor = actorName == 'You' ? t('You', 'আপনি') : actorName;
    final target = personLabel.isEmpty ? '' : ' ($personLabel)';
    if (isBn) {
      final verb = _actionBn[action] ?? action;
      if (amountTaka > 0) {
        return '$actor ${formatTaka(amountTaka)} $verb$target';
      }
      return '$actor $verb$target';
    }
    final verb = _actionEn[action] ?? action;
    if (amountTaka > 0) {
      return '$actor $verb ${formatTaka(amountTaka)}$target';
    }
    return '$actor $verb$target';
  }

  factory ActivityEvent.fromJson(Map<String, dynamic> j) => ActivityEvent(
    id: j['id'] as String,
    actorName: j['actorName'] as String? ?? 'You',
    action: j['action'] as String? ?? '',
    personId: j['personId'] as String? ?? '',
    amountTaka: j['amountTaka'] as int? ?? 0,
    at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int? ?? 0),
    personLabel: j['personLabel'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'actorName': actorName,
    'action': action,
    'personId': personId,
    'amountTaka': amountTaka,
    'at': at.millisecondsSinceEpoch,
    'personLabel': personLabel,
  };
}

/// Derive a feed from loans (seed data / fallback): one event per
/// loan. Callers sort newest-first for display. Loans recorded
/// before timestamps existed carry created=0 — the event time then
/// falls back to the loan's own date, never 1970-01-01.
List<ActivityEvent> activityFromLoans(List<Loan> loans) => loans
    .map(
      (l) => ActivityEvent(
        id: 'a-${l.id}',
        actorName: 'You',
        action: l.isRepaid ? 'recorded repayment' : 'added loan',
        personId: l.personId,
        amountTaka: l.amountTaka,
        at: l.created > 0
            ? DateTime.fromMillisecondsSinceEpoch(l.created)
            : (DateTime.tryParse(
                    l.isRepaid ? (l.actualRepaymentDate ?? l.date) : l.date,
                  ) ??
                  DateTime.fromMillisecondsSinceEpoch(0)),
      ),
    )
    .toList();
