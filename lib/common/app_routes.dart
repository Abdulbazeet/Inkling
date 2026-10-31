
import 'package:go_router/go_router.dart';
import 'package:inkling/features/ask/screen/ask_screen.dart';
import 'package:inkling/features/auth/screen/preference.dart';
import 'package:inkling/features/auth/screen/reminder.dart';
import 'package:inkling/features/auth/screen/screen_time.dart';
import 'package:inkling/features/auth/screen/sign_in.dart';
import 'package:inkling/features/auth/screen/sign_up.dart';
import 'package:inkling/features/book-details/screen/book_details.dart';
import 'package:inkling/features/home/screen/home_screen.dart';
import 'package:inkling/features/libarary/screen/library_screen.dart';
import 'package:inkling/features/main_screen/screen/main_screen.dart';
import 'package:inkling/features/onboard/screens/onboard_screen.dart';
import 'package:inkling/features/profile/screen/profile_screen.dart';
import 'package:inkling/features/reader/screen/reader_screen.dart';
import 'package:inkling/features/search/screen/search_screen.dart';
import 'package:inkling/features/splash_screen.dart';
import 'package:inkling/models/books.dart';
import 'package:inkling/models/user_library.dart';

class AppRoutes {
  static GoRouter router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: '/onboard',
        builder: (context, state) => const OnboardScreen(),
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/sign-in',
        builder: (context, state) {
          return SignIn(showSnackBar: state.extra as bool? ?? false);
        },
      ),
      GoRoute(
        path: '/main-screen',
        builder: (context, state) {
          return MainScreen(showSnackBar: state.extra as bool? ?? false);
        },
      ),
      GoRoute(
        path: '/preference',
        builder: (context, state) => const Preference(),
      ),
      GoRoute(
        path: '/screen-time',
        builder: (context, state) {
          return ScreenTime();
        },
      ),
      GoRoute(
        path: '/reminder',
        builder: (context, state) {
          return Reminder();
        },
      ),
      GoRoute(
        path: '/home',
        builder: (context, state) {
          return HomeScreen();
        },
      ),
      GoRoute(
        path: '/library',
        builder: (context, state) {
          return LibraryScreen();
        },
      ),
      GoRoute(
        path: '/ask',
        builder: (context, state) {
          return AskScreen();
        },
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) {
          return SearchScreen();
        },
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) {
          return ProfileScreen();
        },
      ),
      GoRoute(
        path: '/book-details',
        builder: (context, state) {
          final book = state.extra as Book;
          return BookDetails(book: book);
        },
      ),
      GoRoute(
        path: '/reader',
        builder: (context, state) {
         final book = state.extra as UserLibrary;
          return ReaderScreen(entry: book);
        },
      ),
    ],
  );
}
