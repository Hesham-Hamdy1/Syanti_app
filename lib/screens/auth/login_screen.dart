
import 'package:flutter/material.dart';

import '../../data/auth_link.dart';
import '../../data/backend.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../cars/home_screen.dart';
import '../mechanic/mechanic_dashboard_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (Backend.isConfigured && !Backend.isReady) {
      _showMessage('تعذر الاتصال بالسحابة، حاول تاني');
      return;
    }

    if (Backend.isReady) {
      setState(() {
        _isLoading = true;
      });

      try {
        final Map<String, dynamic> user = await Backend.login(
          _emailController.text,
          _passwordController.text,
        );

        MockData.currentUser = user;
        await Backend.refreshAll();

        if (!mounted) return;
        _openHome(user);
      } catch (error) {
        if (!mounted) return;
        _showMessage(backendErrorMessage(error));
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
      return;
    }

    // وضع الاختبارات: مفيش سحابة، فبنقارن بالبيانات المحلية.
    Map<String, dynamic>? loggedUser;

    for (final user in MockData.mockUsers) {
      final email = (user['email'] ?? '')
          .toString()
          .toLowerCase()
          .trim();

      if (email == _emailController.text.toLowerCase().trim() &&
          user['password'] == _passwordController.text) {
        loggedUser = user;
        break;
      }
    }

    if (loggedUser == null) {
      _showMessage(
        'البريد الإلكتروني أو كلمة المرور غير صحيحة',
      );
      return;
    }

    MockData.currentUser = loggedUser;
    _openHome(loggedUser);
  }

  void _openHome(Map<String, dynamic> user) {
    final Widget target = user['userType'] == 'mechanic'
        ? const MechanicDashboardScreen()
        : const HomeScreen();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => target),
    );
  }

  Future<void> _resetPassword() async {
    final String email = _emailController.text.trim();

    if (email.isEmpty) {
      _showMessage('اكتب الإيميل الأول عشان نبعت رابط إعادة التعيين');
      return;
    }

    if (!Backend.isReady) {
      _showMessage('السحابة غير مهيأة');
      return;
    }

    try {
      await Backend.resetPassword(
        email,
        redirectTo: passwordRecoveryRedirect,
      );
      if (!mounted) return;
      _showMessage('بعتنالك رابط إعادة تعيين كلمة المرور على الإيميل');
    } catch (error) {
      if (!mounted) return;
      _showMessage(backendErrorMessage(error));
    }
  }

  void _unavailableService() {
    _showMessage(
      'هذه الخدمة غير متاحة حاليًا',
    );
  }

  Widget _buildSocialButton({
    required String title,
    required Widget icon,
  }) {
    return SizedBox(
      height: 38,
      child: ElevatedButton(
        onPressed: _unavailableService,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.fieldBackground,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          minimumSize: const Size.fromHeight(38),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppMetrics.radius,
            ),
          ),
        ),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 15),

                  // Header
                  SizedBox(
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          'تسجيل الدخول',
                          style: AppText.body.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            onPressed: () =>
                                Navigator.pop(context),
                            icon: const Icon(
                              Icons.arrow_back,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Email Label
                  Text(
                    'عنوان الإيميل',
                    style: AppText.fieldLabel,
                  ),

                  const SizedBox(height: 7),

                  // Email Field
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: AppText.body,
                    decoration: const InputDecoration(
                      hintText: 'example@email.com',
                      suffixIcon: Icon(
                        Icons.mail_outline,
                        color: AppColors.iconLight,
                        size: 19,
                      ),
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.trim().isEmpty) {
                        return 'من فضلك أدخل البريد الإلكتروني';
                      }

                      final emailPattern =
                          RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

                      if (!emailPattern.hasMatch(value.trim())) {
                        return 'البريد الإلكتروني غير صحيح';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  // Password Label
                  Text(
                    'الرقم السري',
                    style: AppText.fieldLabel,
                  ),

                  const SizedBox(height: 7),

                  // Password Field
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: AppText.body,
                    decoration: InputDecoration(
                      hintText: '••••••••••',
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword =
                                !_obscurePassword;
                          });
                        },
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                          color: AppColors.iconLight,
                          size: 20,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'من فضلك أدخل كلمة المرور';
                      }

                      return null;
                    },
                  ),

                  const SizedBox(height: 25),

                  // Forgot Password
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _resetPassword,
                      child: Text(
                        'نسيت الرقم السري؟',
                        style: AppText.fieldLabel.copyWith(
                          color: AppColors.primaryAction,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Login Button
                  SizedBox(
                    height: AppMetrics.buttonHeight,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Text('تسجيل الدخول'),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Or Divider
                  Row(
                    children: [
                      const Expanded(
                        child: Divider(
                          color: AppColors.border,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                        ),
                        child: Text(
                          'أو',
                          style: AppText.body,
                        ),
                      ),
                      const Expanded(
                        child: Divider(
                          color: AppColors.border,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 35),

                  // Facebook
                  _buildSocialButton(
                    title: 'تسجيل الدخول باستخدام فيسبوك',
                    icon: const Icon(
                      Icons.facebook,
                      size: 25,
                      color: AppColors.iconLight,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Google
                  _buildSocialButton(
                    title: 'تسجيل الدخول باستخدام جوجل',
                    icon: Text(
                      'G',
                      style: AppText.button.copyWith(
                        fontSize: 22,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Apple
                  _buildSocialButton(
                    title: 'تسجيل الدخول باستخدام Apple',
                    icon: const Icon(
                      Icons.phone_iphone,
                      size: 23,
                      color: AppColors.iconLight,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Phone
                  _buildSocialButton(
                    title: 'تسجيل الدخول باستخدام الهاتف',
                    icon: const Icon(
                      Icons.call,
                      size: 22,
                      color: AppColors.iconLight,
                    ),
                  ),

                  const SizedBox(height: 50),

                  Container(
                    height: 3,
                    color: AppColors.primaryAction,
                  ),

                  const SizedBox(height: 30),

                  // Sign Up Link
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'ليس لديك حساب؟',
                        style: AppText.body.copyWith(
                          fontSize: 15,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const SignupScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'سجل الآن',
                          style: AppText.body.copyWith(
                            fontSize: 15,
                            color: AppColors.primaryAction,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
