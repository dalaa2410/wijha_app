import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

enum ProfileStatus { loading, loaded, failure }

enum ProfileActionType { none, savingProfile, deletingAvatar, changingPassword }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserProfile? profile;
  final String? errorMessage;
  final ProfileActionType activeAction;
  final String? toastMessage;
  final bool isToastError;
  final bool passwordChanged;

  const ProfileState({
    this.status = ProfileStatus.loading,
    this.profile,
    this.errorMessage,
    this.activeAction = ProfileActionType.none,
    this.toastMessage,
    this.isToastError = false,
    this.passwordChanged = false,
  });

  bool get isBusy => activeAction != ProfileActionType.none;

  ProfileState copyWith({
    ProfileStatus? status,
    UserProfile? profile,
    String? errorMessage,
    ProfileActionType? activeAction,
    String? toastMessage,
    bool? isToastError,
    bool? passwordChanged,
    bool clearToast = false,
    bool clearError = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      activeAction: activeAction ?? this.activeAction,
      toastMessage: clearToast ? null : (toastMessage ?? this.toastMessage),
      isToastError: isToastError ?? this.isToastError,
      passwordChanged: passwordChanged ?? this.passwordChanged,
    );
  }

  @override
  List<Object?> get props => [
    status,
    profile,
    errorMessage,
    activeAction,
    toastMessage,
    isToastError,
    passwordChanged,
  ];
}

class ProfileCubit extends Cubit<ProfileState> {
  final ProfileRepository repository;
  ProfileCubit(this.repository) : super(const ProfileState());

  Future<void> loadProfile({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(status: ProfileStatus.loading, clearError: true));
    }
    try {
      final profile = await repository.getProfile();
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: profile,
          clearError: true,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed) return;
      if (silent && state.profile != null) {
        _emitToast(e.message, isError: true);
      } else {
        emit(
          state.copyWith(
            status: ProfileStatus.failure,
            errorMessage: e.message,
          ),
        );
      }
    } catch (_) {
      if (isClosed) return;
      if (silent && state.profile != null) {
        _emitToast('تعذّر تحديث البيانات', isError: true);
      } else {
        emit(
          state.copyWith(
            status: ProfileStatus.failure,
            errorMessage: 'حدث خطأ غير متوقع',
          ),
        );
      }
    }
  }

  Future<void> saveProfile({
    required String name,
    required String email,
    required String phone,
    String? avatarPath,
  }) async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        activeAction: ProfileActionType.savingProfile,
        clearToast: true,
      ),
    );
    try {
      final updated = await repository.updateProfile(
        name: name,
        email: email,
        phone: phone,
        avatarPath: avatarPath,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: updated,
          activeAction: ProfileActionType.none,
          toastMessage: 'تم تحديث بيانات الملف الشخصي بنجاح.',
          isToastError: false,
        ),
      );
      emit(state.copyWith(clearToast: true));
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(activeAction: ProfileActionType.none));
      _emitToast(e.message, isError: true);
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(activeAction: ProfileActionType.none));
      _emitToast('تعذّر حفظ التعديلات', isError: true);
    }
  }

  Future<void> deleteAvatar() async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        activeAction: ProfileActionType.deletingAvatar,
        clearToast: true,
      ),
    );
    try {
      final updated = await repository.deleteAvatar();
      if (isClosed) return;
      emit(
        state.copyWith(
          status: ProfileStatus.loaded,
          profile: updated,
          activeAction: ProfileActionType.none,
          toastMessage: 'تم حذف الصورة الشخصية.',
          isToastError: false,
        ),
      );
      emit(state.copyWith(clearToast: true));
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(activeAction: ProfileActionType.none));
      _emitToast(e.message, isError: true);
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(activeAction: ProfileActionType.none));
      _emitToast('تعذّر حذف الصورة الشخصية', isError: true);
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        activeAction: ProfileActionType.changingPassword,
        passwordChanged: false,
        clearToast: true,
      ),
    );
    try {
      final msg = await repository.changePassword(
        currentPassword: currentPassword,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          activeAction: ProfileActionType.none,
          passwordChanged: true,
          toastMessage: msg,
          isToastError: false,
        ),
      );
      emit(state.copyWith(clearToast: true, passwordChanged: false));
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(activeAction: ProfileActionType.none));
      _emitToast(e.message, isError: true);
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(activeAction: ProfileActionType.none));
      _emitToast('تعذّر تغيير كلمة المرور', isError: true);
    }
  }

  void _emitToast(String message, {required bool isError}) {
    emit(
      state.copyWith(
        toastMessage: message,
        isToastError: isError,
      ),
    );
    emit(state.copyWith(clearToast: true, isToastError: false));
  }
}