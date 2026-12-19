// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../i18n.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Onboarding, shown once on first launch (flag in SharedPreferences).
/// Three flat-colour placeholder panels with original copy — no copied
/// ListKori illustrations. Shown as a dismissible banner at the top of
/// Home, not as a modal, so it never blocks navigation.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withAlpha(102),
        borderRadius: BorderRadius.circular(QardRadii.card),
        border: Border.all(color: scheme.primary.withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const QardLogo(size: 44),
              const SizedBox(width: QardSpacing.item),
              Expanded(
                child: Text(
                  t('Welcome to Qard Hasanah', 'কর্যে হাসানায় স্বাগতম'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: QardSpacing.item),
          _point(
            context,
            Icons.edit_note_outlined,
            t(
              'Write loans down — amount, date, promise',
              'ঋণের হিসাব রাখুন — কত টাকা, কবে দেওয়া, কবে ফেরত',
            ),
          ),
          _point(
            context,
            Icons.credit_card_outlined,
            t(
              'See overdue loans and cards at a glance',
              'বকেয়া ঋণ ও কার্ড এক নজরে দেখুন',
            ),
          ),
          _point(
            context,
            Icons.sync_outlined,
            t(
              'Join a workspace to sync live across devices',
              'দলে যোগ দিলে সব ডিভাইসে একই হিসাব থাকবে',
            ),
          ),
          const SizedBox(height: QardSpacing.item),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: onDismiss,
              child: Text(t('Get started', 'শুরু করুন')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _point(BuildContext context, IconData icon, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: scheme.primary),
          const SizedBox(width: QardSpacing.tight),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
