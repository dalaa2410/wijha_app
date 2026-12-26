import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/constants/app_colors.dart';
import 'package:wijha_app/core/di/injection.dart';
import 'package:wijha_app/core/session/session_manager.dart';
import 'package:wijha_app/core/widgets/app_bottom_nav.dart';
import 'package:wijha_app/features/auth/domain/entities/auth_user.dart';
import 'package:wijha_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:wijha_app/features/auth/presentation/cubit/logout_cubit.dart';
import 'package:wijha_app/features/auth/presentation/cubit/request_state.dart';
import 'package:wijha_app/features/auth/presentation/screens/welcome_screen.dart';
import 'package:wijha_app/features/bookings/presentation/screens/my_bookings_screen.dart';
import 'package:wijha_app/features/profile/data/models/user_profile_model.dart';
import 'package:wijha_app/features/profile/domain/entities/user_profile.dart';
import 'package:wijha_app/features/profile/domain/repositories/profile_repository.dart';
import 'package:wijha_app/features/profile/presentation/screens/profile_screen.dart';

/// شاشة الحساب: ملخص المستخدم، الانتقال إلى الملف الشخصي، وتسجيل الخروج.
/// showNav = false للسائق (لا يحتاج شريط الراكب السفلي).
class AccountScreen extends StatefulWidget {
  final bool showNav;
  const AccountScreen({super.key, this.showNav = true});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<UserProfile?> _profileFuture = _loadSummary();

  Future<UserProfile?> _loadSummary() async {
    try {
      return await sl<ProfileRepository>().getProfile();
    } catch (_) {
      final AuthUser? cached = await sl<AuthRepository>().getCurrentUser();
      if (cached == null) return null;
      return UserProfile(
        id: cached.id,
        name: cached.name,
        email: cached.email,
        phone: '',
        avatarUrl: null,
        role: cached.role,
      );
    }
  }

  Future<void> _openProfile(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    if (!mounted) return;
    setState(() {
      _profileFuture = _loadSummary();
    });
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final cubit = context.read<LogoutCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل أنت متأكد من تسجيل الخروج من حسابك؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'تسجيل الخروج',
              style: TextStyle(color: AppColors.errorRed),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await cubit.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => LogoutCubit(sl<AuthRepository>(), sl<SessionManager>()),
      child: BlocConsumer<LogoutCubit, RequestState>(
        listener: (context, state) {
          if (state.status == RequestStatus.success) {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (route) => false,
            );
          }
        },
        builder: (context, state) {
          final isLoading = state.status == RequestStatus.loading;
          return Scaffold(
            backgroundColor: AppColors.backgroundLight,
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              foregroundColor: AppColors.primaryNavy,
              centerTitle: true,
              title: const Text(
                'الحساب',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _UserCard(
                    future: _profileFuture,
                    onEditProfile: isLoading ? null : () => _openProfile(context),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.errorRed,
                        side: const BorderSide(color: AppColors.errorRed),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: isLoading ? null : () => _confirmLogout(context),
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.logout),
                      label: const Text(
                        'تسجيل الخروج',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: widget.showNav
                ? AppBottomNav(
                    currentIndex: 2,
                    onSelect: (i) {
                      if (isLoading) return;
                      if (i == 0) {
                        Navigator.popUntil(context, (route) => route.isFirst);
                      } else if (i == 1) {
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MyBookingsScreen(),
                          ),
                        );
                      }
                    },
                  )
                : null,
          );
        },
      ),
    );
  }
}

// بطاقة المستخدم: الصورة والاسم والبريد والهاتف والإحصائيات وزر فتح الملف الشخصي
class _UserCard extends StatelessWidget {
  final Future<UserProfile?> future;
  final VoidCallback? onEditProfile;
  const _UserCard({required this.future, this.onEditProfile});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: future,
      builder: (context, snapshot) {
        final user = snapshot.data;
        final avatarUrl =
            UserProfileModel.resolveAvatarUrl(user?.avatarUrl) ?? '';

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: avatarUrl.isNotEmpty
                      ? Image.network(
                          avatarUrl,
                          fit: BoxFit.cover,
                          width: 76,
                          height: 76,
                          headers: const {'ngrok-skip-browser-warning': 'true'},
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.person,
                            size: 38,
                            color: AppColors.primaryBlue,
                          ),
                        )
                      : const Icon(
                          Icons.person,
                          size: 38,
                          color: AppColors.primaryBlue,
                        ),
                ),
              ),
              if (user != null) ...[
                const SizedBox(height: 12),
                if (user.name.isNotEmpty)
                  Text(
                    user.name,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryNavy,
                    ),
                  ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
                if (user.phone.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    user.phone,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
                if (user.isStaff) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'سائق',
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        label: user.primaryStatLabel,
                        value: '${user.primaryStatValue}',
                        color: AppColors.successGreen,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        label: user.secondaryStatLabel,
                        value: '${user.secondaryStatValue}',
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: onEditProfile,
                  icon: const Icon(Icons.manage_accounts_outlined, size: 18),
                  label: const Text(
                    'إدارة الملف الشخصي',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}