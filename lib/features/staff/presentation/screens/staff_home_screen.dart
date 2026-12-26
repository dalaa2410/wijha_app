import 'package:flutter/material.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/features/account/presentation/screens/account_screen.dart';
import 'package:wijha_app/features/auth/domain/entities/auth_user.dart';
import 'package:wijha_app/features/auth/domain/repositories/auth_repository.dart';

/// الشاشة الرئيسية للسائق. (مؤقتة: رحلات السائق والمسح تُضاف في الخطوات التالية)
class StaffHomeScreen extends StatelessWidget {
  const StaffHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primaryNavy,
        centerTitle: true,
        title: const Text(
          'لوحة السائق',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'الحساب',
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const AccountScreen(showNav: false),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: FutureBuilder<AuthUser?>(
          future: sl<AuthRepository>().getCurrentUser(),
          builder: (context, snapshot) {
            final name = snapshot.data?.name ?? '';
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.directions_bus_filled_outlined,
                    size: 64,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name.isEmpty ? 'أهلًا بك' : 'أهلًا $name',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'ستظهر هنا رحلاتك قريبًا.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}