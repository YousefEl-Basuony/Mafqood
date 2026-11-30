import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../navigation/app_routes.dart';
import '../ui/widgets/mafqood_glass_background.dart';

/// Arabic RTL registration screen with validated user inputs and navigation
/// to [MyProfileScreen].
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  static final RegExp _emailRegex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..forward();
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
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

  void _submitForm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.myProfile,
      (route) => false,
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
      fillColor: AppColors.bgTop,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.brandTeal, width: 1.5),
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
        backgroundColor: AppColors.bgTop,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: AppColors.textLightHeading,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        body: MafqoodGlassBackground(
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'إنشاء حساب',
                              style: textTheme.headlineMedium?.copyWith(
                                color: AppColors.textLightHeading,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'أنشئ حسابك في مفقود للبدء في الإبلاغ والبحث عن المفقودات.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textLightMuted,
                              ),
                            ),
                            const SizedBox(height: 24),
                            MafqoodGlassPanel(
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
                                  const SizedBox(height: 16),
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
                                  const SizedBox(height: 16),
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
                                  const SizedBox(height: 16),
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
                                  const SizedBox(height: 24),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppColors.brandTeal,
                                          AppColors.brandCyanTeal,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: ElevatedButton(
                                      onPressed: _submitForm,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        foregroundColor: AppColors.darkContrast,
                                        minimumSize:
                                            const Size(double.infinity, 50),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: const Text(
                                        'إنشاء حساب',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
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
                          ],
                        ),
                      ),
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
