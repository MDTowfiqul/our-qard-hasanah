// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../sync/activity.dart';
import '../widgets/qard_components.dart';

/// Activity feed (Task 23): newest-first list of [ActivityEvent]
/// lines — who did what, amount in ৳, and when. Events come from the
/// Firestore activity collection when synced; otherwise from the
/// local feed (Task 17) or the loan-derived fallback.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.events});

  final List<ActivityEvent> events;

  static String _when(DateTime at) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${at.year}-${two(at.month)}-${two(at.day)} ${two(at.hour)}:${two(at.minute)}';
  }

  static IconData _iconFor(String action) {
    if (action.contains('repayment')) return Icons.undo;
    if (action.contains('added loan')) return Icons.add_circle_outline;
    if (action.contains('added borrower')) return Icons.person_add_outlined;
    if (action.contains('edited')) return Icons.edit_outlined;
    return Icons.circle_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...events]..sort((a, b) => b.at.compareTo(a.at));
    if (sorted.isEmpty) {
      return const QardEmptyState(
        icon: Icons.notifications_none_outlined,
        message: 'এখনো কোনো কার্যকলাপ নেই',
        submessage: 'ঋণ যোগ বা পরিশোধ করলে এখানে দেখা যাবে',
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: sorted.length,
      itemBuilder: (context, i) {
        final e = sorted[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: PersonAvatar(e.actorName),
              title: Text(e.describe()),
              subtitle: Text(_when(e.at)),
              trailing: Icon(
                _iconFor(e.action),
                color: scheme.primary,
                size: 20,
              ),
            ),
          ),
        );
      },
    );
  }
}
