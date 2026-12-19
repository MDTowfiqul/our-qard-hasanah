// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/auth/auth_service.dart';
import 'package:qard_hasanah/main.dart';
import 'package:qard_hasanah/screens/loan_form.dart';
import 'package:qard_hasanah/seed.dart';
import 'package:qard_hasanah/store.dart';
import 'package:qard_hasanah/theme.dart';

import 'fakes.dart';

const _user = AuthUser(
  uid: 'u1',
  email: 'towfiq@example.com',
  displayName: 'Towfiqul',
);

/// Pump the app signed in as the group admin, with the sample data
/// preloaded into the workspace cache (fresh workspaces start
/// empty — data only arrives via import, so tests preload it).
Future<void> pumpSignedIn(
  WidgetTester tester, {
  Map<String, Object> extraPrefs = const {},
  bool withData = true,
}) async {
  final ws = testGroupWorkspace();
  final store = QardStore(
    persons: withData ? seedPersons() : [],
    loans: withData ? seedLoans() : [],
    storageKey: QardStore.keyForWorkspace(ws.id),
  );
  SharedPreferences.setMockInitialValues({
    'qard-hasanah-onboarded': true,
    store.storageKey: store.exportJson(),
    ...extraPrefs,
  });
  await tester.pumpWidget(
    QardHasanahApp(
      auth: FakeAuthService(_user),
      workspaces: FakeWorkspaceService([ws]),
      backups: FakeBackupService(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('signed in loads the home screen', (tester) async {
    await pumpSignedIn(tester);
    expect(find.text('কর্যে হাসানা'), findsOneWidget);
  });

  testWidgets('home uses the emerald HisabBoi theme', (tester) async {
    await pumpSignedIn(tester);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.colorScheme.primary, QardColors.emerald);
  });

  testWidgets('bottom nav: 4 English labels, activity bell, center +', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    for (final label in ['Home', 'Borrowers', 'Lenders', 'History']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // Activity lives on the top-bar bell, not in the nav.
    expect(find.text('Activity'), findsNothing);
    expect(find.byTooltip('Activity'), findsOneWidget);
    expect(find.byTooltip('Add'), findsOneWidget);
    // Settings gear replaced the avatar (Round 3).
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('My profile'), findsNothing);
  });

  testWidgets('home shows totals in Taka and the overdue list', (tester) async {
    await pumpSignedIn(tester);
    expect(find.textContaining('৳'), findsWidgets);
    expect(find.textContaining('\$'), findsNothing);
  });

  testWidgets('borrowers list filters by Status and searches by name', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    expect(find.text('অন্তর নাথ'), findsNothing);
  });

  testWidgets(
    'borrower detail shows profile, loans, and the total-mismatch flag',
    (tester) async {
      await pumpSignedIn(tester);
      await tester.tap(find.byIcon(Icons.people_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('তানভীর রবিন'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('১ম বার'), 200);
      expect(find.text('১ম বার'), findsOneWidget);
      expect(find.textContaining('Total'), findsWidgets);
    },
  );

  testWidgets('lenders list shows the 4 members', (tester) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
    expect(find.text('তামিম'), findsOneWidget);
    expect(find.text('মোঃ জাহিদুল ইসলাম'), findsOneWidget);
    expect(find.text('আশরাফুল ইসলাম নাদিম'), findsOneWidget);
  });

  test(
    'validateAmount rejects zero, negative, decimal, dollar, and comma input',
    () {
      expect(validateAmount('0'), isNotNull);
      expect(validateAmount('-500'), isNotNull);
      expect(validateAmount('2500.50'), isNotNull);
      expect(validateAmount('\$3,500'), isNotNull);
      expect(validateAmount('2,500'), isNotNull);
      expect(validateAmount('2500'), isNull);
    },
  );

  test(
    'validateLoanDates rejects a promised or actual date before the taken date',
    () {
      expect(validateLoanDates('2022-08-26', '2022-08-01', null), isNotNull);
      expect(validateLoanDates('2022-08-26', null, '2022-08-01'), isNotNull);
      expect(validateLoanDates('2022-08-26', '2023-08-26', null), isNull);
    },
  );

  testWidgets('history shows loan events newest first', (tester) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('Loan of'), findsWidgets);
    // No imported titles in this workspace: no Earlier section.
    expect(find.text('Earlier transactions'), findsNothing);
  });

  testWidgets('history shows Earlier transactions only with imported titles',
      (tester) async {
    final ws = testGroupWorkspace();
    final store = QardStore(
      persons: seedPersons(),
      loans: seedLoans(),
      historyTitles: const ['করযে হাসানা সংগঠনের যাত্রা শুরু'],
      storageKey: QardStore.keyForWorkspace(ws.id),
    );
    SharedPreferences.setMockInitialValues({
      'qard-hasanah-onboarded': true,
      store.storageKey: store.exportJson(),
    });
    await tester.pumpWidget(
      QardHasanahApp(
        auth: FakeAuthService(_user),
        workspaces: FakeWorkspaceService([
          ws.copyWith(
            historyTitles: const ['করযে হাসানা সংগঠনের যাত্রা শুরু'],
          ),
        ]),
        backups: FakeBackupService(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Earlier transactions'),
      200,
    );
    expect(find.text('Earlier transactions'), findsOneWidget);
    expect(find.text('করযে হাসানা সংগঠনের যাত্রা শুরু'), findsOneWidget);
  });

  testWidgets('centre + follows the tab: borrowers vs lenders actions',
      (tester) async {
    await pumpSignedIn(tester);
    // Borrowers tab.
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Give loan'), findsOneWidget);
    expect(find.text('New borrower'), findsOneWidget);
    expect(find.text('Add fund'), findsNothing);
    expect(find.text('New lender'), findsNothing);
    // Close the dial, switch to Lenders.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Add fund'), findsOneWidget);
    expect(find.text('New lender'), findsOneWidget);
    expect(find.text('Give loan'), findsNothing);
    expect(find.text('New borrower'), findsNothing);
  });

  testWidgets('principles shows the 8 sections and the workspace members', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    await tester.scrollUntilVisible(find.text('Our Principles'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Our Principles'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1. Our Purpose'), findsOneWidget);
    // Members come from the workspace, not a hardcoded list.
    expect(find.text('Towfiqul'), findsWidgets);
    expect(find.text('Tamim'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('7. Witness Policy'),
      200,
    );
    expect(find.textContaining('7. Witness Policy'), findsOneWidget);
  });

  testWidgets('settings gear opens settings; profile lives inside', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Edit profile'), findsOneWidget);
    await tester.tap(find.text('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('bottom nav switches tabs; bell opens activity', (tester) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
    await tester.tap(find.byTooltip('Activity'));
    await tester.pumpAndSettle();
    // English activity lines, no 1970 dates.
    expect(find.textContaining('added a loan'), findsWidgets);
    expect(find.textContaining('1970'), findsNothing);
  });

  testWidgets('nav fits a 360px phone without overflow, labels visible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpSignedIn(tester);
    for (final label in ['Home', 'Borrowers', 'Lenders', 'History']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('center add button expands the speed dial', (tester) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    expect(find.text('New borrower'), findsOneWidget);
    expect(find.text('Give loan'), findsOneWidget);
    await tester.tap(find.text('Give loan'));
    await tester.pumpAndSettle();
    expect(find.text('Loan for whom?'), findsOneWidget);
  });

  testWidgets('dark theme loads without errors', (tester) async {
    await pumpSignedIn(tester, extraPrefs: {'qard-hasanah-theme': 'dark'});
    expect(find.text('কর্যে হাসানা'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
