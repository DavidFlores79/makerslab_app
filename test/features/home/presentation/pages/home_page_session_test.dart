// ABOUTME: Widget test for how HomePage refreshes its menu around an expired session
// ABOUTME: Uses a fake HomeBloc that records the requested menu loads
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:makerslab_app/core/network/session_expired_notifier.dart';
import 'package:makerslab_app/features/auth/data/models/user_model.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_event.dart';
import 'package:makerslab_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:makerslab_app/features/home/presentation/bloc/home_bloc.dart';
import 'package:makerslab_app/features/home/presentation/bloc/home_event.dart';
import 'package:makerslab_app/features/home/presentation/bloc/home_state.dart';
import 'package:makerslab_app/features/home/presentation/pages/home_page.dart';

import '../../../auth/auth_bloc_fakes.dart';

class _FakeHomeBloc extends Fake implements HomeBloc {
  int loads = 0;
  @override
  HomeState get state => HomeState();
  @override
  Stream<HomeState> get stream => const Stream.empty();
  @override
  void add(HomeEvent event) {
    if (event is LoadHomeData) loads++;
  }

  @override
  Future<void> close() async {}
}

// The default avatar is not bundled, so a 1x1 PNG stands in for it
class _AvatarBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (!key.endsWith('default_avatar.png')) return rootBundle.load(key);
    return ByteData.sublistView(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
      ),
    );
  }
}

void main() {
  testWidgets('reloads the menu on expiry and once after signing in again', (
    tester,
  ) async {
    final notifier = SessionExpiredNotifier();
    final authBloc = buildAuthBloc(FakeAuthRepository(), notifier);
    addTearDown(authBloc.close);
    final homeBloc = _FakeHomeBloc();
    final user = UserModel(name: 'Test');
    authBloc.add(AuthUserChanged(user));

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>.value(value: authBloc),
          BlocProvider<HomeBloc>.value(value: homeBloc),
        ],
        child: DefaultAssetBundle(
          bundle: _AvatarBundle(),
          child: const MaterialApp(
            locale: Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: HomePage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(homeBloc.loads, 1);

    notifier.notify();
    await tester.pumpAndSettle();
    expect(homeBloc.loads, 2);

    authBloc.add(AuthUserChanged(user));
    await tester.pumpAndSettle();
    expect(homeBloc.loads, 3);

    authBloc.add(AuthUserChanged(user));
    await tester.pumpAndSettle();
    expect(homeBloc.loads, 3);
  });
}
