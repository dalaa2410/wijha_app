import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/staff_trip.dart';
import '../../domain/repositories/staff_repository.dart';

enum StaffTripsStatus { loading, loaded, failure }

int _byTime(StaffTrip a, StaffTrip b) {
  final x = a.departureTime;
  final y = b.departureTime;
  if (x == null && y == null) return 0;
  if (x == null) return 1;
  if (y == null) return -1;
  return x.compareTo(y);
}

class StaffTripsState extends Equatable {
  final StaffTripsStatus status;
  final List<StaffTrip> trips;
  final String? errorMessage;

  const StaffTripsState({
    this.status = StaffTripsStatus.loading,
    this.trips = const [],
    this.errorMessage,
  });

  @override
  List<Object?> get props => [status, trips, errorMessage];
}

class StaffTripsCubit extends Cubit<StaffTripsState> {
  final StaffRepository repository;
  StaffTripsCubit(this.repository) : super(const StaffTripsState());

  // silent = true: لا نستبدل القائمة بدوران التحميل (للسحب للتحديث)،
  // وإن فشل التحديث الصامت نُبقي القائمة المعروضة
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const StaffTripsState());
    try {
      final trips = await repository.getTrips();
      if (isClosed) return;
      final sorted = [...trips]..sort(_byTime);
      emit(StaffTripsState(status: StaffTripsStatus.loaded, trips: sorted));
    } on ApiException catch (e) {
      if (isClosed) return;
      _fail(silent, e.message);
    } catch (_) {
      if (isClosed) return;
      _fail(silent, 'حدث خطأ غير متوقع');
    }
  }

  void _fail(bool silent, String message) {
    if (silent && state.trips.isNotEmpty) return;
    emit(StaffTripsState(status: StaffTripsStatus.failure, errorMessage: message));
  }
}