import 'package:wijha_app/core/config/app_config.dart';
import 'package:wijha_app/core/utils/json_parsing.dart';
import '../../domain/entities/user_profile.dart';

class ProfileStatsModel extends ProfileStats {
  const ProfileStatsModel({
    required super.confirmedTrips,
    required super.upcomingTrips,
  });

  factory ProfileStatsModel.fromJson(dynamic raw) {
    if (raw is! Map) {
      return const ProfileStatsModel(confirmedTrips: 0, upcomingTrips: 0);
    }
    return ProfileStatsModel(
      confirmedTrips: asInt(raw['confirmed_trips']) ?? 0,
      upcomingTrips: asInt(raw['upcoming_trips']) ?? 0,
    );
  }
}

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    super.id,
    required super.name,
    required super.email,
    required super.phone,
    super.avatarUrl,
    required super.role,
    super.createdAt,
    super.stats,
  });

  // يقرأ رد GET /profile حيث { data: { user: {...}, stats: {...} } }
  factory UserProfileModel.fromGetResponse(Map<String, dynamic> json) {
    final data = json['data'];
    final map = data is Map<String, dynamic> ? data : const <String, dynamic>{};
    final userRaw = map['user'];
    final userMap = userRaw is Map<String, dynamic> ? userRaw : map;

    final role = userMap['role']?.toString().trim().toLowerCase();
    return UserProfileModel(
      id: asInt(userMap['id']),
      name: userMap['name']?.toString() ?? '',
      email: userMap['email']?.toString() ?? '',
      phone: userMap['phone']?.toString() ?? '',
      avatarUrl: resolveAvatarUrl(userMap['avatar_url']?.toString()),
      role: (role == null || role.isEmpty) ? 'passenger' : role,
      createdAt: asDate(userMap['created_at']),
      stats: ProfileStatsModel.fromJson(map['stats']),
    );
  }

  // يقرأ رد POST /profile أو DELETE /profile/avatar حيث { data: { id, name, ... } }
  factory UserProfileModel.fromUserJson(
    Map<String, dynamic> json, {
    ProfileStats? fallbackStats,
  }) {
    final data = json['data'];
    final userMap = data is Map<String, dynamic>
        ? (data['user'] is Map<String, dynamic>
              ? data['user'] as Map<String, dynamic>
              : data)
        : const <String, dynamic>{};

    final role = userMap['role']?.toString().trim().toLowerCase();
    return UserProfileModel(
      id: asInt(userMap['id']),
      name: userMap['name']?.toString() ?? '',
      email: userMap['email']?.toString() ?? '',
      phone: userMap['phone']?.toString() ?? '',
      avatarUrl: resolveAvatarUrl(userMap['avatar_url']?.toString()),
      role: (role == null || role.isEmpty) ? 'passenger' : role,
      createdAt: asDate(userMap['created_at']),
      stats: data is Map<String, dynamic> && data['stats'] != null
          ? ProfileStatsModel.fromJson(data['stats'])
          : (fallbackStats ??
                const ProfileStats(confirmedTrips: 0, upcomingTrips: 0)),
    );
  }

  // يحوّل روابط localhost أو المسارات النسبية إلى نطاق ngrok المعتمد في AppConfig
  static String? resolveAvatarUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final baseUri = Uri.parse(AppConfig.baseUrl);
    final origin =
        '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}';

    final parsed = Uri.tryParse(trimmed);
    if (parsed != null &&
        (parsed.host == 'localhost' ||
            parsed.host == '127.0.0.1' ||
            parsed.host == '0.0.0.0')) {
      final pathWithQuery =
          parsed.path + (parsed.hasQuery ? '?${parsed.query}' : '');
      return '$origin$pathWithQuery';
    }

    if (trimmed.startsWith('/')) {
      return '$origin$trimmed';
    }

    return trimmed;
  }
}