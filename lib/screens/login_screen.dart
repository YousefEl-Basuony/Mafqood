import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../navigation/app_routes.dart';
import '../ui/widgets/mafqood_glass_background.dart';
import '../ui/widgets/mafqood_logo.dart';

/// Arabic RTL login screen with staggered entrance animations and navigation
/// to [MyProfileScreen] or [RegisterScreen].
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final AnimationController _animController;
  late final AnimationController _logoFloatCtrl;
  bool _obscurePassword = true;
  bool _btnPressed = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();
    _logoFloatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    _logoFloatCtrl.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _navigateToProfile() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.mainShell);
  }

  void _navigateToRegister() {
    Navigator.of(context).pushNamed(AppRoutes.register);
  }

  Widget _staggered(double start, double end, Widget child) {
    final curve = CurvedAnimation(
      parent: _animController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.14),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  InputDecoration _darkInputDecoration({
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: AppColors.textLightLabel),
      hintStyle: const TextStyle(color: AppColors.textLightSubtle),
      prefixIcon: Icon(prefixIcon, color: AppColors.tealTextIcon),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: AppColors.elevatedContainer,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.tealTextIcon, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.bgBottom,
        body: MafqoodGlassBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _staggered(
                        0.0,
                        0.45,
                        Center(
                          child: AnimatedBuilder(
                            animation: _logoFloatCtrl,
                            builder: (context, child) => Transform.translate(
                              offset: Offset(0, -5 * _logoFloatCtrl.value),
                              child: child,
                            ),
                            child: const MafqoodLogo(
                              size: 68,
                              backgroundColor: AppColors.cardSurface,
                              iconColor: AppColors.textLightHeading,
                              accentColor: AppColors.brandTeal,
                              badgeBorderColor: AppColors.bgBottom,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _staggered(
                        0.1,
                        0.55,
                        Column(
                          children: [
                            Text(
                              'مفقود Mafqood',
                              textAlign: TextAlign.center,
                              style: textTheme.titleMedium?.copyWith(
                                color: AppColors.tealTextIcon,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'تسجيل الدخول',
                              textAlign: TextAlign.center,
                              style: textTheme.headlineMedium?.copyWith(
                                color: AppColors.textLightHeading,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'أهلاً بعودتك! سجّل دخولك لمتابعة بلاغاتك والتواصل بأمان.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textLightMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _staggered(
                        0.25,
                        0.85,
                        MafqoodGlassPanel(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                style: const TextStyle(
                                  color: AppColors.textLightBody,
                                ),
                                decoration: _darkInputDecoration(
                                  label: 'البريد الإلكتروني',
                                  hint: 'name@example.com',
                                  prefixIcon: Icons.email_outlined,
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _navigateToProfile(),
                                style: const TextStyle(
                                  color: AppColors.textLightBody,
                                ),
                                decoration: _darkInputDecoration(
                                  label: 'كلمة المرور',
                                  hint: '••••••••',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  suffixIcon: IconButton(
                                    onPressed: () {
                                      setState(
                                        () => _obscurePassword =
                                            !_obscurePassword,
                                      );
                                    },
                                    tooltip: _obscurePassword
                                        ? 'إظهار كلمة المرور'
                                        : 'إخفاء كلمة المرور',
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: AppColors.textLightMuted,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 22),
                              AnimatedScale(
                                scale: _btnPressed ? 0.97 : 1.0,
                                duration: const Duration(milliseconds: 110),
                                child: GestureDetector(
                                  onTapDown: (_) =>
                                      setState(() => _btnPressed = true),
                                  onTapUp: (_) =>
                                      setState(() => _btnPressed = false),
                                  onTapCancel: () =>
                                      setState(() => _btnPressed = false),
                                  child: ElevatedButton(
                                    onPressed: _navigateToProfile,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.brandTeal,
                                      foregroundColor: AppColors.darkContrast,
                                      minimumSize:
                                          const Size(double.infinity, 50),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'تسجيل الدخول',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _staggered(
                        0.45,
                        1.0,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'ليس لديك حساب؟',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textLightMuted,
                              ),
                            ),
                            TextButton(
                              onPressed: _navigateToRegister,
                              child: Text(
                                'إنشاء حساب جديد',
                                style: textTheme.titleSmall?.copyWith(
                                  color: AppColors.tealTextIcon,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
