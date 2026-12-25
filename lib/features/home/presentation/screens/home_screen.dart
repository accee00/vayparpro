import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:vayparpro/features/store_setup/presentation/bloc/store_setup_bloc.dart';

/// Placeholder home dashboard screen reached once the signed-in user has a store.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    context.read<StoreBloc>().add(const GetCurrentStoreProfile());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: const Text('VayparPro'),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.storeSettings),
            tooltip: 'Store settings',
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthLogOutRequested()),
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: Center(
        child: BlocBuilder<StoreBloc, StoreSetupState>(
          builder: (context, state) {
            if (state.isLoading) {
              return const CircularProgressIndicator();
            }
            final storeName = state.profile?.storeName.trim() ?? '';
            return Text(
              storeName.isEmpty ? 'Home' : storeName,
              style: context.textTheme.headlineSmall?.copyWith(
                color: c.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            );
          },
        ),
      ),
    );
  }
}
