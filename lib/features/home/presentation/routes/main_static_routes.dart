import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../di/service_locator.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/pages/login_page.dart';
import '../../../chat/presentation/bloc/chat_bloc.dart';
import '../../../chat/presentation/pages/chat_page.dart';
import '../../../gamepad/presentation/routes/gamepad_routes.dart';
import '../../../light_control/presentation/routes/light_control_routes.dart';
import '../../../servo/presentation/routes/servo_routes.dart';
import '../../../temperature/presentation/routes/temperature_routes.dart';

final mainStaticRoutes = [
  ...gamepadRoutes,
  ...temperatureRoutes,
  ...servoRoutes,
  ...lightControlRoutes,

  //validate if there is a session open if not redirect to login
  GoRoute(
    path: ChatPage.routeName,
    name: ChatPage.routeName,
    redirect: (context, state) async {
      final hasSession = await context.read<AuthBloc>().hasActiveSession();
      return hasSession ? null : LoginPage.routeName;
    },
    builder: (context, state) {
      return BlocProvider(
        create: (_) => getIt<ChatBloc>(),
        child: const ChatPage(),
      );
    },
  ),
];
