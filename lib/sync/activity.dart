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

  /// Human-readable line, always in Taka, never dollars.
  /// e.g. 'Towfiqul added loan ৳2,500 for ১ম ব্যক্তি'.
  String describe() {
    if (amountTaka > 0) {
      final target = personLabel.isEmpty ? '' : ' for $personLabel';
      return '$actorName $action ${formatTaka(amountTaka)}$target';
    }
    final target = personLabel.isEmpty ? '' : ' $personLabel';
    return '$actorName $action$target';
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

/// Derive a feed from loans (seed data / Phase 1 fallback): one event
/// per loan. Callers sort newest-first for display.
List<ActivityEvent> activityFromLoans(List<Loan> loans) => loans
    .map((l) => ActivityEvent(
          id: 'a-${l.id}',
          actorName: 'You',
          action: l.isRepaid ? 'recorded repayment' : 'added loan',
          personId: l.personId,
          amountTaka: l.amountTaka,
          at: DateTime.fromMillisecondsSinceEpoch(l.created),
        ))
    .toList();
