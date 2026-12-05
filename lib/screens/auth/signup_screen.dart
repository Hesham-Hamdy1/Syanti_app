import 'package:flutter/material.dart';

import '../../data/backend.dart';
import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../cars/home_screen.dart';
import '../mechanic/mechanic_dashboard_screen.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _userType;
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!Backend.isReady) {
      _showMessage('السحابة غير مهيأة، راجع إعدادات المشروع');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final Map<String, dynamic> user = await Backend.signup(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        password: _passwordController.text,
        userType: _userType!,
      );

      MockData.currentUser = user;
      try {
        await Backend.refreshAll();
      } catch (_) {
        // shortcut: الحساب الجديد مفيش له بيانات غالبًا، وأول دخول تاني بيسحبها.
      }

      if (!mounted) return;

      final Widget target = user['userType'] == 'mechanic'
          ? const MechanicDashboardScreen()
          : const HomeScreen();

      Navigator.pushAndRemoveUntil<void>(
        context,
        MaterialPageRoute<void>(builder: (BuildContext context) => target),
        (Route<dynamic> route) => false,
      );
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
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: AppBar(title: const Text('إنشاء حساب')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppMetrics.gutter),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    'سجل بياناتك واختار نوع الحساب عشان تبدأ.',
                    style: AppText.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text('الاسم', style: AppText.fieldLabel),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: _nameController,
                    style: AppText.body,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'اسمك بالكامل',
                      suffixIcon: Icon(
                        Icons.person_outline,
                        color: AppColors.iconLight,
                        size: 19,
                      ),
                    ),
                    validator: (String? value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'اكتب اسمك';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  Text('رقم الهاتف', style: AppText.fieldLabel),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: AppText.body,
                    decoration: const InputDecoration(
                      hintText: '01xxxxxxxxx',
                      suffixIcon: Icon(
                        Icons.call,
                        color: AppColors.iconLight,
                        size: 19,
                      ),
                    ),
                    validator: (String? value) {
                      final String phone = value?.trim() ?? '';
                      if (!RegExp(r'^01\d{9}$').hasMatch(phone)) {
                        return 'اكتب رقم هاتف مصري صحيح';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  Text('البريد الإلكتروني', style: AppText.fieldLabel),
                  const SizedBox(height: 7),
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
                    validator: (String? value) {
                      final String email = value?.trim() ?? '';
                      if (email.isEmpty) {
                        return 'اكتب الإيميل';
                      }
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(email)) {
                        return 'الإيميل غير صحيح';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  Text('كلمة المرور', style: AppText.fieldLabel),
                  const SizedBox(height: 7),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    style: AppText.body,
                    decoration: InputDecoration(
                      hintText: '6 حروف أو أرقام على الأقل',
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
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
                    validator: (String? value) {
                      if (value == null || value.length < 6) {
                        return 'كلمة المرور 6 حروف أو أرقام على الأقل';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 14),

                  Text('نوع الحساب', style: AppText.fieldLabel),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<String>(
                    initialValue: _userType,
                    decoration: const InputDecoration(
                      hintText: 'اختار نوع الحساب',
                      prefixIcon: Icon(
                        Icons.badge_outlined,
                        color: AppColors.iconLight,
                      ),
                    ),
                    items: const <DropdownMenuItem<String>>[
                      DropdownMenuItem<String>(
                        value: 'carOwner',
                        child: Text('صاحب عربية'),
                      ),
                      DropdownMenuItem<String>(
                        value: 'mechanic',
                        child: Text('ميكانيكي'),
                      ),
                    ],
                    onChanged: (String? value) {
                      setState(() {
                        _userType = value;
                      });
                    },
                    validator: (String? value) {
                      if (value == null || value.isEmpty) {
                        return 'اختار نوع الحساب';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 26),

                  ElevatedButton(
                    onPressed: _isLoading ? null : _signup,
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('إنشاء الحساب'),
                  ),

                  const SizedBox(height: 8),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        'عندك حساب؟',
                        style: AppText.body.copyWith(fontSize: 13),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pushReplacement<void, void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (BuildContext context) =>
                                  const LoginScreen(),
                            ),
                          );
                        },
                        child: Text(
                          'سجل الدخول',
                          style: AppText.body.copyWith(
                            fontSize: 13,
                            color: AppColors.primaryAction,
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
    );
  }
}
