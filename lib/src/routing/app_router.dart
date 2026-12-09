import 'package:flutter/widgets.dart';
import 'package:flutter_codebase/src/features/notices/presentation/screens/notice_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_codebase/src/middleware/app_route_observer.dart';
import 'package:flutter_codebase/src/routing/global_navigator.dart';
import 'package:flutter_codebase/src/routing/app_routes.dart';
import 'package:flutter_codebase/src/shared/widgets/ui/ui_showcase_screen.dart';
import 'package:flutter/foundation.dart';

final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: AppRoutes.home,
  observers: <NavigatorObserver>[AppRouteObserver()],
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const NoticesScreen(),
    ),
    if (kDebugMode)
      GoRoute(
        path: AppRoutes.uiShowcase,
        name: 'uiShowcase',
        builder: (context, state) => const UiShowcaseScreen(),
      ),
  ],
);
