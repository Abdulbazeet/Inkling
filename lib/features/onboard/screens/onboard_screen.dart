import 'package:inkling/common/app_theme.dart';
import 'package:inkling/common/app_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class OnboardScreen extends ConsumerStatefulWidget {
  const OnboardScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _OnboardScreenState();
}

class _OnboardScreenState extends ConsumerState<OnboardScreen> {
  int currentIndex = 0;
  PageController pageController = PageController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: .center,
            children: [
              SizedBox(
                height: 420,
                child: PageView(
                  onPageChanged: (int index) {
                    setState(() {
                      currentIndex = index;
                    });
                  },
                  controller: pageController,

                  children: List.generate(3, (index) {
                    return Column(
                      mainAxisSize: .max,
                      mainAxisAlignment: .center,
                      children: [
                        AppUtils.onboardingPages[index]['widget']!,
                        SizedBox(height: 20),
                        Text(
                          AppUtils.onboardingPages[index]['title']!,
                          style: AppType.wordmark(context.colors.textPrimary),
                          textAlign: .center,
                        ),
                        SizedBox(height: 30),
                        Text(
                          AppUtils.onboardingPages[index]['subtitle']!,
                          textAlign: .center,
                        ),
                        SizedBox(height: 20),
                      ],
                    );
                  }),
                ),
              ),
              SmoothPageIndicator(
                controller: pageController,
                count: 3,

                effect: ExpandingDotsEffect(
                  dotColor: context.colors.textPrimary.withValues(alpha: .5),
                  activeDotColor: context.colors.accent,
                  expansionFactor: 2.0,
                  //  dotWidth: 10,//
                ),
                onDotClicked: (index) {
                  setState(() {
                    currentIndex = index;
                  });
                  pageController.animateToPage(
                    index,
                    duration: Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                  );
                },
              ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (currentIndex < 2) {
                      setState(() {
                        currentIndex++;
                      });
                      pageController.animateToPage(
                        currentIndex,
                        duration: Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    } else {
                      // Navigate to the next screen
                      context.go('/sign-in');
                    }
                  },

                  child: Text(
                    currentIndex == 2 ? 'Get Started' : 'Next',
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.textPrimary,
                      fontWeight: .bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
