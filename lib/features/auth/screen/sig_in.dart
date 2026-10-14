import 'package:book/common/app_theme.dart';
import 'package:book/config/common/widget/snack_bar.dart';
import 'package:book/features/auth/screen/service/auth_notifier.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SignIn extends ConsumerStatefulWidget {
  final bool showSnackBar;
  const SignIn({super.key, required this.showSnackBar});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SignInState();
}

class _SignInState extends ConsumerState<SignIn> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  bool showSnackBar = false;
  bool showPassword = false;
  bool showRepeatPassword = false;
  String text = '';
  @override
  void initState() {
    super.initState();
    if (widget.showSnackBar) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) {
          setState(() {
            showSnackBar = false;
          });
        }
      });
    }

    ref.listenManual(authNotifierProvider, (previous, next) {
      if (next is AsyncData<String?>) {
        final accessToken = next.value;
        if (accessToken != null) {
          context.go('/main-screen', extra: showSnackBar);
        }
      } else if (next is AsyncError) {
        final errorMessage = next.error.toString();
        setState(() {
          showSnackBar = true;
          text = errorMessage;
        });
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) {
            setState(() {
              showSnackBar = false;
            });
          }
        });

        // ScaffoldMessenger.of(context)
        //     .showSnackBar(SnackBar(content: Text(errorMessage)));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            if (showSnackBar)
              SnackBarWidget(text: text, backgroundColor: Colors.red),
            if (widget.showSnackBar)
              SnackBarWidget(
                text: 'Sign up successful!, Log in with your credentials',
                backgroundColor: Colors.green,
              ),
            SizedBox.expand(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: .center,
                      mainAxisAlignment: .center,
                      children: [
                        Text(
                          'Sign in to see synced books',
                          style: AppType.wordmark(context.colors.textPrimary),
                        ),
                        SizedBox(height: 20),
                        Text(
                          'Sign in to your account to see synced books and notes across devices. It is optional.',
                          textAlign: .center,
                          //  style: context.text.bodyLarge,
                        ),
                        SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {},
                            child: Text(
                              'Continue with Google',
                              style: AppType.subhead(context.colors.textPrimary)
                                  .copyWith(fontWeight: .bold),
                            ),
                          ),
                        ),
                        SizedBox(height: 20),
                        Divider(),
                        SizedBox(height: 20),
                        TextField(
                          controller: emailController,

                          decoration: InputDecoration(
                            labelStyle: context.text.bodyMedium?.copyWith(
                              color: context.colors.textTertiary,
                            ),
                            labelText: 'Email',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        SizedBox(height: 20),
                        TextField(
                          controller: passwordController,

                          decoration: InputDecoration(
                            labelText: 'Password',
                            labelStyle: context.text.bodyMedium?.copyWith(
                              color: context.colors.textTertiary,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),

                        SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () {},
                            child: Text(
                              'Sign in',
                              style: AppType.subhead(context.colors.textPrimary)
                                  .copyWith(fontWeight: .bold),
                            ),
                          ),
                        ),
                        SizedBox(height: 20),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(text: "Don't have an account? "),
                              TextSpan(
                                text: "Sign up",
                                style: TextStyle(
                                  color: context.colors.accent,
                                  fontWeight: FontWeight.bold,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    // Navigate to the sign-in screen
                                    context.go('/sign-up');
                                  },
                              ),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () {},
                            child: Text('Skip for now'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
