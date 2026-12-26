import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:wijha_app/core/config/app_config.dart';
import 'package:wijha_app/core/network/api_client.dart';
import 'package:wijha_app/core/network/auth_interceptor.dart';
import 'package:wijha_app/core/network/safe_log_interceptor.dart';
import 'package:wijha_app/core/network/token_storage.dart';
import 'package:wijha_app/core/session/session_manager.dart';
import 'package:wijha_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:wijha_app/features/auth/data/datasources/seat_data_source.dart';
import 'package:wijha_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:wijha_app/features/auth/data/repositories/seat_repository_impl.dart';
import 'package:wijha_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:wijha_app/features/auth/domain/repositories/seat_repository.dart';
import 'package:wijha_app/features/bookings/data/datasources/booking_local_data_source.dart';
import 'package:wijha_app/features/bookings/data/datasources/booking_remote_data_source.dart';
import 'package:wijha_app/features/bookings/data/repositories/booking_repository_impl.dart';
import 'package:wijha_app/features/bookings/domain/repositories/booking_repository.dart';
import 'package:wijha_app/features/trips/data/datasources/trip_data_source.dart';
import 'package:wijha_app/features/trips/data/repositories/trip_repository_impl.dart';
import 'package:wijha_app/features/trips/domain/repositories/trip_repository.dart';
import 'package:wijha_app/features/staff/data/datasources/staff_remote_data_source.dart';
import 'package:wijha_app/features/staff/data/repositories/staff_repository_impl.dart';
import 'package:wijha_app/features/staff/domain/repositories/staff_repository.dart';
import 'package:wijha_app/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:wijha_app/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:wijha_app/features/profile/domain/repositories/profile_repository.dart';
/// مفتاح واحد لوضع العرض الاحتياطي:
/// true  = الرحلات والمقاعد والدفع من بيانات تجريبية (بلا باك). الدخول يبقى حقيقيًا
/// false = كل شيء من الباك الحقيقي
const bool kUseMockData = false;

final sl = GetIt.instance; // service locator: مخزن مركزي للكائنات المشتركة

void setupDependencies() {
  sl.registerLazySingleton(() => TokenStorage());

  // إدارة الجلسة: مسح الـ Token وحجوزاتك المحلية عند الخروج أو انتهاء الجلسة
  sl.registerLazySingleton(
    () => SessionManager(
      sl<TokenStorage>(),
      cleanups: [() => sl<BookingLocalDataSource>().clear()],
    ),
  );
  sl.registerLazySingleton(() {
    final dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'ngrok-skip-browser-warning': 'true',
      },
    ));
    dio.interceptors.add(
      AuthInterceptor(
        sl<TokenStorage>(),
        onUnauthorized: () => sl<SessionManager>().expire(
          'انتهت الجلسة، سجّلي الدخول من جديد',
        ),
      ),
    );        if (kDebugMode) {
      // لا يطبع الترويسات (فيها الـ Token) ولا أجسام مسارات /auth/ (كلمة المرور)
      dio.interceptors.add(SafeLogInterceptor());
    }
    return ApiClient(dio);
  });

  // ----- المصادقة -----
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      AuthRemoteDataSource(sl<ApiClient>()),
      sl<TokenStorage>(),
    ),
  );

  // ----- المقاعد -----
  sl.registerLazySingleton<SeatRepository>(() {
    final SeatDataSource source = kUseMockData
        ? SeatMockDataSource()
        : SeatRemoteDataSource(sl<ApiClient>());
    return SeatRepositoryImpl(source);
  });

  // ----- الرحلات -----
  sl.registerLazySingleton<TripRepository>(() {
    final TripDataSource source = kUseMockData
        ? TripMockDataSource()
        : TripRemoteDataSource(sl<ApiClient>());
    return TripRepositoryImpl(source);
  });

  // ----- الحجوزات (الدفع والإلغاء من الباك + سجل محلي لحجوزاتي) -----
  sl.registerLazySingleton(() => BookingLocalDataSource());
  sl.registerLazySingleton<BookingRepository>(() {
    final BookingRemoteDataSource remote = kUseMockData
        ? BookingMockDataSource()
        : BookingApiDataSource(sl<ApiClient>());
    return BookingRepositoryImpl(remote, sl<BookingLocalDataSource>());
  });

// ----- مسار السائق (staff): من الباك دائمًا (لا يوجد وضع تجريبي) -----
  sl.registerLazySingleton<StaffRepository>(
    () => StaffRepositoryImpl(StaffRemoteDataSource(sl<ApiClient>())),
  );

// ----- الملف الشخصي (profile) -----
  sl.registerLazySingleton<ProfileRepository>(
    () => ProfileRepositoryImpl(
      ProfileRemoteDataSource(sl<ApiClient>()),
      sl<TokenStorage>(),
      staffRepository: sl<StaffRepository>(),
    ),
  );
}
