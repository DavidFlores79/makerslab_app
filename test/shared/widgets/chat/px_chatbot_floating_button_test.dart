// ABOUTME: Widget tests for opening the chat with valid, expired and mid-chat expired sessions
// ABOUTME: Uses a stub login route and a fake ChatBloc so no network or storage is involved
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:makerslab_app/core/network/session_expired_notifier.dart';
import 'package:makerslab_app/core/ui/snackbar_service.dart';
import 'package:makerslab_app/features/auth/data/models/user_model.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:makerslab_app/features/auth/presentation/pages/login_page.dart';
import 'package:makerslab_app/features/chat/presentation/bloc/chat_bloc.dart';
import 'package:makerslab_app/features/chat/presentation/bloc/chat_event.dart';
import 'package:makerslab_app/features/chat/presentation/bloc/chat_state.dart';
import 'package:makerslab_app/features/chat/presentation/pages/chat_content.dart';
import 'package:makerslab_app/main_shell.dart';
import 'package:makerslab_app/shared/widgets/chat/px_chatbot_floating_button.dart';

import '../../../features/auth/auth_bloc_fakes.dart';

class _FakeChatBloc extends Fake implements ChatBloc {
  @override
  ChatState get state => ChatState.initial();
  @override
  Stream<ChatState> get stream => const Stream.empty();
  @override
  void add(ChatEvent event) {}
  @override
  Future<void> close() async {}
}

void main() {
  late FakeAuthRepository repository;
  late SessionExpiredNotifier notifier;
  late AuthBloc authBloc;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester) async {
    repository = FakeAuthRepository();
    notifier = SessionExpiredNotifier();
    authBloc = buildAuthBloc(repository, notifier)
      ..add(AuthUserChanged(UserModel(name: 'Test')));
    final router = GoRouter(
      initialLocation: '/module',
      routes: [
        ShellRoute(
          builder: (_, __, child) => MainShell(child: child),
          routes: [
            GoRoute(
              path: '/module',
              builder:
                  (_, __) => const Scaffold(
                    floatingActionButton: PxChatBotFloatingButton(
                      moduleKey: 'temperature',
                    ),
                  ),
            ),
          ],
        ),
        GoRoute(
          path: LoginPage.routeName,
          builder:
              (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () {
                    repository.tokenValid = true;
                    authBloc.add(AuthUserChanged(UserModel(name: 'Test')));
                    context.pop(true);
                  },
                  child: const Text('fake login'),
                ),
              ),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<ChatBloc>.value(value: _FakeChatBloc()),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          scaffoldMessengerKey: SnackbarService().messengerKey,
        ),
      ),
    );
    await settle(tester);
  }

  tearDown(() => authBloc.close());

  testWidgets('opens the chat with a valid session', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.byType(ChatContent), findsOneWidget);
  });

  testWidgets('asks for login when the token expired, then opens the chat', (
    tester,
  ) async {
    await pumpApp(tester);
    repository.tokenValid = false;
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    expect(find.byType(ChatContent), findsNothing);
    expect(find.textContaining('Tu sesión expiró'), findsOneWidget);

    await tester.tap(find.text('fake login'));
    await settle(tester);
    expect(find.byType(ChatContent), findsOneWidget);
  });

  testWidgets('closes the chat and asks for login on a 401, then reopens it', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);

    notifier.notify();
    await settle(tester);
    expect(find.byType(ChatContent), findsNothing);
    expect(find.text('fake login'), findsOneWidget);

    await tester.tap(find.text('fake login'));
    await settle(tester);
    expect(find.byType(ChatContent), findsOneWidget);
  });
}
