import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'core/di/init_di.dart';
import 'core/route/app_router.dart';
import 'core/services/printer/thermal_printer_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/billing/presentation/bloc/billing_bloc.dart';
import 'features/inventory/presentation/bloc/inventory_bloc.dart';
import 'features/products/presentation/bloc/product_bloc.dart';
import 'features/store_setup/presentation/bloc/store_setup_bloc.dart';
import 'features/udhaar/presentation/bloc/udhaar_bloc.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  initDi();
  await sl<ThermalPrinterService>().init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthCheckRequested()),
        ),
        BlocProvider<StoreBloc>(create: (_) => sl<StoreBloc>()),
        BlocProvider<ProductBloc>(create: (_) => sl<ProductBloc>()),
        BlocProvider<InventoryBloc>(create: (_) => sl<InventoryBloc>()),
        BlocProvider<BillingBloc>(create: (_) => sl<BillingBloc>()),
        BlocProvider<UdhaarBloc>(create: (_) => sl<UdhaarBloc>()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (prev, curr) =>
            prev.status == AuthStatus.authenticated &&
            curr.status == AuthStatus.unauthenticated,
        listener: (context, _) {
          context.read<StoreBloc>().add(const ResetStore());
          context.read<ProductBloc>().add(const ResetProducts());
          context.read<InventoryBloc>().add(const ResetInventory());
          context.read<BillingBloc>().add(const ResetBilling());
          context.read<UdhaarBloc>().add(const ResetUdhaar());
        },
        child: MaterialApp.router(
          title: 'VayparPro',
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          routerConfig: appRouter,
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            minScaleFactor: 0.85,
            maxScaleFactor: 1.25,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
