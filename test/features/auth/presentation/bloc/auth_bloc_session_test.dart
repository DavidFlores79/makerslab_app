// ABOUTME: Unit tests for how AuthBloc detects and closes an expired session
// ABOUTME: Covers the token check, 401 notifications, simultaneous failures and storage errors
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/error/failure.dart';
import 'package:makerslab_app/core/network/session_expired_notifier.dart';
import 'package:makerslab_app/features/auth/data/models/user_model.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_state.dart';

import '../../auth_bloc_fakes.dart';

void main() {
  late FakeAuthRepository repository;
  late SessionExpiredNotifier notifier;
  late AuthBloc bloc;
  late List<AuthState> states;

  setUp(() async {
    repository = FakeAuthRepository();
    notifier = SessionExpiredNotifier();
    bloc = buildAuthBloc(repository, notifier);
    bloc.add(AuthUserChanged(UserModel(name: 'Test')));
    await pumpEventQueue();
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() => bloc.close());

  test('keeps the session while the token is valid', () async {
    expect(await bloc.hasActiveSession(), isTrue);
    await pumpEventQueue();
    expect(states, isEmpty);
  });

  test('closes the session when the token expired', () async {
    repository.tokenValid = false;
    expect(await bloc.hasActiveSession(), isFalse);
    await pumpEventQueue();
    expect(states.single, isA<SessionExpired>());
    expect(repository.logouts, 1);
  });

  test('closes the session once when several requests get a 401', () async {
    notifier
      ..notify()
      ..notify()
      ..notify();
    await pumpEventQueue();
    expect(states.single, isA<SessionExpired>());
  });

  test('closes the session even if clearing storage fails', () async {
    repository.logoutResult = const Left(CacheFailure('x'));
    notifier.notify();
    await pumpEventQueue();
    expect(states.single, isA<SessionExpired>());
  });

  test('reports no session when signed out', () async {
    bloc.add(AuthUserChanged(null));
    await pumpEventQueue();
    states.clear();
    expect(await bloc.hasActiveSession(), isFalse);
    notifier.notify();
    await pumpEventQueue();
    expect(states, isEmpty);
    expect(repository.logouts, 0);
  });
}
