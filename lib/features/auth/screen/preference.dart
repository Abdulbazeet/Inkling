import 'package:book/common/app_theme.dart';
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
                    // SizedBox(height: 20),
                    // SizedBox(
                    //   width: double.infinity,
                    //   child: Text(
                    //     'Favourite authors',
                    //     textAlign: .start,
                    //     style: TextStyle(fontWeight: .bold),
                    //   ),
                    // ),
                    // if (favAuthors.isNotEmpty || favAuthors != [])
                    //   Wrap(
                    //     spacing: 5,
                    //     runSpacing: 5,
                    //     children: List.generate(
                    //       favAuthors.length,
                    //       (index) => Chip(
                    //         label: Text(favAuthors[index]),
                    //         onDeleted: () {
                    //           setState(() {
                    //             favAuthors.removeAt(index);
                    //           });
                    //         },
                    //       ),
                    //     ),
                    //   ),

                    SizedBox(height: 40),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          context.go('/screen-time');
                          // Handle the selected genres and favorite authors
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
