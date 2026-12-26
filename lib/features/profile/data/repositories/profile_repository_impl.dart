import 'dart:convert';
import 'package:wijha_app/core/network/token_storage.dart';
import 'package:wijha_app/features/staff/domain/repositories/staff_repository.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';
import '../datasources/profile_remote_data_source.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileRemoteDataSource remote;
  final TokenStorage storage;
  final StaffRepository staffRepository;

  ProfileStats _lastStats = const ProfileStats(
    confirmedTrips: 0,
    upcomingTrips: 0,
  );

  ProfileRepositoryImpl(
    this.remote,
    this.storage, {
    required this.staffRepository,
  });

  @override
  Future<UserProfile> getProfile() async {
    UserProfile profile = await remote.fetchProfile();
    if (profile.isStaff) {
      profile = await _attachStaffStats(profile);
    }
    _lastStats = profile.stats;
    await _syncStoredUser(profile);
    return profile;
  }

  @override
  Future<UserProfile> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? avatarPath,
  }) async {
    final updated = await remote.updateProfile(
      name: name,
      email: email,
      phone: phone,
      avatarPath: avatarPath,
    );
    UserProfile merged = updated.copyWithStats(
      updated.stats.confirmedTrips > 0 || updated.stats.upcomingTrips > 0
          ? updated.stats
          : _lastStats,
    );
    if (merged.isStaff) {
      merged = await _attachStaffStats(merged);
      _lastStats = merged.stats;
    }
    await _syncStoredUser(merged);
    return merged;
  }

  @override
  Future<UserProfile> deleteAvatar() async {
    final updated = await remote.deleteAvatar();
    UserProfile merged = updated.copyWithStats(
      updated.stats.confirmedTrips > 0 || updated.stats.upcomingTrips > 0
          ? updated.stats
          : _lastStats,
    );
    if (merged.isStaff) {
      merged = await _attachStaffStats(merged);
      _lastStats = merged.stats;
    }
    await _syncStoredUser(merged);
    return merged;
  }

  @override
  Future<String> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) {
    return remote.changePassword(
      currentPassword: currentPassword,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }

  Future<UserProfile> _attachStaffStats(UserProfile profile) async {
    try {
      final trips = await staffRepository.getTrips();
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      int todayCount = 0;
      int upcomingCount = 0;

      for (final trip in trips) {
        final dep = trip.departureTime?.toLocal();
        if (dep == null) continue;
        if (!dep.isBefore(startOfDay) && dep.isBefore(endOfDay)) {
          todayCount++;
        } else if (!dep.isBefore(endOfDay)) {
          upcomingCount++;
        }
      }

      return profile.copyWithStats(
        ProfileStats(
          confirmedTrips: profile.stats.confirmedTrips,
          upcomingTrips: profile.stats.upcomingTrips,
          staffTodayTrips: todayCount,
          staffUpcomingTrips: upcomingCount,
        ),
      );
    } catch (_) {
      return profile.copyWithStats(_lastStats);
    }
  }

  Future<void> _syncStoredUser(UserProfile profile) async {
    final existingRaw = await storage.readUserJson();
    Map<String, dynamic> map = {};
    if (existingRaw != null && existingRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(existingRaw);
        if (decoded is Map<String, dynamic>) map = decoded;
      } catch (_) {}
    }

    map['id'] = profile.id ?? map['id'];
    map['name'] = profile.name;
    map['email'] = profile.email;
    map['phone'] = profile.phone;
    map['avatar_url'] = profile.avatarUrl;
    map['role'] = profile.role.isNotEmpty
        ? profile.role
        : (map['role'] ?? 'passenger');

    await storage.saveUserJson(jsonEncode(map));
  }
}