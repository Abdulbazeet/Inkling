import 'package:book/config/widget/snack_bar.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            if (showSnackBar)
              SnackBarWidget(
                text: text,
                backgroundColor: color,
                onDismissed: () {
                  setState(() {
                    showSnackBar = false;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}
