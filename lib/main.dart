import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/core/session/session_manager.dart';
import 'package:wijha_app/features/auth/presentation/screens/auth_gate.dart';
import 'package:wijha_app/features/auth/presentation/screens/welcome_screen.dart';

// مفاتيح عامة: تسمح بالتنقل وعرض رسالة من خارج أي شاشة (عند انتهاء الجلسة)
final _navigatorKey = GlobalKey<NavigatorState>();
final _messengerKey = GlobalKey<ScaffoldMessengerState>();

void main() {
  // لازم قبل أي شيء يستخدم المكوّنات الأصلية (مثل التخزين الآمن للـ Token)
  WidgetsFlutterBinding.ensureInitialized();

  // تسجيل الكائنات المشتركة (Dio و ApiClient و Repositories) مرة واحدة
  setupDependencies();

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  StreamSubscription<String?>? _expiredSub;

  @override
  void initState() {
    super.initState();
    // عندما تنتهي الجلسة (401) نعود إلى شاشة الترحيب من أي مكان
    _expiredSub = sl<SessionManager>().onExpired.listen(_onSessionExpired);
  }

  void _onSessionExpired(String? message) {
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
    if (message != null) {
      // بعد بناء الشاشة الجديدة حتى تظهر الرسالة فوقها
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _messengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      });
    }
  }

  @override
  void dispose() {
    _expiredSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wijha',
      debugShowCheckedModeBanner: false,
      navigatorKey: _navigatorKey,
      scaffoldMessengerKey: _messengerKey,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primaryBlue),
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const AuthGate(),
    );
  }
}