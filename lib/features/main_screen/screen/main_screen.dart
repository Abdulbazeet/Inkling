import 'package:inkling/features/ask/screen/ask_screen.dart';
import 'package:inkling/features/home/screen/home_screen.dart';
import 'package:inkling/features/libarary/screen/library_screen.dart';
import 'package:inkling/features/main_screen/widget/bottom_bar.dart';
import 'package:inkling/features/profile/screen/profile_screen.dart';
import 'package:inkling/features/search/screen/search_screen.dart';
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

  int currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,

      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: screens[currentIndex]),
            Align(
              alignment: .bottomCenter,
              child: Container(
                color: Colors.transparent,
                child: BottomBar(
                  currentIndex: currentIndex,
                  onTap: (p0) {
                    setState(() {
                      currentIndex = p0;
                    });
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
