// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../i18n.dart';
import '../models.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Borrowers list (HisabBoi Transactions layout): serif header with
/// a "+ যোগ করুন" pill, three summary cards, search, Status filter
/// chips, then ONE white card with divider rows. Status is shown as
/// `অবস্থা: <status>` (one Text widget) so the filter chip labels
/// stay the only bare `Done` / `In progress` / `Not started` texts.
class BorrowersScreen extends StatefulWidget {
  const BorrowersScreen({
    super.key,
    required this.persons,
    required this.loans,
    required this.onOpenPerson,
    this.onAddBorrower,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;
  final VoidCallback? onAddBorrower;

  @override
  State<BorrowersScreen> createState() => _BorrowersScreenState();
}

class _BorrowersScreenState extends State<BorrowersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _filter = 'All';

  // Filter values are the stored statuses; only the 'All' chip gets
  // a Bengali label.
  static const _filters = ['All', 'Done', 'In progress', 'Not started'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final borrowers =
        widget.persons.where((p) => p.isBorrower).toList(growable: false);
    final summary = borrowerSummary(widget.persons, widget.loans, today);
    final shown = borrowers.where((p) {
      if (_filter != 'All' && p.status != _filter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.ordinalLabel.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        QardScreenHeader(
          title: t('Borrowers', 'ঋণগ্রহীতা'),
          subtitle: t(
            '${borrowers.length} borrowers',
            '${bnDigits(borrowers.length)} জন ঋণগ্রহীতা',
          ),
          actionLabel: t('Add', 'যোগ করুন'),
          onAction: widget.onAddBorrower,
        ),
        const SizedBox(height: QardSpacing.item),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: QardSummaryCard(
                label: t('Outstanding', 'বাকি আছে'),
                value: formatTaka(summary.outstanding),
                icon: Icons.north_east,
                color: summary.outstanding > 0
                    ? QardColors.danger
                    : QardColors.emerald,
              ),
            ),
            const SizedBox(width: QardSpacing.tight),
            Expanded(
              child: QardSummaryCard(
                label: t('Total repaid', 'মোট পরিশোধ'),
                value: formatTaka(summary.repaid),
                icon: Icons.south_west,
                color: QardColors.emerald,
              ),
            ),
            const SizedBox(width: QardSpacing.tight),
            Expanded(
              child: QardSummaryCard(
                label: t('Overdue', 'বকেয়া'),
                value: peopleCount(summary.overduePeople),
                icon: Icons.schedule,
                color: summary.overduePeople > 0
                    ? QardColors.warning
                    : QardColors.emerald,
              ),
            ),
          ],
        ),
        const SizedBox(height: QardSpacing.item),
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: t('Search by name', 'নাম দিয়ে খুঁজুন'),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        const SizedBox(height: QardSpacing.tight),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f == 'All' ? t('All', 'সব') : statusLabel(f)),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: QardSpacing.item),
        if (shown.isEmpty)
          QardLedger(
            children: [
              QardEmptyState(
                icon: Icons.person_search_outlined,
                message: t('No borrowers found', 'কোনো ঋণগ্রহীতা পাওয়া যায়নি'),
                submessage: t(
                  'Try a different search or filter',
                  'খোঁজ বা ফিল্টার বদলে আবার চেষ্টা করুন',
                ),
              ),
            ],
          )
        else
          QardLedger(
            children: [
              for (final person in shown)
                _borrowerTile(
                  context,
                  person,
                  CardCalculator.cardsFor(person.id, widget.loans, today),
                ),
            ],
          ),
      ],
    );
  }

  Widget _borrowerTile(
      BuildContext context, Person person, CardResult cards) {
    final scheme = Theme.of(context).colorScheme;
    final hasCards = cards.red > 0 || cards.yellow > 0;
    return ListTile(
      leading: PersonAvatar(person.name),
      title: Text(person.name, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${person.ordinalLabel}  •  ${t('Status', 'অবস্থা')}: ${statusLabel(person.status)}',
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            person.totalTaka == null ? '—' : formatTaka(person.totalTaka!),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: hasCards ? QardColors.danger : scheme.onSurface,
                ),
          ),
          if (hasCards) ...[
            const SizedBox(height: 2),
            CardBadges(cards: cards),
          ],
        ],
      ),
      onTap: () => widget.onOpenPerson(person),
    );
  }
}
