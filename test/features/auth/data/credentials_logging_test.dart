// ABOUTME: Tests that tokens, passwords and OTP codes never reach the device logs
// ABOUTME: Captures everything printed while signing in, verifying codes and checking the session
import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/data/services/logger_service.dart';
import 'package:makerslab_app/core/network/dio_client.dart';
import 'package:makerslab_app/core/network/session_expired_notifier.dart';
import 'package:makerslab_app/core/storage/secure_storage_service.dart';
import 'package:makerslab_app/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:makerslab_app/features/auth/data/datasources/auth_token_local_datasource.dart';
import 'package:makerslab_app/features/auth/data/datasources/auth_user_local_datasource.dart';
import 'package:makerslab_app/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:makerslab_app/features/auth/domain/usecases/confirm_sign_up.dart';
import 'package:makerslab_app/features/auth/domain/usecases/resend_registration_code.dart';
import 'package:makerslab_app/features/auth/domain/usecases/resend_sign_up_code.dart';
import 'package:makerslab_app/features/auth/domain/usecases/verify_registration.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/otp/otp_bloc.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/otp/otp_event.dart';

const _password = 'S3cretPassword';
const _otp = '739154';
final _payload = base64Url.encode(
  utf8.encode(
    jsonEncode({
      'uid': 'u1',
      'exp':
          DateTime.now().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/
          1000,
    }),
  ),
);
final _token = 'eyJhbGciOiJIUzI1NiJ9.$_payload.signature';

class _ApiAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode({
      'jwt': _token,
      'data': {'name': 'Test'},
    }),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

Future<String> _captureLogs(Future<void> Function() action) async {
  final logs = StringBuffer();
  final originalDebugPrint = debugPrint;
  debugPrint = (message, {wrapWidth}) => logs.writeln(message);
  try {
    await runZoned(
      action,
      zoneSpecification: ZoneSpecification(
        print: (_, __, ___, line) => logs.writeln(line),
      ),
    );
  } finally {
    debugPrint = originalDebugPrint;
  }
  return logs.toString();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Dio dio;
  late AuthTokenLocalDataSourceImpl tokens;
  late AuthRepositoryImpl repository;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    const storage = FlutterSecureStorage();
    dio =
        DioClient(
            secureStorage: storage,
            sessionExpiredNotifier: SessionExpiredNotifier(),
          ).dio
          ..httpClientAdapter = _ApiAdapter();
    final secureStorage = SecureStorageService(storage);
    tokens = AuthTokenLocalDataSourceImpl(secureStorage: secureStorage);
    repository = AuthRepositoryImpl(
      tokenLocalDataSource: tokens,
      userLocalDataSource: AuthUserLocalDataSourceImpl(secureStorage: storage),
      remoteDataSource: AuthRemoteDataSourceImpl(
        dio: dio,
        logger: LoggerService(),
      ),
    );
  });

  void expectNoCredentials(String logs) {
    expect(logs, isNotEmpty);
    for (final secret in [_token, _token.substring(0, 20), _payload]) {
      expect(logs, isNot(contains(secret)));
    }
    expect(logs, isNot(contains(_password)));
    expect(logs, isNot(contains(_otp)));
  }

  test('signing in and using the session logs no credentials', () async {
    final logs = await _captureLogs(() async {
      final result = await repository.signInWithPhone('5500000000', _password);
      expect(result.isRight(), isTrue);
      expect(await tokens.hasValidTokenStored(), isTrue);
      final response = await dio.get('/api/modules');
      expect(
        response.requestOptions.headers['Authorization'],
        contains(_token),
      );
    });
    expectNoCredentials(logs);
  });

  test('verifying OTP codes logs no credentials', () async {
    final logs = await _captureLogs(() async {
      final bloc =
          OtpBloc(
              resendSignUpCode: ResendSignUpCode(repository: repository),
              confirmSignUp: ConfirmSignUp(repository: repository),
              verifyRegistration: VerifyRegistration(repository: repository),
              resendRegistrationCode: ResendRegistrationCode(
                repository: repository,
              ),
            )
            ..add(OtpConfirmPressed(id: 'u1', code: _otp))
            ..add(OtpVerifyRegistration(registrationId: 'r1', otp: _otp));
      await pumpEventQueue(times: 200);
      await bloc.close();
      expect(await tokens.hasValidTokenStored(), isTrue);
    });
    expectNoCredentials(logs);
  });

  test('a malformed token is rejected without logging its content', () async {
    final payload = base64Url.encode(utf8.encode('private-claims'));
    await tokens.cacheTokens(accessToken: 'a.$payload.b', refreshToken: '');
    final logs = await _captureLogs(() async {
      expect(await tokens.hasValidTokenStored(), isFalse);
    });
    expect(logs, isNot(contains('private-claims')));
    expect(logs, isNot(contains(payload)));
  });
}
