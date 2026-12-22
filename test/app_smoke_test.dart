import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mafqood/core/data/mock_data_provider.dart';
import 'package:mafqood/core/models/report_item.dart';
import 'package:mafqood/data/local/app_settings_manager.dart';
import 'package:mafqood/data/local/saved_account_manager.dart';
import 'package:mafqood/data/repositories/auth_repository.dart';
import 'package:mafqood/data/repositories/mafqood_repository.dart';
import 'package:mafqood/navigation/main_app_shell.dart';
import 'package:mafqood/screens/auth_profile_mahmoud/login_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/item_details_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/report_item_screen.dart';
import 'package:mafqood/screens/settings/settings_screen.dart';
import 'package:mafqood/screens/Yousef_Screens/admin_dashboard_screen.dart';

Future<Widget> _wrapWithProviders(Widget child, {bool asAdmin = true}) async {
  SharedPreferences.setMockInitialValues({});
  final settings = AppSettingsManager();
  final saved = SavedAccountManager();
  await Future.wait([settings.load(), saved.load()]);

  final user = asAdmin
      ? MockDataProvider.demoUsers.first
      : MockDataProvider.demoUsers[1];
  final auth = FakeAuthRepository(initialUser: user);
  final repo = FakeMafqoodRepository();

  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: settings),
      ChangeNotifierProvider.value(value: saved),
      Provider<AuthRepository>.value(value: auth),
      Provider<MafqoodRepository>.value(value: repo),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('MainAppShell renders Floating Pill Bottom Bar and tabs cleanly',
      (tester) async {
    await tester.pumpWidget(await _wrapWithProviders(const MainAppShell()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    expect(find.text('أخر حاجه'), findsOneWidget);
    expect(find.text('كله ›'), findsOneWidget);
    expect(find.byKey(const Key('floating_quick_report_btn')), findsOneWidget);

    for (final label in ['البحث', 'التطابقات', 'حسابي', 'الرئيسية']) {
      await tester.tap(find.text(label).last);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('LoginScreen and Forgot Password dialog open/close cleanly',
      (tester) async {
    await tester.pumpWidget(await _wrapWithProviders(const LoginScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    final forgotBtn = find.textContaining('نسيت كلمة المرور');
    expect(forgotBtn, findsOneWidget);
    await tester.ensureVisible(forgotBtn);
    await tester.tap(forgotBtn);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    final cancelBtn = find.text('إلغاء');
    expect(cancelBtn, findsOneWidget);
    await tester.tap(cancelBtn);
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
  });

  testWidgets('AdminDashboardScreen unlocks with backend hash check',
      (tester) async {
    await tester.pumpWidget(
      await _wrapWithProviders(const AdminDashboardScreen(), asAdmin: true),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    await tester.enterText(find.byType(TextField).first, 'Youssef#123');
    await tester.tap(find.text('فتح لوحة التحكم'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('لوحة الإدارة'), findsOneWidget);
  });

  test('Closing or deleting a report removes its matches', () async {
    final repo = FakeMafqoodRepository();
    final initialMatches = await repo.watchMatches().first;
    expect(initialMatches, isNotEmpty);

    final targetMatch = initialMatches.first;
    await repo.updateReportStatus(targetMatch.lostReportId, ReportStatus.found);
    final afterClose = await repo.watchMatches().first;
    expect(
      afterClose.any((m) => m.id == targetMatch.id),
      isFalse,
    );
  });

  testWidgets('ReportItemScreen locks to Lost when opened with initialType',
      (tester) async {
    await tester.pumpWidget(
      await _wrapWithProviders(
        const ReportItemScreen(initialType: ReportType.lost),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.text('بلاغ حاجة ضاعت منك • مفقود'), findsOneWidget);
    expect(find.text('لاقيت حاجة؟'), findsNothing);
  });

  testWidgets('SettingsScreen hides Saved Accounts and renders cleanly',
      (tester) async {
    await tester.pumpWidget(
      await _wrapWithProviders(const SettingsScreen()),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('الحسابات المحفوظة'), findsNothing);
  });

  testWidgets('Found report photo stays blurred in details and full zoom',
      (tester) async {
    final foundReport = ReportItem(
      id: 'found_blur_test',
      title: 'حافظة بطاقات',
      category: ItemCategory.wallet,
      color: 'أسود',
      location: 'مبنى أ',
      date: DateTime(2026, 12, 14),
      createdAt: DateTime(2026, 12, 14),
      description: 'موجودة في الاستعلامات',
      type: ReportType.found,
      status: ReportStatus.searching,
      userId: 'other_user',
      userName: 'أحمد',
      imageUrl:
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );

    await tester.pumpWidget(
      await _wrapWithProviders(ItemDetailsScreen(report: foundReport)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);

    // Hero image is blurred for Found reports
    expect(find.byType(ImageFiltered), findsOneWidget);
    expect(find.text('صورة مموهة'), findsOneWidget);

    // Open full photo zoom dialog and verify blur stays active
    await tester.tap(find.text('اضغط لتكبير الصورة'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.byType(Dialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(ImageFiltered),
      ),
      findsOneWidget,
    );
  });
}
