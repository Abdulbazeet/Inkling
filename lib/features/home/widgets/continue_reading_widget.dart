import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ContinueReadingWidget extends ConsumerStatefulWidget {
  const ContinueReadingWidget({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _ContinueReadingWidgetState();
}

class _ContinueReadingWidgetState extends ConsumerState<ContinueReadingWidget> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [SizedBox(height: 30), Text("No reading history yet")],
    );
  }
}
