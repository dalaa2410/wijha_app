import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/ticket_check_in.dart';
import '../../domain/repositories/staff_repository.dart';

enum ScanStatus { idle, verifying, success, failure }

class ScanState extends Equatable {
  final ScanStatus status;
  final TicketCheckIn? result; // عند النجاح
  final String? message; // رسالة الباك (نجاح أو رفض)

  const ScanState({this.status = ScanStatus.idle, this.result, this.message});

  @override
  List<Object?> get props => [status, result, message];
}

class ScanTicketCubit extends Cubit<ScanState> {
  final StaffRepository repository;
  final int tripId;

  // الكاميرا تلتقط الرمز نفسه عشرات المرات في الثانية: نمنع التكرار
  String? _lastCode;
  DateTime? _lastAt;
  static const _cooldown = Duration(seconds: 3);

  ScanTicketCubit(this.repository, this.tripId) : super(const ScanState());

  Future<void> verify(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty) return;

    // أثناء التحقق أو عرض نتيجة: نتجاهل أي قراءة جديدة
    if (state.status != ScanStatus.idle) return;

    final now = DateTime.now();
    if (code == _lastCode &&
        _lastAt != null &&
        now.difference(_lastAt!) < _cooldown) {
      return;
    }
    _lastCode = code;
    _lastAt = now;

    emit(const ScanState(status: ScanStatus.verifying));
    try {
      final result = await repository.verifyTicket(
        ticketCode: code,
        tripId: tripId,
      );
      if (isClosed) return;
      emit(
        ScanState(
          status: ScanStatus.success,
          result: result,
          message: result.message,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(ScanState(status: ScanStatus.failure, message: e.message));
    } catch (_) {
      if (isClosed) return;
      emit(
        const ScanState(
          status: ScanStatus.failure,
          message: 'حدث خطأ غير متوقع',
        ),
      );
    }
  }

  // "مسح التالي": نعود للاستعداد، وتبدأ مهلة منع التكرار من الآن
  // حتى لا تُقرأ التذكرة نفسها فورًا ما دامت أمام الكاميرا
  void next() {
    if (state.status != ScanStatus.success &&
        state.status != ScanStatus.failure) {
      return;
    }
    _lastAt = DateTime.now();
    emit(const ScanState());
  }
}