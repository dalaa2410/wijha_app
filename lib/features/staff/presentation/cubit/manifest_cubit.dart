import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/trip_manifest.dart';
import '../../domain/repositories/staff_repository.dart';

enum ManifestStatus { loading, loaded, failure }

class ManifestState extends Equatable {
  final ManifestStatus status;
  final TripManifest? manifest;
  final String? errorMessage;

  const ManifestState({
    this.status = ManifestStatus.loading,
    this.manifest,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [status, manifest, errorMessage];
}

class ManifestCubit extends Cubit<ManifestState> {
  final StaffRepository repository;
  final int tripId;
  ManifestCubit(this.repository, this.tripId) : super(const ManifestState());

  // silent = true: تحديث دون دوران تحميل، وإن فشل نُبقي ما هو معروض
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(const ManifestState());
    try {
      final m = await repository.getManifest(tripId);
      if (isClosed) return;
      emit(ManifestState(status: ManifestStatus.loaded, manifest: m));
    } on ApiException catch (e) {
      if (isClosed) return;
      _fail(silent, e.message);
    } catch (_) {
      if (isClosed) return;
      _fail(silent, 'حدث خطأ غير متوقع');
    }
  }

  void _fail(bool silent, String message) {
    if (silent && state.manifest != null) return;
    emit(ManifestState(status: ManifestStatus.failure, errorMessage: message));
  }
}