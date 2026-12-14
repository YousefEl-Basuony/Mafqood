import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/local/saved_account_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/google_logo_icon.dart';
import '../../ui/widgets/mafqood_glass_background.dart';
import '../../ui/widgets/mafqood_logo.dart';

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
  bool _loading = false;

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

  Future<void> _navigateToProfile() async {
    if (_loading) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال البريد الإلكتروني بشكل صحيح للمتابعة'),
        ),
      );
      return;
    }
    if (password.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال كلمة المرور للمتابعة'),
        ),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final auth = context.read<AuthRepository>();
      final saved = context.read<SavedAccountManager>();
      final user = await auth.signInWithEmail(email, password);
      await saved.saveAccount(user);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.mainShell);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _navigateToRegister() {
    Navigator.of(context).pushNamed(AppRoutes.register);
  }

  Future<void> _showForgotPasswordDialog() async {
    final sentEmail = await showDialog<String>(
      context: context,
      builder: (ctx) => _ForgotPasswordDialog(
        initialEmail: _emailController.text.trim(),
        inputDecorationBuilder: _darkInputDecoration,
      ),
    );

    if (sentEmail == null || sentEmail.isEmpty || !mounted) return;
    try {
      await context.read<AuthRepository>().sendPasswordResetEmail(sentEmail);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.brandTeal,
          content: Text(
            'تم إرسال رابط إعادة تعيين كلمة المرور لبريدك الإلكتروني',
            style: TextStyle(
              color: AppColors.darkContrast,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthRepository>();
      final saved = context.read<SavedAccountManager>();
      final user = await auth.signInWithGoogle();
      await saved.saveAccount(user);
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.mainShell);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
          forceDark: true,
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
                          forceDark: true,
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
                              const SizedBox(height: 6),
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton(
                                  onPressed:
                                      _loading ? null : _showForgotPasswordDialog,
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.tealTextIcon,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                      vertical: 2,
                                    ),
                                  ),
                                  child: const Text(
                                    'نسيت كلمة المرور؟',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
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
                                    onPressed:
                                        _loading ? null : _navigateToProfile,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.brandTeal,
                                      foregroundColor: AppColors.darkContrast,
                                      minimumSize:
                                          const Size(double.infinity, 50),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: _loading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: AppColors.darkContrast,
                                            ),
                                          )
                                        : const Text(
                                            'تسجيل الدخول',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                            ),
                                          ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  const Expanded(
                                    child: Divider(color: AppColors.darkBorder),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'أو',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: AppColors.textLightMuted,
                                      ),
                                    ),
                                  ),
                                  const Expanded(
                                    child: Divider(color: AppColors.darkBorder),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              OutlinedButton.icon(
                                onPressed: _loading ? null : _signInWithGoogle,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textLightHeading,
                                  backgroundColor: AppColors.elevatedContainer,
                                  side: const BorderSide(
                                    color: AppColors.darkBorder,
                                  ),
                                  minimumSize: const Size(double.infinity, 48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const GoogleLogoIcon(size: 20),
                                label: const Text(
                                  'المتابعة بحساب Google',
                                  style: TextStyle(fontWeight: FontWeight.w700),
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

class _ForgotPasswordDialog extends StatefulWidget {
  const _ForgotPasswordDialog({
    required this.initialEmail,
    required this.inputDecorationBuilder,
  });

  final String initialEmail;
  final InputDecoration Function({
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) inputDecorationBuilder;

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        backgroundColor: AppColors.cardSurface,
        title: const Text(
          'استعادة كلمة المرور',
          style: TextStyle(
            color: AppColors.textLightHeading,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: _ctrl,
          keyboardType: TextInputType.emailAddress,
          style: const TextStyle(color: AppColors.textLightBody),
          decoration: widget.inputDecorationBuilder(
            label: 'البريد الإلكتروني',
            hint: 'name@example.com',
            prefixIcon: Icons.email_outlined,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandTeal,
              foregroundColor: AppColors.darkContrast,
            ),
            child: const Text('إرسال الرابط'),
          ),
        ],
      ),
    );
  }
}
