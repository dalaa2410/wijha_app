import 'package:flutter/material.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/features/staff/presentation/screens/staff_trips_screen.dart';
import 'package:wijha_app/features/trips/presentation/screens/trips_screen.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// الشاشة الرئيسية بحسب الدور: staff إلى لوحة السائق، وغير ذلك إلى الرحلات (راكب)
Widget homeScreenFor(AuthUser? user) =>
    (user?.isStaff ?? false) ? const StaffTripsScreen() : const TripsScreen();

/// بعد دخول أو تسجيل ناجح: نقرأ المستخدم المحفوظ وننتقل لشاشته الرئيسية
Future<void> openHomeAfterAuth(BuildContext context) async {
  final user = await sl<AuthRepository>().getCurrentUser();
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => homeScreenFor(user)),
    (route) => false,
  );
}
