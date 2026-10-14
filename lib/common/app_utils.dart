import 'package:book/features/onboard/widget/onboard_widget.dart';
import 'package:flutter/material.dart';

class AppUtils {
  static List<Map<String, dynamic>> onboardingPages = [
    {
      'widget': OnboardWidget() as Widget,
      'title': 'Find any book',
      'subtitle': 'Search millions of titles, then download from legal free sources straight to your cloud library.',
    },
    {
      'widget': OnboardWidget() as Widget,

      'title': 'Read with an AI that knows your book',
      'subtitle': 'Ask about a character, a word, or a chapter. Answers come from the book first, spoiler-safe, with the page cited.',
    },
    {
      'widget': OnboardWidget() as Widget,

      'title': 'Pick up anywhere',
      'subtitle': 'Your place, highlights, and notes follow you from phone to laptop, with a gentle daily reading habit.',
    },
  ];
  
}
