// lib/main_shell.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'core/app_keys.dart';
import 'core/ui/snackbar_service.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'shared/widgets/app_drawer.dart';
import 'shared/widgets/index.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child});
  final Widget child;

  static final _mainTabs = ['/home', '/profile'];

  int _getCurrentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    for (int i = 0; i < _mainTabs.length; i++) {
      if (location.endsWith(_mainTabs[i])) {
        return i;
      }
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _getCurrentIndex(context);
    final showBottomBar = currentIndex >= 0;

    return Scaffold(
      key: mainScaffoldKey,
      drawer: PxAppDrawer(),
      body: BlocListener<AuthBloc, AuthState>(
        listenWhen: (_, state) => state is SessionExpired,
        listener:
            (context, _) => SnackbarService().show(
              message:
                  AppLocalizations.of(context)!.session_expired_sign_in_label,
            ),
        child: child,
      ),
      bottomNavigationBar: showBottomBar ? PxBottomNavigationBar() : null,
    );
  }
}
