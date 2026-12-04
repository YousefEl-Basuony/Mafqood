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
import 'package:mafqood/screens/login_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/report_item_screen.dart';
import 'package:mafqood/screens/smart_yousef/admin_dashboard_screen.dart';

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

    expect(find.text('آخر حاجات'), findsOneWidget);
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
}
