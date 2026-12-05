import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/backend.dart';
import '../../theme/app_theme.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  bool _obscure = true;
  bool _isLoading = false;

  // الجلسة بتتفتح من رابط الاستعادة قبل فتح الشاشة.
  bool get _hasSession => Supabase.instance.client.auth.currentUser != null;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _openLogin() {
    Navigator.pushAndRemoveUntil<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Future<void> _save() async {
    if (!_hasSession) {
      _showMessage('الرابط منتهي أو غير صحيح، اطلب رابط جديد');
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: _passwordController.text),
      );
      await Backend.logout();

      if (!mounted) return;

      final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
      _openLogin();
      messenger.showSnackBar(
        const SnackBar(content: Text('تم تغيير كلمة المرور، سجل الدخول بالجديدة')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      _showMessage(backendErrorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasSession = _hasSession;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('كلمة مرور جديدة')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppMetrics.gutter),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    hasSession
                        ? 'اكتب كلمة المرور الجديدة مرتين.'
                        : 'الرابط منتهي أو غير صحيح، اطلب رابط جديد من شاشة الدخول.',
                    style: AppText.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (hasSession) ...<Widget>[
                    Text('كلمة المرور الجديدة', style: AppText.fieldLabel),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscure,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      style: AppText.body,
                      decoration: InputDecoration(
                        hintText: '••••••••••',
                        suffixIcon: IconButton(
                          onPressed: () {
                            setState(() {
                              _obscure = !_obscure;
                            });
                          },
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off
                                : Icons.visibility,
                            color: AppColors.iconLight,
                            size: 20,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return 'كلمة المرور لازم ٦ أحرف على الأقل';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Text('تأكيد كلمة المرور', style: AppText.fieldLabel),
                    const SizedBox(height: 7),
                    TextFormField(
                      controller: _confirmController,
                      obscureText: _obscure,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      style: AppText.body,
                      decoration: const InputDecoration(
                        hintText: '••••••••••',
                      ),
                      validator: (value) {
                        if (value != _passwordController.text) {
                          return 'كلمتا المرور غير متطابقتين';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 25),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _save,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('حفظ كلمة المرور'),
                    ),
                  ] else ...<Widget>[
                    ElevatedButton(
                      onPressed: _openLogin,
                      child: const Text('رجوع لتسجيل الدخول'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
