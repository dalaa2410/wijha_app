import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile();

  Future<UserProfile> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? avatarPath,
  });

  Future<UserProfile> deleteAvatar();

  Future<String> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  });
}