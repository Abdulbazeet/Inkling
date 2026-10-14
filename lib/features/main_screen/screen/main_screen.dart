import 'package:book/config/widget/snack_bar.dart';
import 'package:book/features/ask/screen/ask_screen.dart';
import 'package:book/features/home/screen/home_screen.dart';
import 'package:book/features/libarary/screen/library_screen.dart';
import 'package:book/features/profile/screen/profile_screen.dart';
import 'package:book/features/search/screen/search_screen.dart';
import 'package:bottom_navigator/bottom_navigator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MainScreen extends ConsumerStatefulWidget {
  final bool showSnackBar;
  const MainScreen({super.key, required this.showSnackBar});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  bool showSnackBar = false;
  String text = '';
  Color color = Colors.red;
  @override
  void initState() {
    super.initState();
    if (widget.showSnackBar) {
      showSnackBar = true;
      text = 'You are now logged in successfully!';
      color = Colors.green;
    }
  }

  List<Widget> screens = [
    const HomeScreen(),
    const LibraryScreen(),

    const AskScreen(),
    const SearchScreen(),
    const ProfileScreen(),
  ];

  int index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: screens[index]),
            Align(
              alignment: .bottomCenter,
              child: FloatingNavBottomBar(items: [], currentIndex: index),
            ),
          ],
        ),
      ),
    );
  }
}
