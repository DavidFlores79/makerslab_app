// ABOUTME: Unit tests for how AuthInterceptor reports rejected sessions
// ABOUTME: Uses a stub HTTP adapter and in-memory secure storage instead of the real API
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/config/api_config.dart';
import 'package:makerslab_app/core/network/dio_client.dart';
import 'package:makerslab_app/core/network/session_expired_notifier.dart';
import 'package:makerslab_app/core/storage/secure_storage_keys.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.status);
  final int status;
  RequestOptions? lastRequest;
  Future<void> Function()? beforeResponse;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    await beforeResponse?.call();
    return ResponseBody.fromString(
      '{"message":"x"}',
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const token = 'stored-token-longer-than-twenty-chars';
  const storage = FlutterSecureStorage();
  late int notifications;
  late _StubAdapter lastAdapter;

  Future<void> request(
    String path,
    _StubAdapter adapter, {
    bool accept401 = false,
  }) async {
    lastAdapter = adapter;
    final notifier = SessionExpiredNotifier();
    notifier.stream.listen((_) => notifications++);
    final dio =
        DioClient(secureStorage: storage, sessionExpiredNotifier: notifier).dio
          ..httpClientAdapter = adapter;
    if (accept401) {
      await dio.post(
        path,
        options: Options(validateStatus: (s) => s != null && s < 500),
      );
    } else {
      await expectLater(dio.post(path), throwsA(isA<DioException>()));
    }
    await pumpEventQueue();
  }

  setUp(() {
    notifications = 0;
    FlutterSecureStorage.setMockInitialValues({
      SecureStorageKeys.accessToken: token,
    });
  });

  test('reports a 401 for the stored session', () async {
    await request('/api/chat/start', _StubAdapter(401));
    expect(notifications, 1);
    expect(lastAdapter.lastRequest!.headers['Authorization'], 'Bearer $token');
  });

  test('reports a 401 when the request accepts that status', () async {
    await request(ApiConfig.usersEndpoint, _StubAdapter(401), accept401: true);
    expect(notifications, 1);
  });

  test('keeps the token and session away from other hosts', () async {
    await request('https://images.example.com/a.png', _StubAdapter(401));
    expect(notifications, 0);
    expect(
      lastAdapter.lastRequest!.headers.containsKey('Authorization'),
      isFalse,
    );
  });

  test('ignores other errors', () async {
    await request('/api/chat/start', _StubAdapter(500));
    expect(notifications, 0);
  });

  test('ignores wrong credentials on login', () async {
    await request(ApiConfig.phoneSignInEndpoint, _StubAdapter(401));
    expect(notifications, 0);
  });

  test('ignores a late 401 after the user signed in again', () async {
    final adapter = _StubAdapter(401)
      ..beforeResponse =
          () => storage.write(
            key: SecureStorageKeys.accessToken,
            value: 'another-token-longer-than-twenty',
          );
    await request('/api/chat/start', adapter);
    expect(notifications, 0);
  });
}
