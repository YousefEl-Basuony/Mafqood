import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/local/app_settings_manager.dart';
import 'data/local/saved_account_manager.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/mafqood_repository.dart';
import 'data/services/push_notification_service.dart';
import 'navigation/app_router.dart';
import 'navigation/app_routes.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settingsManager = AppSettingsManager();
  final savedAccountManager = SavedAccountManager();
  await Future.wait([
    settingsManager.load(),
    savedAccountManager.load(),
  ]);

  bool firebaseReady = false;
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 3));
    firebaseReady = true;
  } catch (_) {
    firebaseReady = false;
  }

  final AuthRepository authRepository = firebaseReady
      ? FirebaseAuthRepository()
      : FakeAuthRepository(initialUser: savedAccountManager.activeAccount);
  // Instant synchronous hydration from cached FirebaseAuth / SavedAccount so UI renders immediately.
  authRepository.hydrateSync(savedAccountManager.activeAccount);

  final MafqoodRepository mafqoodRepository =
      firebaseReady ? FirebaseMafqoodRepository() : FakeMafqoodRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settingsManager),
        ChangeNotifierProvider.value(value: savedAccountManager),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<MafqoodRepository>.value(value: mafqoodRepository),
      ],
      child: const MafqoodApp(),
    ),
  );

  // Warm up network profile sync & FCM after first frame so startup is instant.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(
      _warmUpServices(
        authRepository: authRepository,
        savedAccountManager: savedAccountManager,
        settingsManager: settingsManager,
        firebaseReady: firebaseReady,
      ),
    );
  });
}

Future<void> _warmUpServices({
  required AuthRepository authRepository,
  required SavedAccountManager savedAccountManager,
  required AppSettingsManager settingsManager,
  required bool firebaseReady,
}) async {
  try {
    final restored = await authRepository.restoreSession();
    if (restored != null) {
      await savedAccountManager.saveAccount(restored);
      await authRepository.setPresence(isOnline: true);
    }
  } catch (_) {}

  try {
    await PushNotificationService.instance.initialize(
      navigatorKey: _rootNavigatorKey,
      notificationsEnabled: settingsManager.notificationsEnabled,
      isArabic: settingsManager.isArabic,
      firebaseReady: firebaseReady,
    );
    await PushNotificationService.instance.syncUserToken(
      authRepository.currentUser?.uid,
    );
    authRepository.authStateChanges.listen((user) {
      PushNotificationService.instance.syncUserToken(user?.uid);
      if (user != null) {
        authRepository.setPresence(isOnline: true);
      }
    });
  } catch (_) {}
}

class MafqoodApp extends StatefulWidget {
  const MafqoodApp({super.key});

  @override
  State<MafqoodApp> createState() => _MafqoodAppState();
}

class _MafqoodAppState extends State<MafqoodApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final auth = context.read<AuthRepository>();
    if (auth.currentUser == null) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(auth.setPresence(isOnline: true));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      unawaited(auth.setPresence(isOnline: false));
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettingsManager>();

    return MaterialApp(
      navigatorKey: _rootNavigatorKey,
      title: 'مفقود | Mafqood',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: settings.themeMode,
      locale: settings.locale,
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      initialRoute: AppRoutes.splash,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
