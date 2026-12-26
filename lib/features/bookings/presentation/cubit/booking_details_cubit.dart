import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wijha_app/core/network/api_exception.dart';
import '../../domain/entities/booking.dart';
import '../../domain/entities/payment_receipt.dart';
import '../../domain/entities/payment_session.dart';
import '../../domain/repositories/booking_repository.dart';

enum BookingFlow {
  active, // حجز معلّق والمهلة جارية
  startingPayment, // جارٍ طلب جلسة الدفع من الباك
  awaitingPayment, // صفحة الدفع مفتوحة في المتصفح
  verifyingPayment, // جارٍ سؤال الباك عن حالة الدفع
  confirmed, // حجز مدفوع ومؤكد
  expired, // انتهت المهلة
  conflict, // تعارض (409) عند بدء الدفع
  failure, // فشل مؤقت: يمكن المحاولة من جديد
  cancelling, // جارٍ الإلغاء
  cancelled, // تم الإلغاء
}

class BookingDetailsState extends Equatable {
  final Booking booking;
  final BookingFlow flow;
  final int secondsRemaining;
  final String? message;
  final PaymentSession? session; // جلسة تنتظر فتح صفحة الدفع (مرة واحدة)
  final PaymentReceipt? receipt; // إيصال يعرض شاشة النجاح (مرة واحدة)

  const BookingDetailsState({
    required this.booking,
    required this.flow,
    required this.secondsRemaining,
    this.message,
    this.session,
    this.receipt,
  });

  // الدفع: والحجز المؤقت قائم (يتعطل عند الانتهاء والتعارض والإلغاء)
  bool get canPay =>
      flow == BookingFlow.active ||
      flow == BookingFlow.awaitingPayment ||
      flow == BookingFlow.failure;

  // الإلغاء: للحجز المعلّق فقط (الباك يرفض إلغاء الحجز المؤكد المدفوع)
  bool get canCancel =>
      flow == BookingFlow.active ||
      flow == BookingFlow.awaitingPayment ||
      flow == BookingFlow.failure;

  // طلب قيد التنفيذ: نمنع الخروج والضغط
  bool get isBusy =>
      flow == BookingFlow.startingPayment ||
      flow == BookingFlow.verifyingPayment ||
      flow == BookingFlow.cancelling;

  BookingDetailsState copyWith({
    Booking? booking,
    BookingFlow? flow,
    int? secondsRemaining,
    String? message,
    PaymentSession? session,
    PaymentReceipt? receipt,
    bool clearMessage = false,
    bool clearSession = false,
    bool clearReceipt = false,
  }) {
    return BookingDetailsState(
      booking: booking ?? this.booking,
      flow: flow ?? this.flow,
      secondsRemaining: secondsRemaining ?? this.secondsRemaining,
      message: clearMessage ? null : (message ?? this.message),
      session: clearSession ? null : (session ?? this.session),
      receipt: clearReceipt ? null : (receipt ?? this.receipt),
    );
  }

  @override
  List<Object?> get props => [
    booking,
    flow,
    secondsRemaining,
    message,
    session,
    receipt,
  ];
}

class BookingDetailsCubit extends Cubit<BookingDetailsState> {
  final BookingRepository repository;
  Timer? _timer;
  PaymentSession? _lastSession; // آخر جلسة دفع (للإيصال)
  bool _verifying = false; // يمنع تشغيل تحققين معًا

  BookingDetailsCubit({required this.repository, required Booking booking})
    : super(
        BookingDetailsState(
          booking: booking,
          flow: _initialFlow(booking),
          secondsRemaining: _remaining(booking),
        ),
      );

  static BookingFlow _initialFlow(Booking b) => switch (b.effectiveStatus) {
    BookingStatus.pending => BookingFlow.active,
    BookingStatus.confirmed => BookingFlow.confirmed,
    BookingStatus.cancelled => BookingFlow.cancelled,
    BookingStatus.expired => BookingFlow.expired,
  };

  static int _remaining(Booking b) {
    final d = b.expiresAt.difference(DateTime.now()).inSeconds;
    return d < 0 ? 0 : d;
  }

