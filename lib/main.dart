import 'dart:async';
import 'dart:ui';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:syanti_app/data/auth_link.dart';
import 'package:syanti_app/data/backend.dart';
import 'package:syanti_app/data/mock_data.dart';
import 'package:syanti_app/screens/auth/reset_password_screen.dart';
import 'package:syanti_app/screens/auth/welcome_screen.dart';
import 'package:syanti_app/screens/cars/home_screen.dart';
import 'package:syanti_app/screens/mechanic/mechanic_dashboard_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme/app_theme.dart';
import 'widgets/fixed_design_scaler.dart';

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> _messengerKey =
    GlobalKey<ScaffoldMessengerState>();

Uri? _pendingRecoveryLink;
bool _appReady = false;

void _onAuthLink(Uri uri) {
  if (!isPasswordRecoveryLink(uri)) return;

  // لو الرابط فتح التطبيق من البداية، بنستناه لحد ما أول شاشة تتبني.
  if (!_appReady) {
    _pendingRecoveryLink = uri;
    return;
  }

  _openRecovery(uri);
}

Future<void> _openRecovery(Uri uri) async {
  bool hasSession = false;

  try {
    // بترجع جلسة أو بترمي استثناء لو الرابط منتهي أو مش سليم.
    await Supabase.instance.client.auth.getSessionFromUrl(uri);
    hasSession = true;
  } catch (_) {
    hasSession = false;
  }

  if (!hasSession) {
    _messengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text('رابط الاستعادة منتهي أو غير صحيح، اطلب رابط جديد'),
      ),
    );
    return;
  }

  _navigatorKey.currentState?.push<void>(
    MaterialPageRoute<void>(
      builder: (BuildContext context) => const ResetPasswordScreen(),
    ),
  );
}

void main() {
  // أي خطأ غير متوقع يتسجل بدل ما يقفل التطبيق في وش المستخدم.
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
      };

      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        debugPrint('Unhandled error: $error');
        return true;
      };

      ErrorWidget.builder = (FlutterErrorDetails details) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: ColoredBox(
            color: AppColors.scaffoldBackground,
            child: Center(
              child: Text(
                'حصل خطأ غير متوقع',
                textDirection: TextDirection.rtl,
                style: AppText.body.copyWith(color: AppColors.textPrimary),
              ),
            ),
          ),
        );
      };

      Map<String, dynamic>? user;
      try {
        await Backend.init();
        user = await Backend.restoreSession();
        if (user != null) {
          MockData.currentUser = user;
          await Backend.refreshAll();
        }
      } catch (_) {
        // لو السحابة وقعت التطبيق يفتح على شاشة البداية بدل ما يقفل.
      }

      try {
        AppLinks().uriLinkStream.listen(_onAuthLink);
      } catch (_) {
        // لو قراءة الروابط فشلت، التطبيق يفتح عادي.
      }

      runApp(SyantiApp(initialUser: user));

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _appReady = true;
        final Uri? pending = _pendingRecoveryLink;
        _pendingRecoveryLink = null;
        if (pending != null) {
          _openRecovery(pending);
        }
      });
    },
    (Object error, StackTrace stack) {
      debugPrint('Unhandled error: $error');
    },
  );
}

class SyantiApp extends StatelessWidget {
  const SyantiApp({super.key, this.initialUser});

  final Map<String, dynamic>? initialUser;

  @override
  Widget build(BuildContext context) {
    final Widget home;
    if (initialUser == null) {
      home = const WelcomeScreen();
    } else if (initialUser!['userType'] == 'mechanic') {
      home = const MechanicDashboardScreen();
    } else {
      home = const HomeScreen();
    }

    return MaterialApp(
      title: 'صيانتي',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      theme: AppTheme.dark,
      // التطبيق عربي بالكامل، فالاتجاه يتثبت مرة واحدة هنا بدل كل شاشة
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: FixedDesignScaler(child: child ?? const SizedBox.shrink()),
        );
      },
      home: home,
    );
  }
}
