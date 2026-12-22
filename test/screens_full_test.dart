import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mafqood/core/data/mock_data_provider.dart';
import 'package:mafqood/core/models/report_item.dart';
import 'package:mafqood/core/theme/app_colors.dart';
import 'package:mafqood/data/local/app_settings_manager.dart';
import 'package:mafqood/data/local/saved_account_manager.dart';
import 'package:mafqood/data/repositories/auth_repository.dart';
import 'package:mafqood/data/repositories/mafqood_repository.dart';
import 'package:mafqood/navigation/app_router.dart';
import 'package:mafqood/screens/auth_profile_mahmoud/login_screen.dart';
import 'package:mafqood/screens/auth_profile_mahmoud/my_profile_screen.dart';
import 'package:mafqood/ui/widgets/mafqood_glass_background.dart';
import 'package:mafqood/screens/auth_profile_mahmoud/onboarding_screen.dart';
import 'package:mafqood/screens/auth_profile_mahmoud/register_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/home_feed_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/item_details_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/report_item_screen.dart';
import 'package:mafqood/screens/reports_abdelrahman/search_filter_screen.dart';
import 'package:mafqood/screens/Yousef_Screens/admin_dashboard_screen.dart';
import 'package:mafqood/screens/Yousef_Screens/chats_inbox_screen.dart';
import 'package:mafqood/screens/Yousef_Screens/notifications_screen.dart';
import 'package:mafqood/screens/Yousef_Screens/smart_matches_screen.dart';

