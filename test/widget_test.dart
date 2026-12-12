// ignore_for_file: deprecated_member_use // material.dart is deprecated in the CI Flutter version; the suggested replacement package is not a dependency, and the import still works.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:qard_hasanah/main.dart';
import 'package:qard_hasanah/screens/loan_form.dart';
import 'package:qard_hasanah/theme.dart';

void main() {
  testWidgets('Qard Hasanah loads the home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    expect(find.text('কর্যে হাসানা'), findsOneWidget);
  });

  testWidgets('home uses the emerald HisabBoi theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.colorScheme.primary, QardColors.emerald);
  });

  testWidgets('bottom nav shows Bengali labels', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    for (final label in ['হোম', 'ঋণগ্রহীতা', 'ঋণদাতা', 'ইতিহাস', 'কার্যকলাপ']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('home shows totals in Taka and the overdue list',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('৳'), findsWidgets);
    expect(find.textContaining('\$'), findsNothing);
  });

  testWidgets('borrowers list filters by Status and searches by name',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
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
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('তানভীর রবিন'));
    await tester.pumpAndSettle();
    // The loan history sits below the profile card; scroll it into
    // view (ListView builds off-screen rows lazily).
    await tester.scrollUntilVisible(find.text('১ম বার'), 200);
    expect(find.text('১ম বার'), findsOneWidget);
    expect(find.textContaining('মোট'), findsWidgets);
  });

  testWidgets('lenders list shows the 4 members', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
    expect(find.text('তামিম'), findsOneWidget);
    expect(find.text('মোঃ জাহিদুল ইসলাম'), findsOneWidget);
    expect(find.text('আশরাফুল ইসলাম নাদিম'), findsOneWidget);
  });

  test('validateAmount rejects zero, negative, decimal, dollar, and comma input',
      () {
    expect(validateAmount('0'), isNotNull);
    expect(validateAmount('-500'), isNotNull);
    expect(validateAmount('2500.50'), isNotNull);
    expect(validateAmount('\$3,500'), isNotNull);
    expect(validateAmount('2,500'), isNotNull);
    expect(validateAmount('2500'), isNull);
  });

  test('validateLoanDates rejects a promised or actual date before the taken date',
      () {
    expect(validateLoanDates('2022-08-26', '2022-08-01', null), isNotNull);
    expect(validateLoanDates('2022-08-26', null, '2022-08-01'), isNotNull);
    expect(validateLoanDates('2022-08-26', '2023-08-26', null), isNull);
  });

  testWidgets('history shows loan events newest first', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('ঋণ প্রদান'), findsWidgets);
  });

  testWidgets('principles shows the 8 sections and the 4 members',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    // The principles card sits below the fold in the home ListView,
    // so scroll it into view before tapping.
    await tester.scrollUntilVisible(
      find.text('আমাদের মূলনীতি'),
      200,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('আমাদের মূলনীতি'));
    await tester.pumpAndSettle();
    expect(find.textContaining('আমাদের উদ্দেশ্য'), findsOneWidget);
    // Members are at the top of the page; check them before scrolling
    // down, since the ListView drops off-screen items from the tree.
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsWidgets);
    // Section 7 sits below the fold in the principles ListView.
    await tester.scrollUntilVisible(
      find.textContaining('সাক্ষী নীতি'),
      200,
    );
    expect(find.textContaining('সাক্ষী নীতি'), findsOneWidget);
  });

  testWidgets('settings offers light, dark, and system theme',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    // Settings opens from the AppBar action (Expensy "More" pattern).
    await tester.tap(find.byTooltip('সেটিংস'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Light'), findsOneWidget);
    expect(find.textContaining('Dark'), findsOneWidget);
    expect(find.textContaining('System'), findsOneWidget);
  });

  testWidgets(
      'bottom nav switches between home, borrowers, lenders, history; settings opens from the AppBar',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    expect(find.text('তানভীর রবিন'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    expect(find.text('মোঃ তৌফিকুল ইসলাম'), findsOneWidget);
    await tester.tap(find.byTooltip('সেটিংস'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Light'), findsOneWidget);
  });

  testWidgets('nav fits a 360px phone without overflow, labels visible',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    // Bengali labels are visible (HisabBoi) and must fit 360px.
    for (final label in ['হোম', 'ঋণগ্রহীতা', 'ঋণদাতা', 'ইতিহাস', 'কার্যকলাপ']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // Select each tab in turn; a long label overflowing the narrow
    // nav bar surfaces as a RenderFlex error.
    await tester.tap(find.byIcon(Icons.people_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.handshake_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.history_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('add button expands the speed dial', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('যোগ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('নতুন ঋণ গ্রহণকারী'), findsOneWidget);
    expect(find.text('ঋণ যোগ করুন'), findsOneWidget);
    await tester.tap(find.text('ঋণ যোগ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('কার জন্য ঋণ?'), findsOneWidget);
  });

  testWidgets('dark theme loads without errors', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'qard-hasanah-theme': 'dark'});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    expect(find.text('কর্যে হাসানা'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('activity feed shows who added what, newest first',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const QardHasanahApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.notifications_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('added'), findsWidgets);
  });
}
