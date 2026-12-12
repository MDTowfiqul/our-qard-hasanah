// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/auth/auth_service.dart';
import 'package:qard_hasanah/i18n.dart';
import 'package:qard_hasanah/main.dart';
import 'package:qard_hasanah/principles_content.dart';
import 'package:qard_hasanah/seed.dart';
import 'package:qard_hasanah/store.dart';
import 'package:qard_hasanah/sync/workspace.dart';

import 'fakes.dart';

const _user = AuthUser(
  uid: 'u1',
  email: 'towfiq@example.com',
  displayName: 'Towfiqul',
);

Workspace _personal() => Workspace(
  id: 'w-personal',
  name: 'আমার হিসাব',
  kind: 'personal',
  inviteKey: '',
  adminUid: 'u1',
  members: {
    'u1': WorkspaceMember(
      uid: 'u1',
      name: 'Towfiqul',
      role: 'admin',
      joinedAt: 1,
    ),
  },
  createdAt: 1,
);

/// Pump signed in as admin of the test group (plus optionally a
/// personal space), with [persons]/[loans] preloaded into the group
/// cache. Returns the fakes for assertions.
Future<({FakeWorkspaceService workspaces, FakeBackupService backups})>
pumpRound3(
  WidgetTester tester, {
  bool withPersonal = false,
  bool withData = true,
}) async {
  langNotifier.value = 'en';
  final group = testGroupWorkspace();
  final workspaces = FakeWorkspaceService([
    group,
    if (withPersonal) _personal(),
  ]);
  final backups = FakeBackupService();
  final store = QardStore(
    persons: withData ? seedPersons() : [],
    loans: withData ? seedLoans() : [],
    storageKey: QardStore.keyForWorkspace(group.id),
  );
  SharedPreferences.setMockInitialValues({
    'qard-hasanah-onboarded': true,
    store.storageKey: store.exportJson(),
    if (withPersonal)
      QardStore.keyForWorkspace('w-personal'): QardStore(
        persons: [],
        loans: [],
        storageKey: QardStore.keyForWorkspace('w-personal'),
      ).exportJson(),
  });
  await tester.pumpWidget(
    QardHasanahApp(
      auth: FakeAuthService(_user),
      workspaces: workspaces,
      backups: backups,
    ),
  );
  await tester.pumpAndSettle();
  return (workspaces: workspaces, backups: backups);
}

Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => langNotifier.value = 'en');

  group('i18n', () {
    test('t() and helpers follow the language', () {
      expect(t('Home', 'হোম'), 'Home');
      expect(statusLabel('Done'), 'Done');
      expect(peopleCount(1), '1 person');
      expect(peopleCount(3), '3 people');
      langNotifier.value = 'bn';
      expect(t('Home', 'হোম'), 'হোম');
      expect(statusLabel('Done'), 'সম্পন্ন');
      expect(statusLabel('In progress'), 'চলমান');
      expect(peopleCount(3), '3 জন');
    });

    testWidgets('English default; Bengali switch renders Bengali UI', (
      tester,
    ) async {
      await pumpRound3(tester);
      expect(find.text('Borrowers'), findsOneWidget);
      expect(find.text('ঋণগ্রহীতা'), findsNothing);

      await openSettings(tester);
      await tester.tap(find.text('বাংলা'));
      await tester.pumpAndSettle();
      // Settings itself re-renders in Bengali.
      expect(find.text('ভাষা'), findsOneWidget);
      // The choice is persisted per device.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('qard-hasanah-lang'), 'bn');

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('ঋণগ্রহীতা'), findsOneWidget);
      expect(find.text('Borrowers'), findsNothing);
    });
  });

  group('principles', () {
    test('bundled default: 8 sections, both languages, references', () {
      expect(defaultPrinciples.length, 8);
      expect(defaultPrinciples.first.titleEn, contains('Our Purpose'));
      expect(defaultPrinciples.last.titleEn, contains('Record-Keeping'));
      for (final s in defaultPrinciples) {
        expect(s.titleBn, isNotEmpty);
        expect(s.bodyEn.length, greaterThan(200));
        expect(s.bodyBn.length, greaterThan(200));
      }
      final allEn = defaultPrinciples.map((s) => s.bodyEn).join('\n');
      for (final ref in [
        '2:282',
        '2:280',
        '2:245',
        '57:11',
        '64:17',
        '2:275',
        '3:130',
        'Muslim 3006',
        'Bukhari 2393',
      ]) {
        expect(allEn, contains(ref), reason: ref);
      }
    });

    test('workspace doc without principles stays compatible', () {
      final old = Workspace.fromJson({
        'id': 'w-old',
        'name': 'Old group',
        'kind': 'group',
        'inviteKey': 'K7M2QX',
        'adminUid': 'u1',
        'members': {
          'u1': {'name': 'Towfiqul', 'role': 'admin', 'joinedAt': 1},
        },
        'createdAt': 1,
      });
      expect(old.principles, isNull);
      expect(old.effectivePrinciples.length, 8);
      final edited = old.copyWith(
        principles: const [
          PrincipleSection(
            titleEn: 'Only section',
            titleBn: 'একমাত্র অনুচ্ছেদ',
            bodyEn: 'Body',
            bodyBn: 'লেখা',
          ),
        ],
      );
      final roundTripped = Workspace.fromJson(edited.toJson());
      expect(roundTripped.effectivePrinciples.single.titleEn, 'Only section');
    });

    testWidgets('admin edit persists and shows', (tester) async {
      // Tall viewport: the edit form is long and TextFields carry
      // inner scrollables that swallow drags.
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fakes = await pumpRound3(tester);
      await tester.scrollUntilVisible(find.text('Our Principles'), 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Our Principles'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      // First field is section 1's English title.
      await tester.enterText(find.byType(TextField).first, '1. Our Aim');
      await tester.ensureVisible(find.text('Save principles'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save principles'));
      await tester.pumpAndSettle();
      expect(find.text('1. Our Aim'), findsOneWidget);
      final stored = fakes.workspaces.workspaces.first.effectivePrinciples;
      expect(stored.first.titleEn, '1. Our Aim');
    });
  });

  group('backups', () {
    test('fake backup service round-trips create/list/delete', () async {
      final svc = FakeBackupService();
      final b = await svc.createBackup(
        'w1',
        isAdmin: true,
        uid: 'u1',
        name: 'Towfiqul',
        label: '',
        data: '{"version":1}',
      );
      expect((await svc.listBackups('w1', isAdmin: true)).single.id, b.id);
      await svc.deleteBackup('w1', b, isAdmin: true);
      expect(await svc.listBackups('w1', isAdmin: true), isEmpty);
    });

    testWidgets('Back up now creates a listed snapshot; no JSON wording', (
      tester,
    ) async {
      final fakes = await pumpRound3(tester);
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.text('Back up now'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(find.text('No online backups yet'), findsOneWidget);
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(find.text('Backup saved'), findsOneWidget);
      expect(fakes.backups.byWorkspace['w-group'], hasLength(1));
      // Labels say Backup/Restore — never the file type.
      expect(find.textContaining('JSON'), findsNothing);
      expect(find.text('Save backup file'), findsOneWidget);
      expect(find.text('Restore from file'), findsOneWidget);
    });

    testWidgets('restore auto-saves the current state first', (tester) async {
      final fakes = await pumpRound3(tester, withData: false);
      // A snapshot holding the sample data, while the group is empty.
      final sample = QardStore(
        persons: seedPersons(),
        loans: seedLoans(),
      ).exportJson();
      await fakes.backups.createBackup(
        'w-group',
        isAdmin: true,
        uid: 'u1',
        name: 'Towfiqul',
        label: 'Sample',
        data: sample,
      );
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.text('Sample'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Sample'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Backup restored'), findsOneWidget);
      // The pre-restore state (empty) was snapshotted first.
      final list = fakes.backups.byWorkspace['w-group']!;
      expect(list.length, 2);
      expect(list.first.label, contains('Before restore'));
      // Data arrived.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.people_outlined));
      await tester.pumpAndSettle();
      expect(find.text('তানভীর রবিন'), findsOneWidget);
    });

    testWidgets('file restore also auto-saves first', (tester) async {
      final fakes = await pumpRound3(tester, withData: false);
      final sample = QardStore(
        persons: seedPersons(),
        loans: seedLoans(),
      ).exportJson();
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.text('Restore from file'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Restore from file'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore from file'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, sample);
      await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Backup restored'), findsOneWidget);
      final list = fakes.backups.byWorkspace['w-group']!;
      expect(list.single.label, contains('Before restore'));
    });
  });

  group('groups', () {
    testWidgets('dropdown switcher lists groups and switches', (
      tester,
    ) async {
      await pumpRound3(tester, withPersonal: true);
      // Pill shows the group; tap opens the dropdown sheet.
      await tester.tap(find.text('আমাদের কর্যে হাসানা'));
      await tester.pumpAndSettle();
      expect(find.text('Switch group'), findsOneWidget);
      expect(find.text('My account'), findsOneWidget);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.text('My account'));
      await tester.pumpAndSettle();
      // Now in the personal space: pill + empty borrowers.
      expect(find.text('My account'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.people_outlined));
      await tester.pumpAndSettle();
      expect(find.text('তানভীর রবিন'), findsNothing);
    });

    testWidgets('group section: rename, regenerate key, remove member', (
      tester,
    ) async {
      final fakes = await pumpRound3(tester);
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.text('আমাদের কর্যে হাসানা'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('আমাদের কর্যে হাসানা'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('আমাদের কর্যে হাসানা'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Invite key: K7M2QX'), findsOneWidget);

      // Rename.
      await tester.tap(find.byTooltip('Rename group'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'New Group Name');
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await tester.pumpAndSettle();
      expect(find.text('New Group Name'), findsWidgets);
      expect(fakes.workspaces.workspaces.first.name, 'New Group Name');

      // Regenerate key.
      await tester.tap(find.text('Regenerate key'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Regenerate'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Invite key: K7M2QX'), findsNothing);
      expect(fakes.workspaces.workspaces.first.inviteKey, isNot('K7M2QX'));

      // Remove member.
      await tester.ensureVisible(find.text('Tamim'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove member'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(find.text('Tamim'), findsNothing);
      expect(fakes.workspaces.workspaces.first.members.length, 1);
    });

    testWidgets('admin deletes a group; app falls back to personal', (
      tester,
    ) async {
      final fakes = await pumpRound3(tester, withPersonal: true);
      await openSettings(tester);
      await tester.scrollUntilVisible(
        find.text('আমাদের কর্যে হাসানা'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('আমাদের কর্যে হাসানা'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('আমাদের কর্যে হাসানা'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Delete this group'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Delete this group'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete this group'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(fakes.workspaces.workspaces.length, 1);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My account'), findsOneWidget);
    });
  });

  test('no UI string mentions JSON (source scan)', () {
    final libDir = Directory('lib').existsSync()
        ? Directory('lib')
        : Directory('../lib');
    final offenders = <String>[];
    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      for (final line in entity.readAsLinesSync()) {
        final trimmed = line.trimLeft();
        if (trimmed.startsWith('//')) continue;
        if (!line.contains('JSON')) continue;
        // Code identifiers (importJson etc.) are fine; user-facing
        // strings are not.
        if (RegExp(r"'[^']*JSON[^']*'").hasMatch(line)) {
          offenders.add('${entity.path}: ${line.trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
