import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/widget/snack_bar.dart';
import 'package:inkling/features/auth/service/auth_notifier.dart';
import 'package:inkling/models/user_prefrence.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class Preference extends ConsumerStatefulWidget {
  const Preference({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _PreferenceState();
}

class _PreferenceState extends ConsumerState<Preference> {
  List<String> genre = [
    'Fantasy',
    'Horror',
    'Classics',
    'Sci-Fi',
    'History',
    'Self-growth',
    'Romance',
    'Mystery',
  ];
  List<String> selectedGenres = [];
  List<String> favAuthors = [];
  bool selected = false;
  bool isLoading = false;
  bool showSnackBar = false;
  String text = '';

  Future<void> navigateToScreenTime() async {
    setState(() {
      isLoading = true;
    });

    final prefs = ref.read(authNotifierProvider.notifier);

    try {
      await prefs.createUserPreference(
        changes: {
          'created_at': DateTime.now().millisecondsSinceEpoch,
          'updated_at': DateTime.now().millisecondsSinceEpoch,
          'genre': selectedGenres,
        },
      );
      if (!mounted) return;
      print('done');
      context.go('/screen-time');
    } catch (e, stackTrace) {
      if (!mounted) return;
      setState(() {
        text = "Error creating user preference: $e";
        showSnackBar = true;
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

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
                    child: Column(
                      crossAxisAlignment: .center,
                      children: [
                        Text(
                          'What do you love to read?',
                          style: AppType.wordmark(context.colors.textPrimary),
                        ),
                        SizedBox(height: 20),
                        Text('Pick a few. You can change this anytime.'),
                        SizedBox(height: 10),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: List.generate(
                            genre.length,
                            (index) => ChoiceChip(
                              showCheckmark: false,
                              label: Text(
                                genre[index],
                                style: TextStyle(fontSize: 13),
                              ),
                              selected: selectedGenres.contains(genre[index]),
                              onSelected: (selected) {
                                if (selected) {
                                  setState(() {
                                    selectedGenres.add(genre[index]);
                                  });
                                } else {
                                  setState(() {
                                    selectedGenres.remove(genre[index]);
                                  });
                                }
                              },
                              checkmarkColor: context.colors.textPrimary,
                            ),
                          ),
                        ),

                        SizedBox(height: 40),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: isLoading
                                ? null
                                : () async {
                                    await navigateToScreenTime();
                                    // Handle the selected genres and favorite authors
                                  },
                            child: isLoading
                                ? SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(),
                                  )
                                : Text('Continue'),
                          ),
                        ),
                      ],
                    ),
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
