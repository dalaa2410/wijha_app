import 'package:flutter/material.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/core/session/session_manager.dart';
import 'package:wijha_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:wijha_app/features/auth/presentation/navigation/home_router.dart';
import 'welcome_screen.dart';

/// أول شاشة يفتحها التطبيق: تتحقق هل هناك جلسة محفوظة.
/// لا ← الترحيب. نعم ← الشاشة الرئيسية بحسب الدور (راكب: الرحلات، سائق: لوحة السائق).
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  // نحدد الوجهة مرة واحدة فقط، وليس عند كل إعادة بناء
  late final Future<Widget> _destination = _resolve();

  Future<Widget> _resolve() async {
    try {
      if (!await sl<SessionManager>().hasSession()) {
        return const WelcomeScreen();
      }
      final user = await sl<AuthRepository>().getCurrentUser();
      return homeScreenFor(user);
    } catch (_) {
      return const WelcomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _destination,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _Splash();
        }
        return snapshot.data ?? const WelcomeScreen();
      },
    );
  }
}

// شاشة قصيرة تظهر لحظة قراءة الـ Token من التخزين
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryNavy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 100,
              height: 100,
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: AppColors.surfaceWhite,
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}