  bool get _deadlinePassed => state.booking.isHoldExpired;

  // العدّاد يعمل فقط للحجز المعلّق
  void start() {
    if (state.flow != BookingFlow.active) return;
    _tick();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  // نحسب المتبقي من وقت الانتهاء نفسه في كل مرة (لا نعدّ تنازليًا)
  void _tick() {
    if (isClosed ||
        state.flow == BookingFlow.confirmed ||
        state.flow == BookingFlow.cancelled) {
      return;
    }
    final remaining = _remaining(state.booking);

    // أثناء الدفع في المتصفح لا نعلن الانتهاء بأنفسنا: الباك هو من يقرر
    // (قد يكون المستخدم دفع في آخر لحظة). والتحقق يعطي الحالة الصحيحة
    final canExpire =
        state.flow == BookingFlow.active || state.flow == BookingFlow.failure;

    if (remaining == 0 && canExpire) {
      _timer?.cancel();
      emit(state.copyWith(flow: BookingFlow.expired, secondsRemaining: 0));
    } else {
      emit(state.copyWith(secondsRemaining: remaining));
    }
  }

  // الخطوة 1 من الدفع: نطلب جلسة من الباك، ثم تفتح الواجهة صفحة الدفع
  Future<void> pay() async {
    if (!state.canPay) return;
    emit(state.copyWith(flow: BookingFlow.startingPayment, clearMessage: true));
    try {
      final session = await repository.startPayment(state.booking.id);
      if (isClosed) return;
      _lastSession = session;
      final updated =
          await repository.getBooking(state.booking.id) ?? state.booking;
      emit(
        state.copyWith(
          booking: updated,
          flow: BookingFlow.awaitingPayment,
          session: session,
        ),
      );
      emit(state.copyWith(clearSession: true)); // الجلسة تُستهلك مرة واحدة
    } on ConflictException catch (e) {
      if (isClosed) return;
      emit(state.copyWith(flow: BookingFlow.conflict, message: e.message));
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          flow: _deadlinePassed ? BookingFlow.expired : BookingFlow.failure,
          message: e.message,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          flow: BookingFlow.failure,
          message: 'حدث خطأ غير متوقع',
        ),
      );
    }
  }

  // الخطوة 2: نسأل الباك عن حالة الحجز (لا نعتمد على قول المستخدمة إنها دفعت).
  // يُستدعى عند العودة من المتصفح، وعند ضغط "تحقق من الدفع".
  // - من awaitingPayment: يظهر التحقق للمستخدمة ويحاول حتى 3 مرات
  // - من active (عودة عادية إلى التطبيق): تحقق صامت بمحاولة واحدة، بلا وميض في الواجهة
  Future<void> verifyPaymentOnServer() async {
    final previous = state.flow;
    if (isClosed || _verifying) return;
    if (previous != BookingFlow.awaitingPayment &&
        previous != BookingFlow.active) {
      return;
    }

    final silent = previous == BookingFlow.active;
    _verifying = true;
    if (!silent) {
      emit(
        state.copyWith(flow: BookingFlow.verifyingPayment, clearMessage: true),
      );
    }

    try {
      Booking? server;
      final attempts = silent ? 1 : 3;
      // قد يتأخر وصول التأكيد لحظات: نحاول بفارق ثانيتين
      for (var i = 0; i < attempts; i++) {
        if (i > 0) await Future.delayed(const Duration(seconds: 2));
        if (isClosed) return;
        server = await _readFromServer();
        if (server != null && server.status != BookingStatus.pending) break;
      }
      if (isClosed) return;
      _applyServerResult(server, previous: previous, silent: silent);
    } on ApiException catch (e) {
      if (isClosed) return;
      _restore(previous, silent: silent, message: e.message);
    } catch (_) {
      if (isClosed) return;
      _restore(
        previous,
        silent: silent,
        message: 'تعذّر التحقق من الدفع، حاولي مرة أخرى',
      );
    } finally {
      _verifying = false;
    }
  }

  Future<Booking?> _readFromServer() async {
    // وضع العرض الاحتياطي (بلا باك): جلسة mock:// تُعتبر مدفوعة محليًا
    if (_lastSession?.checkoutUrl.startsWith('mock://') ?? false) {
      final paid = state.booking.copyWith(status: BookingStatus.confirmed);
      try {
        await repository.saveBooking(paid);
      } catch (_) {}
      return paid;
    }
    return repository.refreshBooking(state.booking.id);
  }

  // نعيد الحالة التي كنا فيها قبل التحقق (ومعها رسالة إن لم يكن التحقق صامتًا)
  void _restore(
    BookingFlow previous, {
    required bool silent,
    required String message,
  }) {
    if (silent) return;
    emit(
      state.copyWith(
        flow: _deadlinePassed ? BookingFlow.expired : previous,
      ),
    );
    _toast(message);
  }

  void _applyServerResult(
    Booking? server, {
    required BookingFlow previous,
    required bool silent,
  }) {
    if (server == null) {
      _restore(
        previous,
        silent: silent,
        message: 'لم يظهر هذا الحجز في الخادم. حدّثي حجوزاتك ثم حاولي مجددًا',
      );
      return;
    }

    switch (server.status) {
      case BookingStatus.confirmed:
        _timer?.cancel();
        final receipt = PaymentReceipt(
          booking: server,
          session: PaymentSession(
            gateway:
                server.paymentGateway ?? _lastSession?.gateway ?? 'sandbox',
            sessionId:
                server.paymentReference ?? _lastSession?.sessionId ?? '',
            amount: server.totalPrice,
            currency: server.currency,
            checkoutUrl: server.paymentUrl ?? _lastSession?.checkoutUrl ?? '',
          ),
          paidAt: server.confirmedAt ?? DateTime.now(),
        );
        emit(
          state.copyWith(
            booking: server,
            flow: BookingFlow.confirmed,
            receipt: receipt,
          ),
        );
        emit(state.copyWith(clearReceipt: true)); // الإيصال يُستهلك مرة واحدة
      case BookingStatus.cancelled:
        _timer?.cancel();
        emit(state.copyWith(booking: server, flow: BookingFlow.cancelled));
      case BookingStatus.expired:
        _timer?.cancel();
        emit(
          state.copyWith(
            booking: server,
            flow: BookingFlow.expired,
            secondsRemaining: 0,
          ),
        );
      case BookingStatus.pending:
        if (server.isHoldExpired) {
          _timer?.cancel();
          emit(
            state.copyWith(
              booking: server,
              flow: BookingFlow.expired,
              secondsRemaining: 0,
            ),
          );
        } else if (silent) {
          // عودة عادية إلى التطبيق ولم يتغير شيء: لا نفعل شيئًا
          return;
        } else {
          emit(state.copyWith(booking: server, flow: previous));
          _toast(
            'لم يصل تأكيد الدفع من الخادم بعد. إن أكملتِ الدفع '
            'فانتظري قليلًا ثم اضغطي «تحقق من الدفع»',
          );
        }
    }
  }

  // إلغاء الحجز المعلّق
  Future<void> cancel() async {
    if (!state.canCancel) return;

    emit(state.copyWith(flow: BookingFlow.cancelling, clearMessage: true));
    try {
      await repository.cancelBooking(state.booking.id);
      if (isClosed) return;
      _timer?.cancel();
      emit(
        state.copyWith(
          booking: state.booking.copyWith(status: BookingStatus.cancelled),
          flow: BookingFlow.cancelled,
        ),
      );
    } on ApiException catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          flow: _deadlinePassed ? BookingFlow.expired : BookingFlow.failure,
          message: e.message,
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        state.copyWith(
          flow: BookingFlow.failure,
          message: 'تعذّر إلغاء الحجز، حاول مرة أخرى',
        ),
      );
    }
  }

  // رسالة عابرة: نصدرها ثم نمسحها لتظهر مرة واحدة
  void _toast(String text) {
    emit(state.copyWith(message: text));
    emit(state.copyWith(clearMessage: true));
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}