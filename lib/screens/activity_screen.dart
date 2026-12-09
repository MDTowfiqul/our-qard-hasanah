// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../sync/activity.dart';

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

  @override
  Widget build(BuildContext context) {
    final sorted = [...events]..sort((a, b) => b.at.compareTo(a.at));
    if (sorted.isEmpty) {
      return const Center(child: Text('এখনো কোনো কার্যকলাপ নেই'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: sorted.length,
      itemBuilder: (context, i) {
        final e = sorted[i];
        return Card(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            title: Text(e.describe()),
            subtitle: Text(_when(e.at)),
          ),
        );
      },
    );
  }
}
