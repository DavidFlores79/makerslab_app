// lib/di/service_locator.dart

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:makerslab_app/features/home/domain/usecases/get_combined_menu.dart';
import 'package:makerslab_app/features/home/domain/usecases/get_home_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/home_modules_seed.dart';
import '../core/data/repositories/bluetooth_repository_impl.dart';
import '../core/data/services/logger_service.dart';
import '../core/data/services/permission_handler.dart';
import '../core/domain/repositories/bluetooth_repository.dart';
import '../core/domain/usecases/bluetooth/connect_device.dart';
import '../core/domain/usecases/bluetooth/disconnect_device.dart';
import '../core/domain/usecases/bluetooth/discover_devices.dart';
import '../core/domain/usecases/bluetooth/get_bluetooth_data_stream.dart';
import '../core/domain/usecases/bluetooth/send_bluetooth_string.dart';
import '../core/network/dio_client.dart';
import '../core/network/session_expired_notifier.dart';
import '../core/domain/repositories/file_sharing_repository.dart';
import '../core/data/services/bluetooth_service.dart';
import '../core/data/services/file_sharing_service.dart';
import '../core/data/repositories/file_sharing_repository_impl.dart';
import '../core/presentation/bloc/bluetooth/bluetooth_bloc.dart';
import '../core/storage/secure_storage_service.dart';
import '../core/ui/snackbar_service.dart';
import '../core/domain/usecases/share_file_usecase.dart';
import '../features/auth/data/datasources/auth_remote_datasource.dart';
import '../features/auth/data/datasources/auth_token_local_datasource.dart';
import '../features/auth/data/datasources/auth_user_local_datasource.dart';
import '../features/auth/data/repositories/auth_repository_impl.dart';
import '../features/auth/domain/repositories/auth_repository.dart';
import '../features/auth/domain/usecases/change_password.dart';
import '../features/auth/domain/usecases/check_session.dart';
import '../features/auth/domain/usecases/confirm_sign_up.dart';
import '../features/auth/domain/usecases/forgot_password.dart';
import '../features/auth/domain/usecases/get_user_from_cache.dart';
import '../features/auth/domain/usecases/login_user.dart';
import '../features/auth/domain/usecases/logout_user.dart';
import '../features/auth/domain/usecases/register_user.dart';
import '../features/auth/domain/usecases/resend_registration_code.dart';
import '../features/auth/domain/usecases/resend_sign_up_code.dart';
import '../features/auth/domain/usecases/signin_with_phone.dart';
import '../features/auth/domain/usecases/update_profile.dart';
import '../features/auth/domain/usecases/verify_registration.dart';
import '../features/auth/presentation/bloc/auth_bloc.dart';
import '../features/auth/presentation/bloc/otp/otp_bloc.dart';
import '../features/auth/presentation/bloc/register/register_cubit.dart';
import '../features/catalogs/data/datasources/catalogs_remote_datasource.dart';
import '../features/catalogs/data/repositories/catalogs_repository_impl.dart';
import '../features/catalogs/domain/repositories/catalogs_repository.dart';
import '../features/catalogs/domain/usecases/get_countries.dart';
import '../features/legal/data/datasources/legal_remote_datasource.dart';
import '../features/legal/data/repositories/legal_repository_impl.dart';
import '../features/legal/domain/repositories/legal_repository.dart';
import '../features/legal/domain/usecases/get_legal_document.dart';
import '../features/legal/presentation/bloc/legal_bloc.dart';
import '../features/chat/data/datasources/chat_local_datasource_impl.dart';
import '../features/chat/data/datasources/chat_remote_datasource.dart';
import '../features/chat/data/repositories/chat_repository_impl.dart';
import '../features/chat/domain/repositories/chat_repository.dart';
import '../features/chat/domain/usecases/get_chat_data_usecase.dart';
import '../features/chat/domain/usecases/send_file_message_usecase.dart';
import '../features/chat/domain/usecases/send_image_message_usecase.dart';
import '../features/chat/domain/usecases/send_message_usecase.dart';
import '../features/chat/domain/usecases/send_text_message_usecase.dart';
import '../features/chat/domain/usecases/start_chat_session_usecase.dart';
import '../features/chat/domain/usecases/upload_file_usecase.dart';
import '../features/chat/presentation/bloc/chat_bloc.dart';
import '../features/gamepad/data/repositories/gamepad_repository_impl.dart';
import '../features/gamepad/domain/repositories/gamepad_repository.dart';
import '../features/gamepad/presentation/bloc/gamepad_bloc.dart';
import '../features/home/data/datasources/home_local_datasource_impl.dart';
import '../features/home/data/datasources/home_remote_datesource.dart';
import '../features/home/data/datasources/module_detail_json_parser.dart';
import '../features/home/data/repositories/home_repository_impl.dart';
import '../features/home/domain/repositories/home_repository.dart';
import '../features/home/domain/usecases/get_all_module_details.dart';
import '../features/home/domain/usecases/get_module_detail.dart';
import '../features/home/domain/usecases/get_remote_home_menu.dart';
import '../features/home/presentation/bloc/home_bloc.dart';
import '../features/light_control/data/repositories/light_control_repository_impl.dart';
import '../features/light_control/domain/repositories/light_control_repository.dart';
import '../features/light_control/presentation/bloc/light_control_bloc.dart';
import '../features/onboarding/data/repository/onboarding_repository_impl.dart';
import '../features/onboarding/domain/repositories/onboarding_repository.dart';
import '../features/onboarding/domain/usecases/mark_onboarding_completed_usecase.dart';
import '../features/onboarding/domain/usecases/should_show_onboarding_usecase.dart';
import '../features/onboarding/presentation/bloc/onboarding_bloc.dart';
import '../features/servo/data/repositories/servo_repository_impl.dart';
import '../features/servo/domain/repositories/servo_repository.dart';
import '../features/servo/domain/usecases/get_servo_position_usecase.dart';
import '../features/servo/domain/usecases/send_servo_position_usecase.dart';
import '../features/servo/presentation/bloc/servo_bloc.dart';
import '../features/temperature/data/datasources/temperature_local_datasource.dart';
import '../features/temperature/data/repositories/temperature_repository_impl.dart';
import '../features/temperature/domain/repositories/temperature_repository.dart';
import '../features/temperature/presentation/bloc/temperature_bloc.dart';
import '../core/data/datasources/heartbeat_local_datasource.dart';
import '../core/data/datasources/theme_local_datasource.dart';
import '../core/data/repositories/heartbeat_repository_impl.dart';
import '../core/data/repositories/theme_repository_impl.dart';
import '../core/domain/repositories/heartbeat_repository.dart';
import '../core/domain/repositories/theme_repository.dart';
import '../core/domain/usecases/load_heartbeat_preference_usecase.dart';
import '../core/domain/usecases/load_theme_preference_usecase.dart';
import '../core/domain/usecases/save_heartbeat_preference_usecase.dart';
import '../core/domain/usecases/save_theme_preference_usecase.dart';
import '../core/presentation/bloc/heartbeat/heartbeat_bloc.dart';
import '../core/presentation/bloc/theme/theme_bloc.dart';

