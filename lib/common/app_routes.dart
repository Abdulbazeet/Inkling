import 'package:book/features/auth/screen/sig_in.dart';
import 'package:book/features/auth/screen/sign_up.dart';
import 'package:book/features/onboard/screens/onboard_screen.dart';
import 'package:book/features/splash_screen.dart';
import 'package:go_router/go_router.dart';

class AppRoutes {
  static GoRouter router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/onboard',
        builder: (context, state) => const OnboardScreen(),
      ),
      GoRoute(path: '/sign-up', builder: (context, state) => const SignUpScreen()),
      GoRoute(path: '/sign-in', builder: (context, state) => const SignIn()),
    ],
  );
}
