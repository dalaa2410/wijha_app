import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/session/session_manager.dart';
import '../../domain/repositories/auth_repository.dart';
import 'request_state.dart';

class LogoutCubit extends Cubit<RequestState> {
  final AuthRepository repository;
  final SessionManager session;
  LogoutCubit(this.repository, this.session) : super(const RequestState());

  Future<void> logout() async {
    if (state.status == RequestStatus.loading) return;
    emit(const RequestState(status: RequestStatus.loading));
    try {
      // 1) إبطال الـ Token في الباك (بأفضل جهد، لا يرمي خطأ)
      await repository.logout();
    } finally {
      // 2) مسح الجلسة وكل بياناتها المحلية (الـ Token وحجوزاتي)
      await session.clear();
    }
    if (isClosed) return;
    emit(const RequestState(status: RequestStatus.success));
  }
}