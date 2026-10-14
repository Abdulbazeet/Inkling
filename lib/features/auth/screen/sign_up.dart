import 'package:book/common/app_theme.dart';
import 'package:book/config/common/widget/snack_bar.dart';
import 'package:book/features/auth/screen/service/auth_notifier.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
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
    ref.listenManual(authNotifierProvider, (previous, next) {
      if (next is AsyncData<String?>) {
        final email = next.value;
        if (email == emailController.text) {
          context.go('/sign-in', extra: showSnackBar);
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
    final authstate = ref.read(authNotifierProvider);
    final auth = ref.read(authNotifierProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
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
            SizedBox.expand(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: SingleChildScrollView(
                    child: Column(
                      // mainAxisSize: .max,
                      crossAxisAlignment: .center,
                      mainAxisAlignment: .center,
                      children: [
                        Text(
                          'Save your place everywhere',
                          style: AppType.wordmark(context.colors.textPrimary),
                          textAlign: .center,
                        ),
                        SizedBox(height: 20),
                        Text(
                          'A free account syncs your books and notes across devices. It is optional.',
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

                          obscureText: showPassword,
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              icon: Icon(
                                !showPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  showPassword = !showPassword;
                                });
                              },
                            ),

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
                        TextField(
                          controller: confirmPasswordController,
                          obscureText: showRepeatPassword,
                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              icon: Icon(
                                !showRepeatPassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  showRepeatPassword = !showRepeatPassword;
                                });
                              },
                            ),

                            labelText: 'Confirm password',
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
                            onPressed: authstate.isLoading
                                ? null
                                : () {
                                    if (emailController.text.isEmpty ||
                                        passwordController.text.isEmpty ||
                                        confirmPasswordController
                                            .text
                                            .isEmpty) {
                                      setState(() {
                                        text = 'Fill all fields';
                                        showSnackBar = true;
                                      });
                                      return;
                                    }

                                    if (passwordController.text !=
                                        confirmPasswordController.text) {
                                      setState(() {
                                        text = 'Passwords do not match';
                                        showSnackBar = true;
                                      });
                                      return;
                                    }

                                    auth.signUp(
                                      email: emailController.text,
                                      password: passwordController.text,
                                    );
                                  },
                            child: authstate.isLoading
                                ? SizedBox(
                                    height: 60,
                                    width: 60,
                                    child: CircularProgressIndicator(),
                                  )
                                : Text(
                                    'Sign up',
                                    style: AppType.subhead(
                                      context.colors.textPrimary,
                                    ).copyWith(fontWeight: .bold),
                                  ),
                          ),
                        ),
                        SizedBox(height: 20),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(text: "Already have an account? "),
                              TextSpan(
                                text: "Sign in",
                                style: TextStyle(
                                  color: context.colors.accent,
                                  fontWeight: FontWeight.bold,
                                ),
                                recognizer: TapGestureRecognizer()
                                  ..onTap = () {
                                    // Navigate to the sign-in screen
                                    context.go('/sign-in');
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
