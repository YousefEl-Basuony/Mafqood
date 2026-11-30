import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../navigation/app_routes.dart';
import '../ui/widgets/mafqood_logo.dart';

/// Arabic RTL login screen with email/password inputs and navigation to
/// [MyProfileScreen] or [RegisterScreen].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _navigateToProfile() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.myProfile);
  }

  void _navigateToRegister() {
    Navigator.of(context).pushNamed(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textTheme = theme.textTheme;
    final subtitleColor =
        isDark ? AppColors.textLightSecondary : AppColors.textDarkSecondary;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: MafqoodLogo(
                        size: 64,
                        backgroundColor: AppColors.navyPrimary,
                        iconColor: Colors.white,
                        accentColor: AppColors.turquoiseDark,
                        badgeBorderColor: theme.scaffoldBackgroundColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'مفقود Mafqood',
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(
                        color: isDark
                            ? AppColors.turquoiseLight
                            : AppColors.turquoiseDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'تسجيل الدخول',
                      textAlign: TextAlign.center,
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'أهلاً بعودتك! سجّل دخولك لمتابعة بلاغاتك والتواصل بأمان.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        hintText: 'name@example.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _navigateToProfile(),
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        hintText: '••••••••',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(
                              () => _obscurePassword = !_obscurePassword,
                            );
                          },
                          tooltip: _obscurePassword
                              ? 'إظهار كلمة المرور'
                              : 'إخفاء كلمة المرور',
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: _navigateToProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.turquoiseDark,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('تسجيل الدخول'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'ليس لديك حساب؟',
                          style: textTheme.bodyMedium?.copyWith(
                            color: subtitleColor,
                          ),
                        ),
                        TextButton(
                          onPressed: _navigateToRegister,
                          child: Text(
                            'إنشاء حساب جديد',
                            style: textTheme.titleSmall?.copyWith(
                              color: isDark
                                  ? AppColors.turquoiseLight
                                  : AppColors.turquoiseDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
