import '../../data/models/user_model.dart';

abstract class AuthEvent {}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;
  LoginRequested(this.email, this.password);
}

class SigninWithPhoneRequested extends AuthEvent {
  final String phone;
  final String password;
  SigninWithPhoneRequested(this.phone, this.password);
}

class LogoutRequested extends AuthEvent {}

class SessionExpirationDetected extends AuthEvent {}

class RegisterRequested extends AuthEvent {
  final String name;
  final String phone;
  final String password;

  RegisterRequested({
    required this.name,
    required this.phone,
    required this.password,
  });
}

class ChangePasswordRequested extends AuthEvent {
  final String confirmPassword;
  final String newPassword;
  ChangePasswordRequested(this.confirmPassword, this.newPassword);
}

class ForgotPasswordRequested extends AuthEvent {
  final String phone;
  ForgotPasswordRequested(this.phone);
}

class CheckAuthStatus extends AuthEvent {}

class RegistrationConfirmed extends AuthEvent {
  final UserModel user;
  final String token;
  RegistrationConfirmed({required this.user, required this.token});
}

class AuthUserChanged extends AuthEvent {
  final UserModel? user;
  AuthUserChanged(this.user);
}

class UpdateProfileRequested extends AuthEvent {
  final String userId;
  final String? name;
  final String? email;
  final String? phone;
  final String? image;

  UpdateProfileRequested({
    required this.userId,
    this.name,
    this.email,
    this.phone,
    this.image,
  });
}
