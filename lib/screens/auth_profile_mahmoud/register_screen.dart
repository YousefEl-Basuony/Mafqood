import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/local/saved_account_manager.dart';
import '../../data/repositories/auth_repository.dart';
import '../../navigation/app_routes.dart';
import '../../ui/widgets/google_logo_icon.dart';
import '../../ui/widgets/mafqood_glass_background.dart';
import '../../ui/widgets/mafqood_logo.dart';

/// Arabic RTL registration screen matching [LoginScreen]'s centered logo header,
/// staggered animations, and clean glass panel form.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  static final RegExp _emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _departmentController = TextEditingController();
  late final AnimationController _animController;
  late final AnimationController _logoFloatCtrl;
  bool _obscurePassword = true;
  bool _btnPressed = false;
  bool _loading = false;

  static const List<({String group, List<String> items})> _departments = [
    (
      group: 'أكاديمية السلاب — كلية التجارة والحاسبات',
      items: [
        'علوم الحاسب (CS)',
        'نظم المعلومات الإدارية (MIS)',
        'المحاسبة وإدارة الأعمال',
      ],
    ),
    (
      group: 'عام',
      items: ['أخرى / خارج الأكاديمية'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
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
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _departmentController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String emptyMessage) {
    if (value == null || value.trim().isEmpty) {
      return emptyMessage;
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final requiredError = _validateRequired(
      value,
      'يرجى إدخال البريد الإلكتروني',
    );
    if (requiredError != null) return requiredError;
    if (!_emailRegex.hasMatch(value!.trim())) {
      return 'يرجى إدخال بريد إلكتروني صحيح';
    }
    return null;
  }

  Future<void> _submitForm() async {
    if (!(_formKey.currentState?.validate() ?? false) || _loading) return;
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthRepository>();
      final saved = context.read<SavedAccountManager>();
      final user = await auth.registerWithEmail(
        name: _nameController.text,
        phone: _phoneController.text,
        email: _emailController.text,
        password: _passwordController.text,
        department: _departmentController.text,
      );
      await saved.saveAccount(user);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.mainShell,
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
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
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.mainShell,
        (route) => false,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showDepartmentPopup() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: AppColors.cardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.darkBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.school_outlined,
                          color: AppColors.tealTextIcon,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'اختر الشعبة / التخصص',
                            style: TextStyle(
                              color: AppColors.textLightHeading,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: AppColors.textLightMuted,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: AppColors.darkBorder),
                    Flexible(
                      child: ListView(
                        shrinkWrap: true,
                        children: _departments.expand((section) {
                          return [
                            Padding(
                              padding: const EdgeInsets.only(top: 10, bottom: 6),
                              child: Text(
                                section.group,
                                style: const TextStyle(
                                  color: AppColors.tealTextIcon,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            ...section.items.map((dept) {
                              final isCurrent =
                                  _departmentController.text == dept;
                              return InkWell(
                                onTap: () => Navigator.pop(ctx, dept),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCurrent
                                        ? AppColors.brandTeal
                                            .withValues(alpha: 0.16)
                                        : AppColors.elevatedContainer,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isCurrent
                                          ? AppColors.brandTeal
                                          : AppColors.darkBorder,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          dept,
                                          style: TextStyle(
                                            color: isCurrent
                                                ? AppColors.tealTextIcon
                                                : AppColors.textLightBody,
                                            fontWeight: isCurrent
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            fontSize: 13.5,
                                          ),
                                        ),
                                      ),
                                      if (isCurrent)
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 18,
                                          color: AppColors.tealTextIcon,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ];
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    if (selected != null) {
      setState(() => _departmentController.text = selected);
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
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.deleteRoseTint),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.deleteRoseTint, width: 1.5),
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
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.textLightHeading,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: MafqoodGlassBackground(
          forceDark: true,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Form(
                    key: _formKey,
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
                                size: 64,
                                backgroundColor: AppColors.cardSurface,
                                iconColor: AppColors.textLightHeading,
                                accentColor: AppColors.brandTeal,
                                badgeBorderColor: AppColors.bgBottom,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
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
                              const SizedBox(height: 14),
                              Text(
                                'إنشاء حساب',
                                textAlign: TextAlign.center,
                                style: textTheme.headlineMedium?.copyWith(
                                  color: AppColors.textLightHeading,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'أنشئ حسابك في مفقود للبدء في الإبلاغ والبحث عن المفقودات.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textLightMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        _staggered(
                          0.2,
                          0.75,
                          MafqoodGlassPanel(
                            forceDark: true,
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TextFormField(
                                  controller: _nameController,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(
                                    color: AppColors.textLightBody,
                                  ),
                                  validator: (v) => _validateRequired(
                                    v,
                                    'يرجى إدخال الاسم الكامل',
                                  ),
                                  decoration: _darkInputDecoration(
                                    label: 'الاسم الكامل',
                                    hint: 'مثال: محمود أحمد',
                                    prefixIcon: Icons.person_outline_rounded,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _phoneController,
                                  keyboardType: TextInputType.phone,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(
                                    color: AppColors.textLightBody,
                                  ),
                                  validator: (v) => _validateRequired(
                                    v,
                                    'يرجى إدخال رقم الهاتف',
                                  ),
                                  decoration: _darkInputDecoration(
                                    label: 'رقم الهاتف',
                                    hint: '01xxxxxxxxx',
                                    prefixIcon: Icons.phone_outlined,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _emailController,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(
                                    color: AppColors.textLightBody,
                                  ),
                                  validator: _validateEmail,
                                  decoration: _darkInputDecoration(
                                    label: 'البريد الإلكتروني',
                                    hint: 'name@example.com',
                                    prefixIcon: Icons.email_outlined,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _departmentController,
                                  readOnly: true,
                                  onTap: _showDepartmentPopup,
                                  style: const TextStyle(
                                    color: AppColors.textLightBody,
                                  ),
                                  validator: (v) => _validateRequired(
                                    v,
                                    'يرجى اختيار الشعبة / التخصص',
                                  ),
                                  decoration: _darkInputDecoration(
                                    label: 'الشعبة / التخصص',
                                    hint: 'اضغط لاختيار الشعبة',
                                    prefixIcon: Icons.school_outlined,
                                    suffixIcon: const Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: AppColors.tealTextIcon,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _passwordController,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _submitForm(),
                                  style: const TextStyle(
                                    color: AppColors.textLightBody,
                                  ),
                                  validator: (v) => _validateRequired(
                                    v,
                                    'يرجى إدخال كلمة المرور',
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
                                      onPressed: _loading ? null : _submitForm,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.brandTeal,
                                        foregroundColor: AppColors.darkContrast,
                                        minimumSize:
                                            const Size(double.infinity, 50),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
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
                                              'إنشاء حساب',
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
                                      child: Divider(
                                        color: AppColors.darkBorder,
                                      ),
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
                                      child: Divider(
                                        color: AppColors.darkBorder,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                OutlinedButton.icon(
                                  onPressed:
                                      _loading ? null : _signInWithGoogle,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.textLightHeading,
                                    backgroundColor:
                                        AppColors.elevatedContainer,
                                    side: const BorderSide(
                                      color: AppColors.darkBorder,
                                    ),
                                    minimumSize:
                                        const Size(double.infinity, 48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const GoogleLogoIcon(size: 20),
                                  label: const Text(
                                    'التسجيل بحساب Google',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _staggered(
                          0.55,
                          1.0,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'لديك حساب بالفعل؟',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textLightMuted,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: Text(
                                  'تسجيل الدخول',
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
      ),
    );
  }
}
