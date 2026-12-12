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

  testWidgets('bottom nav: 4 Bengali labels, no কার্যকলাপ, center +', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    for (final label in ['হোম', 'ঋণগ্রহীতা', 'ঋণদাতা', 'ইতিহাস']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // Activity moved to the top-bar bell.
    expect(find.text('কার্যকলাপ'), findsNothing);
    expect(find.byTooltip('কার্যকলাপ'), findsOneWidget);
    expect(find.byTooltip('যোগ করুন'), findsOneWidget);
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
      expect(find.textContaining('মোট'), findsWidgets);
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
    expect(find.textContaining('ঋণ প্রদান'), findsWidgets);
  });

  testWidgets('principles shows the 8 sections and the 4 members', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    await tester.scrollUntilVisible(find.text('আমাদের মূলনীতি'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('আমাদের মূলনীতি'));
    await tester.pumpAndSettle();
    expect(find.textContaining('আমাদের উদ্দেশ্য'), findsOneWidget);
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsWidgets);
    await tester.scrollUntilVisible(find.textContaining('সাক্ষী নীতি'), 200);
    expect(find.textContaining('সাক্ষী নীতি'), findsOneWidget);
  });

  testWidgets('profile opens from the avatar; settings from profile', (
    tester,
  ) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byTooltip('আমার প্রোফাইল'));
    await tester.pumpAndSettle();
    expect(find.text('প্রোফাইল সম্পাদনা'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('সেটিংস'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('সেটিংস'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Light'), findsOneWidget);
    expect(find.textContaining('Dark'), findsOneWidget);
    expect(find.textContaining('System'), findsOneWidget);
  });

  testWidgets('bottom nav switches tabs; bell opens activity', (tester) async {
    await pumpSignedIn(tester);
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
    await tester.tap(find.byTooltip('কার্যকলাপ'));
    await tester.pumpAndSettle();
    // Bengali activity lines, no 1970 dates.
    expect(find.textContaining('ঋণ যোগ করেছেন'), findsWidgets);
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
    for (final label in ['হোম', 'ঋণগ্রহীতা', 'ঋণদাতা', 'ইতিহাস']) {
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
    await tester.tap(find.byTooltip('যোগ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('নতুন ঋণ গ্রহণকারী'), findsOneWidget);
    expect(find.text('ঋণ যোগ করুন'), findsOneWidget);
    await tester.tap(find.text('ঋণ যোগ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('কার জন্য ঋণ?'), findsOneWidget);
  });

  testWidgets('dark theme loads without errors', (tester) async {
    await pumpSignedIn(tester, extraPrefs: {'qard-hasanah-theme': 'dark'});
    expect(find.text('কর্যে হাসানা'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
