import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';

/// Placeholder home screen reached once the signed-in user has a store.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AuthStatus.unauthenticated) {
          context.go(AppRoutes.onboarding);
        } else if (state.status == AuthStatus.failure &&
            state.errorMessage != null) {
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      child: Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(
          title: const Text('VayparPro'),
          actions: [
            IconButton(
              onPressed: () =>
                  context.read<AuthBloc>().add(const AuthLogOutRequested()),
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout_rounded),
            ),
          ],
        ),
        body: Center(
          child: Text(
            'Home',
            style: context.textTheme.headlineSmall?.copyWith(
              color: c.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
