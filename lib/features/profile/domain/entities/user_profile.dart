import 'package:equatable/equatable.dart';

class ProfileStats extends Equatable {
  final int confirmedTrips;
  final int upcomingTrips;
  final int staffTodayTrips;
  final int staffUpcomingTrips;

  const ProfileStats({
    required this.confirmedTrips,
    required this.upcomingTrips,
    this.staffTodayTrips = 0,
    this.staffUpcomingTrips = 0,
  });

  @override
  List<Object?> get props => [
    confirmedTrips,
    upcomingTrips,
    staffTodayTrips,
    staffUpcomingTrips,
  ];
}

class UserProfile extends Equatable {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String? avatarUrl;
  final String role;
  final DateTime? createdAt;
  final ProfileStats stats;

  const UserProfile({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.avatarUrl,
    required this.role,
    this.createdAt,
    this.stats = const ProfileStats(confirmedTrips: 0, upcomingTrips: 0),
  });

  bool get isStaff => role == 'staff';

  String get primaryStatLabel => isStaff ? 'رحلات اليوم' : 'الرحلات المؤكدة';
  int get primaryStatValue =>
      isStaff ? stats.staffTodayTrips : stats.confirmedTrips;

  String get secondaryStatLabel => 'الرحلات القادمة';
  int get secondaryStatValue =>
      isStaff ? stats.staffUpcomingTrips : stats.upcomingTrips;

  UserProfile copyWithStats(ProfileStats newStats) => UserProfile(
    id: id,
    name: name,
    email: email,
    phone: phone,
    avatarUrl: avatarUrl,
    role: role,
    createdAt: createdAt,
    stats: newStats,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    email,
    phone,
    avatarUrl,
    role,
    createdAt,
    stats,
  ];
}