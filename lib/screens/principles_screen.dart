// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../i18n.dart';
import '../principles_content.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Our Principles (আমাদের মূলনীতি), Round 3: the 8 sections written
/// in full with Qur'an/hadith references, in the UI language. The
/// workspace admin may edit the text (stored per workspace); members
/// read only. The member list is the workspace's real members.
class PrinciplesScreen extends StatefulWidget {
  const PrinciplesScreen({
    super.key,
    required this.sections,
    required this.memberNames,
    this.isAdmin = false,
    this.onSave,
  });

  final List<PrincipleSection> sections;
  final List<String> memberNames;
  final bool isAdmin;

  /// Admin only: persist an edited principles list.
  final Future<void> Function(List<PrincipleSection>)? onSave;

  @override
  State<PrinciplesScreen> createState() => _PrinciplesScreenState();
}

class _PrinciplesScreenState extends State<PrinciplesScreen> {
  late List<PrincipleSection> _sections = widget.sections;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        QardSectionHeader(t('Our members', 'আমাদের সদস্যরা')),
        QardLedger(
          children: [
            for (final member in widget.memberNames)
              ListTile(
                leading: PersonAvatar(member),
                title: Text(member),
              ),
          ],
        ),
        const SizedBox(height: QardSpacing.section),
        Row(
          children: [
            Expanded(
              child: QardSectionHeader(t('Principles', 'মূলনীতি')),
            ),
            if (widget.isAdmin && widget.onSave != null)
              TextButton.icon(
                onPressed: () async {
                  final edited =
                      await Navigator.of(context).push<List<PrincipleSection>>(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(
                              title: Text(
                                t('Edit principles', 'মূলনীতি সম্পাদনা'),
                              ),
                            ),
                            body: PrinciplesEditScreen(sections: _sections),
                          ),
                        ),
                      );
                  if (edited != null) {
                    await widget.onSave!(edited);
                    if (mounted) setState(() => _sections = edited);
                  }
                },
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(t('Edit', 'সম্পাদনা')),
              ),
          ],
        ),
        for (final section in _sections)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isBn ? section.titleBn : section.titleEn,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    for (final para in (isBn
                            ? section.bodyBn
                            : section.bodyEn)
                        .split('\n\n')) ...[
                      Text(para),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: QardSpacing.item),
        Text(
          t(
            'These rules apply to everyone; violations are handled by '
                'the members\' collective decision.',
            'নিয়ম সবার জন্য প্রযোজ্য; লঙ্ঘন হলে সদস্যদের সম্মিলিত সিদ্ধান্তে ব্যবস্থা নেওয়া হবে।',
          ),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
          ),
        ),
      ],
    );
  }
}

/// Admin editor for the principles text: every section's title and
/// body in both languages. Returns the edited list on save.
class PrinciplesEditScreen extends StatefulWidget {
  const PrinciplesEditScreen({super.key, required this.sections});

  final List<PrincipleSection> sections;

  @override
  State<PrinciplesEditScreen> createState() => _PrinciplesEditScreenState();
}

class _PrinciplesEditScreenState extends State<PrinciplesEditScreen> {
  late final List<
    ({
      TextEditingController titleEn,
      TextEditingController titleBn,
      TextEditingController bodyEn,
      TextEditingController bodyBn,
    })
  >
  _controllers = [
    for (final s in widget.sections)
      (
        titleEn: TextEditingController(text: s.titleEn),
        titleBn: TextEditingController(text: s.titleBn),
        bodyEn: TextEditingController(text: s.bodyEn),
        bodyBn: TextEditingController(text: s.bodyBn),
      ),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.titleEn.dispose();
      c.titleBn.dispose();
      c.bodyEn.dispose();
      c.bodyBn.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        Text(
          t(
            'Edit the principles for this group. Both languages are '
                'shown to members according to their language setting.',
            'এই দলের মূলনীতি সম্পাদনা করুন। সদস্যরা তাদের ভাষা সেটিং অনুযায়ী দুটি ভাষার যেকোনো একটি দেখবেন।',
          ),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface.withAlpha(153),
          ),
        ),
        const SizedBox(height: QardSpacing.section),
        for (var i = 0; i < _controllers.length; i++) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    t('Section ${i + 1}', 'অনুচ্ছেদ ${bnDigits(i + 1)}'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controllers[i].titleEn,
                    decoration: InputDecoration(
                      labelText: t('Title (English)', 'শিরোনাম (ইংরেজি)'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controllers[i].bodyEn,
                    maxLines: 8,
                    decoration: InputDecoration(
                      labelText: t('Text (English)', 'লেখা (ইংরেজি)'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controllers[i].titleBn,
                    decoration: InputDecoration(
                      labelText: t('Title (Bengali)', 'শিরোনাম (বাংলা)'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _controllers[i].bodyBn,
                    maxLines: 8,
                    decoration: InputDecoration(
                      labelText: t('Text (Bengali)', 'লেখা (বাংলা)'),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: QardSpacing.item),
        ],
        FilledButton(
          onPressed: () {
            Navigator.pop(context, [
              for (final c in _controllers)
                PrincipleSection(
                  titleEn: c.titleEn.text.trim(),
                  titleBn: c.titleBn.text.trim(),
                  bodyEn: c.bodyEn.text.trim(),
                  bodyBn: c.bodyBn.text.trim(),
                ),
            ]);
          },
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: Text(t('Save principles', 'মূলনীতি সংরক্ষণ করুন')),
        ),
      ],
    );
  }
}
