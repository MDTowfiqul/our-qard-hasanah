// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../theme.dart';

/// Onboarding, shown once on first launch (flag in SharedPreferences).
/// Three flat-colour placeholder panels with original copy — no copied
/// ListKori illustrations. Shown as a dismissible banner at the top of
/// Home, not as a modal, so it never blocks navigation.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: QardColors.mint,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'কর্যে হাসানায় স্বাগতম',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('• ঋণ লিখে রাখুন — পরিমাণ, তারিখ, ওয়াদা'),
            const Text('• বকেয়া ও কার্ড এক নজরে দেখুন'),
            const Text('• ওয়ার্কস্পেসে যোগ দিলে সব ডিভাইসে লাইভ সিঙ্ক'),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: onDismiss,
                child: const Text('শুরু করুন'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
