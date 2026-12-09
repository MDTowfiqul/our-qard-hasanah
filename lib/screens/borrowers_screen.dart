// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';

import '../cards.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/qard_components.dart';

/// Borrowers list: search by name/ordinal + Status filter chips.
/// Status is shown as `অবস্থা: <status>` (one Text widget) so the
/// filter chip labels stay the only bare `Done` / `In progress` /
/// `Not started` texts on the screen.
class BorrowersScreen extends StatefulWidget {
  const BorrowersScreen({
    super.key,
    required this.persons,
    required this.loans,
    required this.onOpenPerson,
  });

  final List<Person> persons;
  final List<Loan> loans;
  final void Function(Person) onOpenPerson;

  @override
  State<BorrowersScreen> createState() => _BorrowersScreenState();
}

class _BorrowersScreenState extends State<BorrowersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _filter = 'All';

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
    final shown = borrowers.where((p) {
      if (_filter != 'All' && p.status != _filter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return p.name.toLowerCase().contains(q) ||
          p.ordinalLabel.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'নাম খুঁজুন',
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
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final f in _filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: QardSpacing.item),
        Expanded(
          child: shown.isEmpty
              ? const SingleChildScrollView(
                  child: QardEmptyState(
                    icon: Icons.person_search_outlined,
                    message: 'কোনো ঋণ গ্রহণকারী পাওয়া যায়নি',
                    submessage: 'খোঁজ বা ফিল্টার বদলে আবার চেষ্টা করুন',
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: shown.length,
                  itemBuilder: (context, i) {
                    final person = shown[i];
                    final cards = CardCalculator.cardsFor(
                        person.id, widget.loans, today);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _borrowerTile(context, person, cards),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _borrowerTile(
      BuildContext context, Person person, CardResult cards) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        leading: PersonAvatar(person.name),
        title: Text(person.name),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${person.ordinalLabel}  •  অবস্থা: ${person.status}',
              overflow: TextOverflow.ellipsis,
            ),
            if (cards.red > 0 || cards.yellow > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: CardBadges(cards: cards),
              ),
          ],
        ),
        isThreeLine: cards.red > 0 || cards.yellow > 0,
        trailing: Text(
          person.totalTaka == null ? '—' : formatTaka(person.totalTaka!),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: scheme.onSurface,
              ),
        ),
        onTap: () => widget.onOpenPerson(person),
      ),
    );
  }
}
