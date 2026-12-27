import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/sign_in_screen.dart';
import '../../features/auth/presentation/screens/sign_up_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/billing/domain/entities/bill.dart';
import '../../features/billing/presentation/screens/billing_screen.dart';
import '../../features/billing/presentation/screens/bills_screen.dart';
import '../../features/billing/presentation/screens/checkout_screen.dart';
import '../../features/billing/presentation/screens/monthly_report_screen.dart';
import '../../features/billing/presentation/screens/receipt_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/main_shell_screen.dart';
import '../../features/inventory/presentation/screens/stock_history_screen.dart';
import '../../features/products/domain/entities/product.dart';
import '../../features/products/presentation/screens/product_form_screen.dart';
import '../../features/products/presentation/screens/stock_screen.dart';
import '../../features/scanner/domain/entities/scan_result.dart';
import '../../features/scanner/presentation/screens/barcode_scanner_screen.dart';
import '../../features/store_setup/presentation/screens/store_settings_screen.dart';
import '../../features/store_setup/presentation/screens/store_setup_screen.dart';
import '../../features/udhaar/domain/entities/customer.dart';
import '../../features/udhaar/presentation/screens/customer_ledger_screen.dart';
import '../../features/udhaar/presentation/screens/udhaar_screen.dart';
import 'app_routes.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      name: AppRoutes.splashName,
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      name: AppRoutes.onboardingName,
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: AppRoutes.signIn,
      name: AppRoutes.signInName,
      builder: (context, state) => const SignInScreen(),
    ),
    GoRoute(
      path: AppRoutes.signUp,
      name: AppRoutes.signUpName,
      builder: (context, state) => const SignUpScreen(),
    ),
    GoRoute(
      path: AppRoutes.storeSetup,
      name: AppRoutes.storeSetupName,
      builder: (context, state) => const StoreSetupScreen(),
    ),
    GoRoute(
      path: AppRoutes.storeSettings,
      name: AppRoutes.storeSettingsName,
      builder: (context, state) => const StoreSettingsScreen(),
    ),
    GoRoute(
      path: AppRoutes.scan,
      name: AppRoutes.scanName,
      builder: (context, state) => BarcodeScannerScreen(
        mode: state.extra as ScanMode? ?? ScanMode.lookup,
      ),
    ),
    GoRoute(
      path: AppRoutes.productForm,
      name: AppRoutes.productFormName,
      builder: (context, state) =>
          ProductFormScreen(initialProduct: state.extra as Product?),
    ),
    GoRoute(
      path: AppRoutes.stockHistory,
      name: AppRoutes.stockHistoryName,
      builder: (context, state) =>
          StockHistoryScreen(product: state.extra as Product?),
    ),
    GoRoute(
      path: AppRoutes.billing,
      name: AppRoutes.billingName,
      builder: (context, state) => const BillingScreen(),
    ),
    GoRoute(
      path: AppRoutes.checkout,
      name: AppRoutes.checkoutName,
      builder: (context, state) => const CheckoutScreen(),
    ),
    GoRoute(
      path: AppRoutes.receipt,
      name: AppRoutes.receiptName,
      builder: (context, state) => ReceiptScreen(bill: state.extra as Bill),
    ),
    GoRoute(
      path: AppRoutes.monthlyReport,
      name: AppRoutes.monthlyReportName,
      builder: (context, state) => const MonthlyReportScreen(),
    ),
    GoRoute(
      path: AppRoutes.customerLedger,
      name: AppRoutes.customerLedgerName,
      builder: (context, state) =>
          CustomerLedgerScreen(customer: state.extra as Customer),
    ),
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainShellScreen(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              name: AppRoutes.homeName,
              builder: (context, state) => const HomeScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.stock,
              name: AppRoutes.stockName,
              builder: (context, state) => const StockScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.udhaar,
              name: AppRoutes.udhaarName,
              builder: (context, state) => const UdhaarScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.bills,
              name: AppRoutes.billsName,
              builder: (context, state) => const BillsScreen(),
            ),
          ],
        ),
      ],
    ),
  ],
);
