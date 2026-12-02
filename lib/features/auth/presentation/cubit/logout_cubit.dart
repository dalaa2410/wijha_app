import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/auth_repository.dart';
import 'request_state.dart';

class LogoutCubit extends Cubit<RequestState> {
  final AuthRepository repository;
  LogoutCubit(this.repository) : super(const RequestState());

  Future<void> logout() async {
    emit(const RequestState(status: RequestStatus.loading));
    await repository.logout();
    if (isClosed) return;
    emit(const RequestState(status: RequestStatus.success));
  }
}