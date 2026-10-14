import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Reminder extends ConsumerStatefulWidget {
  const Reminder({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ReminderState();
}

class _ReminderState extends ConsumerState<Reminder> {

  @override
  Widget build(BuildContext context) {
    return Scaffold();
  }
}