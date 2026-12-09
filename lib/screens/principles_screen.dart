// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/qard_components.dart';

// TODO(user): full Bengali body text for the principles was not captured
// from Notion. Paste the full text here; the app shows the headings +
// short summaries below until then.
const String principlesBodyText = '';

/// আমাদের মূলনীতি: the 8 sections from Notion, each with its heading
/// and a short summary. Full body text to be supplied by the user —
/// see [principlesBodyText] above. No body text is invented here.
class PrinciplesScreen extends StatelessWidget {
  const PrinciplesScreen({super.key});

  static const _sections = [
    (
      '১. আমাদের উদ্দেশ্য',
      'প্রয়োজনে সদস্যদের সাহায্য করা — সুদ ছাড়া, একমাত্র আল্লাহর সন্তুষ্টির জন্য।',
    ),
    (
      '২. মূলনীতিসমূহ: ঋণ প্রদান ও গ্রহণের নিয়মাবলী',
      'ঋণ দেওয়া ও নেওয়ার সাধারণ নিয়মাবলী।',
    ),
    (
      '৩. ঋণদান নীতি',
      'ঋণ দেওয়ার আগে ঋণগ্রহীতার প্রয়োজন ও উদ্দেশ্য যাচাই করুন; একটি ঋণ চলমান থাকতে অন্য সদস্যের কাছ থেকে নতুন ঋণ নেওয়া যাবে না; কোনো সুদ বা অতিরিক্ত টাকা নয়।',
    ),
    (
      '৪. পরিচালনা নীতি',
      'সংগঠন পরিচালনার নিয়মাবলী।',
    ),
    (
      '৫. ঋণ প্রদানকারী/দাতা নীতি',
      'ঋণদাতার দায়িত্ব ও নিয়মাবলী।',
    ),
    (
      '৬. ঋণ গ্রহণকারী নীতি',
      'ঋণ নেওয়ার আগে সদস্যদের সাথে আলোচনা করুন; ওয়াদা করা সময়ের মধ্যে পরিশোধ করুন; সময়মতো পরিশোধ করতে না পারলে সদস্যদের জানান।',
    ),
    (
      '৭. সাক্ষী নীতি',
      'সাক্ষীকে উপস্থিত / অবগত থাকতে হবে।',
    ),
    (
      '৮. হিসাব রক্ষণ ও সংরক্ষণ নীতি',
      'হিসাব রাখা ও সংরক্ষণের নিয়মাবলী।',
    ),
  ];

  static const _members = [
    'মোঃ তৌফিকুল ইসলাম',
    'তামিম',
    'মোঃ জাহিদুল ইসলাম',
    'আশরাফুল ইসলাম নাদিম',
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const QardSectionHeader('আমাদের সদস্যবৃন্দ'),
        QardLedger(
          children: [
            for (final member in _members)
              ListTile(
                leading: PersonAvatar(member),
                title: Text(member),
              ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        const QardSectionHeader('নীতিমালা'),
        for (final (heading, summary) in _sections)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(heading,
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(summary),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: QardSpacing.item),
        Text(
          'নিয়ম সবার জন্য প্রযোজ্য; লঙ্ঘন হলে সদস্যদের সম্মিলিত সিদ্ধান্তে ব্যবস্থা নেওয়া হবে।',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withAlpha(153),
              ),
        ),
      ],
    );
  }
}