// Importa tus repositorios, usecases, Blocs

final getIt = GetIt.instance;

Future<void> setupLocator() async {
  getIt.registerSingleton<ILogger>(LoggerService());
  final logger = getIt<ILogger>();
  final sharedPreferences = await SharedPreferences.getInstance();
  getIt.registerSingleton<SharedPreferences>(sharedPreferences);

  await seedDefaultModulesIfNeeded(sharedPreferences);

  getIt.registerLazySingleton<PermissionService>(
    () => PermissionService(logger: getIt<ILogger>()),
  );

  // Flutter Secure Storage
  getIt.registerLazySingleton(() => const FlutterSecureStorage());
  getIt.registerLazySingleton<ISecureStorageService>(
    () => SecureStorageService(getIt()),
  );

  // Bluetooth Service
  getIt.registerLazySingleton(() => BluetoothService());

  getIt.registerLazySingleton(() => SessionExpiredNotifier());

  // Dio client
  getIt.registerLazySingleton<Dio>(() {
    final dioClient = DioClient(
      secureStorage: getIt(),
      sessionExpiredNotifier: getIt(),
      // baseUrl optional override
    );
    return dioClient.dio;
  });

  // Snackbar Service
  getIt.registerSingleton<SnackbarService>(SnackbarService());

  //LocalDataSources
  getIt.registerLazySingleton<AuthUserLocalDataSourceImpl>(
    () => AuthUserLocalDataSourceImpl(secureStorage: getIt()),
  );
  getIt.registerLazySingleton<AuthTokenLocalDataSourceImpl>(
    () => AuthTokenLocalDataSourceImpl(secureStorage: getIt()),
  );
  getIt.registerLazySingleton<LocalChatDataSourceImpl>(
    () => LocalChatDataSourceImpl(),
  );

  final authTokenDataSource = AuthTokenLocalDataSourceImpl(
    secureStorage: getIt(),
  );
  final userLocalDataSource = AuthUserLocalDataSourceImpl(
    secureStorage: getIt(),
  );
  // JSON Parser for module details
  final moduleDetailJsonParser = ModuleDetailJsonParser(logger: logger);

  final homeLocalDatasource = HomeLocalDatasourceImpl(
    logger: logger,
    prefs: sharedPreferences,
    jsonParser: moduleDetailJsonParser,
  );
  final homeRemoteDatasource = HomeRemoteDataSourceImpl(dio: getIt());
  final chatLocalDataSource = LocalChatDataSourceImpl(logger: logger);

  // temperature local datasource
  getIt.registerLazySingleton<TemperatureLocalDataSource>(
    () => TemperatureLocalDataSourceImpl(prefs: getIt()),
  );

  // theme local datasource
  getIt.registerLazySingleton<ThemeLocalDataSource>(
    () => ThemeLocalDataSourceImpl(sharedPreferences: getIt()),
  );

  // heartbeat local datasource
  getIt.registerLazySingleton<HeartbeatLocalDataSource>(
    () => HeartbeatLocalDataSourceImpl(sharedPreferences: getIt()),
  );

  //remote data sources
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(dio: getIt(), logger: logger),
  );
  getIt.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(dio: getIt()),
  );

  getIt.registerLazySingleton<RemoteChatDataSource>(
    () => ChatRemoteDataSourceImpl(dio: getIt(), logger: logger),
  );

  getIt.registerLazySingleton<CatalogsRemoteDataSource>(
    () => CatalogsRemoteDataSourceImpl(dio: getIt()),
  );

  getIt.registerLazySingleton<LegalRemoteDataSource>(
    () => LegalRemoteDataSourceImpl(dio: getIt()),
  );

  // cubits
  getIt.registerFactory(() => RegisterCubit());

  // Services (low-level, no business logic)
  getIt.registerLazySingleton<FileSharingService>(() => FileSharingService());

  // Repositorios
  getIt.registerLazySingleton<FileSharingRepository>(
    () => FileSharingRepositoryImpl(service: getIt<FileSharingService>()),
  );

  getIt.registerLazySingleton<BluetoothRepository>(
    () => BluetoothRepositoryImpl(btService: getIt<BluetoothService>()),
  );

  getIt.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(
      localDatasource: homeLocalDatasource,
      remoteDatasource: homeRemoteDatasource,
    ),
  );
  getIt.registerLazySingleton<OnboardingRepository>(
    () =>
        OnboardingRepositoryImpl(sharedPreferences: getIt<SharedPreferences>()),
  );
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      tokenLocalDataSource: authTokenDataSource,
      userLocalDataSource: userLocalDataSource,
      remoteDataSource: getIt<AuthRemoteDataSource>(),
    ),
  );
  getIt.registerLazySingleton<ChatRepository>(
    () => ChatRepositoryImpl(
      localDataSource: chatLocalDataSource,
      remoteDataSource: getIt<RemoteChatDataSource>(),
    ),
  );
  // temperature repository
  getIt.registerLazySingleton<TemperatureRepository>(
    () => TemperatureRepositoryImpl(
      bluetoothRepository: getIt<BluetoothRepository>(),
      local: getIt<TemperatureLocalDataSource>(),
      heartbeatDataSource: getIt<HeartbeatLocalDataSource>(),
    ),
  );
  getIt.registerLazySingleton<LightControlRepository>(
    () => LightControlRepositoryImpl(
      bluetoothRepository: getIt<BluetoothRepository>(),
      heartbeatDataSource: getIt<HeartbeatLocalDataSource>(),
    ),
  );
  getIt.registerLazySingleton<ServoRepository>(
    () => ServoRepositoryImpl(
      bluetoothRepository: getIt<BluetoothRepository>(),
      heartbeatDataSource: getIt<HeartbeatLocalDataSource>(),
    ),
  );
  getIt.registerLazySingleton<GamepadRepository>(
    () => GamepadRepositoryImpl(
      bluetoothRepository: getIt<BluetoothRepository>(),
      heartbeatDataSource: getIt<HeartbeatLocalDataSource>(),
    ),
  );

  getIt.registerLazySingleton<CatalogsRepository>(
    () => CatalogsRepositoryImpl(remoteDataSource: getIt()),
  );

  getIt.registerLazySingleton<LegalRepository>(
    () => LegalRepositoryImpl(remoteDataSource: getIt()),
  );

  // Theme repository
  getIt.registerLazySingleton<ThemeRepository>(
    () => ThemeRepositoryImpl(localDataSource: getIt()),
  );

  // Heartbeat repository
  getIt.registerLazySingleton<HeartbeatRepository>(
    () => HeartbeatRepositoryImpl(localDataSource: getIt()),
  );

  // Use cases
  getIt.registerLazySingleton(() => ShareFileUseCase(getIt()));
  getIt.registerLazySingleton(() => MarkOnboardingCompletedUseCase(getIt()));
  getIt.registerLazySingleton(() => ShouldShowOnboardingUseCase(getIt()));
  getIt.registerLazySingleton(() => GetHomeMenu(repository: getIt()));
  getIt.registerLazySingleton(() => GetRemoteHomeMenu(repository: getIt()));
  getIt.registerLazySingleton(
    () => GetCombinedMenu(homeRepository: getIt(), checkSession: getIt()),
  );
  getIt.registerLazySingleton(() => GetModuleDetail(repository: getIt()));
  getIt.registerLazySingleton(() => GetAllModuleDetails(repository: getIt()));
  getIt.registerLazySingleton(() => GetCountries(repository: getIt()));
  getIt.registerLazySingleton(() => GetLegalDocument(legalRepository: getIt()));
  // Bluetooth usecases
  getIt.registerLazySingleton(
    () => DiscoverDevicesUseCase(repository: getIt()),
  );
  getIt.registerLazySingleton(() => ConnectDeviceUseCase(repository: getIt()));
  getIt.registerLazySingleton(
    () => DisconnectDeviceUseCase(repository: getIt()),
  );
  getIt.registerLazySingleton(
    () => GetBluetoothDataStreamUseCase(repository: getIt()),
  );
  getIt.registerLazySingleton(
    () => SendBluetoothStringUseCase(repository: getIt()),
  );

  getIt.registerLazySingleton(
    () => GetChatDataUseCase(getIt<ChatRepository>()),
  );
  getIt.registerLazySingleton(
    () => SendTextMessageUseCase(getIt<ChatRepository>()),
  );
  getIt.registerLazySingleton(
    () => SendImageMessageUseCase(getIt<ChatRepository>()),
  );
  getIt.registerLazySingleton(
    () => SendFileMessageUseCase(getIt<ChatRepository>()),
  );
  getIt.registerLazySingleton(
    () => StartChatSessionUseCase(repository: getIt<ChatRepository>()),
  );
  getIt.registerLazySingleton(() => LoginUser(repository: getIt()));
  getIt.registerLazySingleton(() => SigninWithPhone(repository: getIt()));
  getIt.registerLazySingleton(() => RegisterUser(repository: getIt()));
  getIt.registerLazySingleton(() => ChangePassword(repository: getIt()));
  getIt.registerLazySingleton(() => ForgotPassword(repository: getIt()));
  getIt.registerLazySingleton(() => CheckSession(repository: getIt()));
  getIt.registerLazySingleton(() => GetUserFromCache(repository: getIt()));
  getIt.registerLazySingleton(() => LogoutUser(repository: getIt()));
  getIt.registerLazySingleton(() => ResendSignUpCode(repository: getIt()));
  getIt.registerLazySingleton(() => ConfirmSignUp(repository: getIt()));
  getIt.registerLazySingleton(() => UpdateProfile(repository: getIt()));
  getIt.registerLazySingleton(() => VerifyRegistration(repository: getIt()));
  getIt.registerLazySingleton(
    () => ResendRegistrationCode(repository: getIt()),
  );
  getIt.registerLazySingleton(() => SendMessageUsecase(repository: getIt()));
  getIt.registerLazySingleton(() => UploadFile(repository: getIt()));
  getIt.registerLazySingleton(
    () => GetServoPositionUseCase(repository: getIt()),
  );
  getIt.registerLazySingleton(
    () => SendServoPositionUseCase(repository: getIt()),
  );

  // Theme use cases
  getIt.registerLazySingleton(
    () => LoadThemePreferenceUseCase(repository: getIt()),
  );
  getIt.registerLazySingleton(
    () => SaveThemePreferenceUseCase(repository: getIt()),
  );

  // Heartbeat use cases
  getIt.registerLazySingleton(
    () => LoadHeartbeatPreferenceUseCase(repository: getIt()),
  );
  getIt.registerLazySingleton(
    () => SaveHeartbeatPreferenceUseCase(repository: getIt()),
  );

  // Blocs
  getIt.registerFactory(() => OnboardingBloc(getIt(), getIt()));
  getIt.registerFactory(() => LegalBloc(getLegalDocument: getIt()));

  getIt.registerFactory(
    () => AuthBloc(
      loginUser: getIt(),
      registerUser: getIt(),
      changePassword: getIt(),
      forgotPassword: getIt(),
      checkSession: getIt(),
      getUserFromCache: getIt(),
      logoutUser: getIt(),
      signinWithPhone: getIt(),
      updateProfile: getIt(),
      sessionExpiredNotifier: getIt(),
    ),
  );

  getIt.registerFactory(
    () => OtpBloc(
      resendSignUpCode: getIt(),
      confirmSignUp: getIt(),
      verifyRegistration: getIt(),
      resendRegistrationCode: getIt(),
    ),
  );

  getIt.registerLazySingleton(
    () => BluetoothBloc(
      discoverDevicesUseCase: getIt(),
      connectDeviceUseCase: getIt(),
      disconnectDeviceUseCase: getIt(),
      permissionService: getIt(),
    ),
  );

  // Theme BLoC (singleton for global theme state)
  getIt.registerLazySingleton(
    () => ThemeBloc(loadThemeUseCase: getIt(), saveThemeUseCase: getIt()),
  );

  // Heartbeat BLoC (singleton for global heartbeat preference state)
  getIt.registerLazySingleton(
    () => HeartbeatBloc(
      loadHeartbeatUseCase: getIt(),
      saveHeartbeatUseCase: getIt(),
    ),
  );

  getIt.registerFactory(
    () => HomeBloc(
      getCombinedMenu: getIt(),
      getModuleDetail: getIt(),
      getAllModuleDetails: getIt(),
    ),
  );
  getIt.registerFactory(
    () => ChatBloc(
      repository: getIt<ChatRepository>(),
      getChatDataUseCase: getIt<GetChatDataUseCase>(),
      sendTextUseCase: getIt<SendTextMessageUseCase>(),
      sendImageUseCase: getIt<SendImageMessageUseCase>(),
      sendFileUseCase: getIt<SendFileMessageUseCase>(),
      logger: logger,
      startChatSession: getIt<StartChatSessionUseCase>(),
      sendMessageUsecase: getIt<SendMessageUsecase>(),
    ),
  );

  getIt.registerFactory<TemperatureBloc>(
    () => TemperatureBloc(
      getDataStreamUseCase: getIt<GetBluetoothDataStreamUseCase>(),
      sendStringUseCase: getIt<SendBluetoothStringUseCase>(),
      localDataSource: getIt<TemperatureLocalDataSource>(),
      bluetoothBloc: getIt<BluetoothBloc>(),
    ),
  );

  getIt.registerFactory<LightControlBloc>(
    () => LightControlBloc(
      getDataStreamUseCase: getIt<GetBluetoothDataStreamUseCase>(),
      sendStringUseCase: getIt<SendBluetoothStringUseCase>(),
      bluetoothBloc: getIt<BluetoothBloc>(),
    ),
  );

  getIt.registerFactory<ServoBloc>(
    () => ServoBloc(
      getDataStreamUseCase: getIt<GetBluetoothDataStreamUseCase>(),
      sendStringUseCase: getIt<SendBluetoothStringUseCase>(),
      bluetoothBloc: getIt<BluetoothBloc>(),
    ),
  );

  getIt.registerFactory<GamepadBloc>(
    () => GamepadBloc(
      getDataStreamUseCase: getIt<GetBluetoothDataStreamUseCase>(),
      sendStringUseCase: getIt<SendBluetoothStringUseCase>(),
      bluetoothBloc: getIt<BluetoothBloc>(),
    ),
  );
}
