import 'package:dio/dio.dart';
import 'package:wijha_app/core/network/api_client.dart';
import 'package:wijha_app/core/network/api_endpoints.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../models/user_profile_model.dart';

class ProfileRemoteDataSource {
  final ApiClient client;
  ProfileRemoteDataSource(this.client);

  // GET /profile
  Future<UserProfileModel> fetchProfile() async {
    final json = await client.get(ApiEndpoints.profile);
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
    return UserProfileModel.fromGetResponse(json);
  }

  // POST /profile (form-data: name, email, phone, واختياريًا avatar)
  Future<UserProfileModel> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? avatarPath,
  }) async {
    final fields = <String, dynamic>{
      'name': name,
      'email': email,
      'phone': phone,
    };

    if (avatarPath != null && avatarPath.trim().isNotEmpty) {
      final fileName = avatarPath.split(RegExp(r'[/\\]')).last;
      fields['avatar'] = await MultipartFile.fromFile(
        avatarPath,
        filename: fileName.isEmpty ? 'avatar.jpg' : fileName,
      );
    }

    final formData = FormData.fromMap(fields);
    final json = await client.postMultipart(
      ApiEndpoints.profile,
      formData: formData,
    );
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
    return UserProfileModel.fromUserJson(json);
  }

  // DELETE /profile/avatar
  Future<UserProfileModel> deleteAvatar() async {
    final json = await client.delete(ApiEndpoints.profileAvatar);
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
    return UserProfileModel.fromUserJson(json);
  }

  // PUT /profile/password
  Future<String> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await client.put(
      ApiEndpoints.profilePassword,
      body: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
    if (json['success'] == false) {
      throw UnknownException(json['message']?.toString());
    }
    return json['message']?.toString().isNotEmpty == true
        ? json['message'].toString()
        : 'تم تغيير كلمة المرور بنجاح.';
  }
}