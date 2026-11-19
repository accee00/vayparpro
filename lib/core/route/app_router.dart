import 'package:go_router/go_router.dart';

import '../../main.dart';
import 'app_routes.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.home,
  routes: [
    GoRoute(
      path: AppRoutes.home,
      name: AppRoutes.homeName,
      builder: (context, state) => const MyHomePage(title: 'VayparPro Home Page'),
    ),
  ],
);
