import 'package:book/config/widget/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Reminder extends ConsumerStatefulWidget {
  const Reminder({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ReminderState();
}

class _ReminderState extends ConsumerState<Reminder> {
  bool isLoading = false;
  bool showSnackBar = false;
  String text = '';
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SizedBox.expand(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(crossAxisAlignment: .center, children: []),
                  ),
                ),
              ),
            ),
            if (showSnackBar)
              SnackBarWidget(
                text: text,
                backgroundColor: Colors.red,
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
