import 'package:book/common/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ScreenTime extends ConsumerStatefulWidget {
  const ScreenTime({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ScreenTimeState();
}

class _ScreenTimeState extends ConsumerState<ScreenTime> {
  int selectedIndex = 2;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SizedBox.expand(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: .center,
                  children: [
                    Text(
                      'How much time can you give each day?',
                      textAlign: .center,
                      style: AppType.wordmark(context.colors.textPrimary),
                    ),
                    SizedBox(height: 20),
                    Text('Small is good. Consistency beats volume.'),
                    SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedIndex = 0;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: selectedIndex == 0
                                    ? context.colors.accent
                                    : context.colors.accent.withValues(
                                        alpha: .2,
                                      ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                '5 min',
                                textAlign: .center,
                                style: AppType.subhead(
                                  selectedIndex == 0
                                      ? context.colors.textPrimary
                                      : context.colors.accent,
                                ).copyWith(fontWeight: .bold),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedIndex = 1;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: selectedIndex == 1
                                    ? context.colors.accent
                                    : context.colors.accent.withValues(
                                        alpha: .2,
                                      ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                '10 min',
                                textAlign: .center,

                                style: AppType.subhead(
                                  selectedIndex == 1
                                      ? context.colors.textPrimary
                                      : context.colors.accent,
                                ).copyWith(fontWeight: .bold),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedIndex = 2;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: selectedIndex == 2
                                    ? context.colors.accent
                                    : context.colors.accent.withValues(
                                        alpha: .2,
                                      ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                '20 min',
                                textAlign: .center,

                                style: AppType.subhead(
                                  selectedIndex == 2
                                      ? context.colors.textPrimary
                                      : context.colors.accent,
                                ).copyWith(fontWeight: .bold),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),

                    ///
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Text(
                              '5 min',
                              textAlign: .center,
                              style: AppType.subhead(Colors.transparent)
                                  .copyWith(fontWeight: .bold),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedIndex = 3;
                              });
                            },
                            child: Container(
                              padding: EdgeInsets.all(15),
                              decoration: BoxDecoration(
                                color: selectedIndex == 3
                                    ? context.colors.accent
                                    : context.colors.accent.withValues(
                                        alpha: .2,
                                      ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Text(
                                '30 min',
                                textAlign: .center,

                                style: AppType.subhead(
                                  selectedIndex == 3
                                      ? context.colors.textPrimary
                                      : context.colors.accent,
                                ).copyWith(fontWeight: .bold),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Text(
                              '20 min',
                              textAlign: .center,

                              style: AppType.subhead(Colors.transparent)
                                  .copyWith(fontWeight: .bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          context.go('/main-screen', extra: false);
                        },
                        child: Text('Continue'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