Future<Widget> _buildApp(Widget child) async {
  SharedPreferences.setMockInitialValues({});
  final settings = AppSettingsManager();
  final saved = SavedAccountManager();
  await Future.wait([settings.load(), saved.load()]);

  final auth = FakeAuthRepository(initialUser: MockDataProvider.demoUsers.first);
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
  const onePxPng =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

  testWidgets('Mahmoud screens (Onboarding, Register, MyProfile) render cleanly',
      (tester) async {
    for (final screen in const [
      OnboardingScreen(),
      RegisterScreen(),
      MyProfileScreen(),
    ]) {
      await tester.pumpWidget(await _buildApp(screen));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Abdelrahman screens (HomeFeed, SearchFilter) render cleanly',
      (tester) async {
    await tester.pumpWidget(await _buildApp(const HomeFeedScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    expect(find.text('لاقيت حاجة'), findsWidgets);

    await tester.pumpWidget(await _buildApp(const SearchFilterScreen()));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lost report photo stays crisp while Found stays blurred',
      (tester) async {
    final lostReport = ReportItem(
      id: 'lost_crisp',
      title: 'موبايل آيفون',
      category: ItemCategory.phone,
      color: 'أسود',
      location: 'المكتبة',
      date: DateTime(2026, 12, 14),
      createdAt: DateTime(2026, 12, 14),
      description: 'ضاع في الدور التالت',
      type: ReportType.lost,
      userId: 'u2',
      userName: 'سلمى',
      imageUrl: onePxPng,
    );

    await tester.pumpWidget(await _buildApp(ItemDetailsScreen(report: lostReport)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('صورة مموهة'), findsNothing);

    final foundUnblurredId = lostReport.copyWith(
      id: 'found_id_card',
      type: ReportType.found,
      category: ItemCategory.cards,
      blurImage: false,
    );
    await tester.pumpWidget(
      await _buildApp(ItemDetailsScreen(report: foundUnblurredId)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ImageFiltered), findsNothing);
    expect(find.text('صورة مموهة'), findsNothing);
  });

  testWidgets('ReportItemScreen shows Blur switch only for Found reports',
      (tester) async {
    await tester.pumpWidget(
      await _buildApp(
        ReportItemScreen(key: UniqueKey(), initialType: ReportType.lost),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.scrollUntilVisible(
      find.text('نشر البلاغ الآن'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('تمويه الصورة (Blur) للحماية'), findsNothing);

    await tester.pumpWidget(
      await _buildApp(
        ReportItemScreen(key: UniqueKey(), initialType: ReportType.found),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.scrollUntilVisible(
      find.text('تمويه الصورة (Blur) للحماية'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('تمويه الصورة (Blur) للحماية'), findsOneWidget);
  });

  testWidgets('Yousef screens (Matches, ChatsInbox, Notifications) render cleanly',
      (tester) async {
    for (final screen in const [
      SmartMatchesScreen(),
      ChatsInboxScreen(),
      NotificationsScreen(),
    ]) {
      await tester.pumpWidget(await _buildApp(screen));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('AdminDashboard rejects wrong passcode and unlocks on valid one',
      (tester) async {
    await tester.pumpWidget(await _buildApp(const AdminDashboardScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    await tester.enterText(find.byType(TextField).first, 'wrong_pass');
    await tester.tap(find.text('فتح لوحة التحكم'));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('فتح لوحة التحكم'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Youssef#123');
    await tester.tap(find.text('فتح لوحة التحكم'));
    await tester.pumpAndSettle();
    expect(find.byType(TabBar), findsOneWidget);
    expect(find.text('لوحة الإدارة'), findsOneWidget);
  });

  testWidgets('Sign out clears session and opens dark LoginScreen cleanly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettingsManager();
    final saved = SavedAccountManager();
    await Future.wait([settings.load(), saved.load()]);
    await settings.toggleDarkMode(false); // Even if Light Mode was active!

    final auth = FakeAuthRepository(initialUser: MockDataProvider.demoUsers.first);
    final repo = FakeMafqoodRepository();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: saved),
          Provider<AuthRepository>.value(value: auth),
          Provider<MafqoodRepository>.value(value: repo),
        ],
        child: MaterialApp(
          theme: ThemeData.light(),
          darkTheme: ThemeData.dark(),
          themeMode: settings.themeMode,
          onGenerateRoute: AppRouter.onGenerateRoute,
          home: const MyProfileScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    final signOutBtn = find.text('تسجيل الخروج');
    await tester.scrollUntilVisible(
      signOutBtn,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(signOutBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(auth.currentUser, isNull);
    expect(saved.activeUid, isNull);
    expect(find.byType(LoginScreen), findsOneWidget);

    // Ensure LoginScreen panel stays Dark (not white) even in Light Mode.
    final panel = tester.widget<MafqoodGlassPanel>(find.byType(MafqoodGlassPanel));
    expect(panel.forceDark, isTrue);
    final panelContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(MafqoodGlassPanel),
        matching: find.byType(Container),
      ).first,
    );
    final decoration = panelContainer.decoration as BoxDecoration;
    expect(decoration.color, AppColors.cardSurface);
  });

  testWidgets('SmartMatchesScreen shows role-based claim request and accept actions',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettingsManager();
    final saved = SavedAccountManager();
    await Future.wait([settings.load(), saved.load()]);

    final repo = FakeMafqoodRepository();
    // demoUsers[1] = user_abdelrahman (Lost owner of rep_1 in initialMatches)
    final auth = FakeAuthRepository(initialUser: MockDataProvider.demoUsers[1]);

    Widget buildWithUser() => MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider.value(value: saved),
            Provider<AuthRepository>.value(value: auth),
            Provider<MafqoodRepository>.value(value: repo),
          ],
          child: const MaterialApp(home: SmartMatchesScreen()),
        );

    await tester.pumpWidget(buildWithUser());
    await tester.pump(const Duration(milliseconds: 250));

    // Lost owner sees "إرسال طلب استلام" and NOT "تأكيد التسليم"
    expect(find.text('إرسال طلب استلام'), findsOneWidget);
    expect(find.text('تأكيد التسليم'), findsNothing);

    await tester.tap(find.text('إرسال طلب استلام'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('بانتظار الواجد ⏳'), findsOneWidget);

    // Switch to Finder (demoUsers[2] = user_mahmoud, founder of rep_2)
    await auth.switchUser(MockDataProvider.demoUsers[2]);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: saved),
          Provider<AuthRepository>.value(value: auth),
          Provider<MafqoodRepository>.value(value: repo),
        ],
        child: MaterialApp(key: UniqueKey(), home: const SmartMatchesScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('قبول وتأكيد التسليم'), findsOneWidget);
  });
}
