// ABOUTME: Shared fakes for building an AuthBloc in tests
// ABOUTME: The fake repository controls whether the stored token is valid and counts logouts
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/error/failure.dart';
import 'package:makerslab_app/core/network/session_expired_notifier.dart';
import 'package:makerslab_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:makerslab_app/features/auth/domain/usecases/change_password.dart';
import 'package:makerslab_app/features/auth/domain/usecases/check_session.dart';
import 'package:makerslab_app/features/auth/domain/usecases/forgot_password.dart';
import 'package:makerslab_app/features/auth/domain/usecases/get_user_from_cache.dart';
import 'package:makerslab_app/features/auth/domain/usecases/login_user.dart';
import 'package:makerslab_app/features/auth/domain/usecases/logout_user.dart';
import 'package:makerslab_app/features/auth/domain/usecases/register_user.dart';
import 'package:makerslab_app/features/auth/domain/usecases/signin_with_phone.dart';
import 'package:makerslab_app/features/auth/domain/usecases/update_profile.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_bloc.dart';

class FakeAuthRepository extends Fake implements AuthRepository {
  bool tokenValid = true;
  int logouts = 0;
  Either<Failure, void> logoutResult = const Right(null);

  @override
  Future<bool> hasTokenStored() async => tokenValid;

  @override
  Future<Either<Failure, void>> logout() async {
    logouts++;
    return logoutResult;
  }
}

AuthBloc buildAuthBloc(
  FakeAuthRepository repository,
  SessionExpiredNotifier notifier,
) => AuthBloc(
  loginUser: LoginUser(repository: repository),
  signinWithPhone: SigninWithPhone(repository: repository),
  registerUser: RegisterUser(repository: repository),
  changePassword: ChangePassword(repository: repository),
  forgotPassword: ForgotPassword(repository: repository),
  checkSession: CheckSession(repository: repository),
  getUserFromCache: GetUserFromCache(repository: repository),
  logoutUser: LogoutUser(repository: repository),
  updateProfile: UpdateProfile(repository: repository),
  sessionExpiredNotifier: notifier,
);
