import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/widget/snack_bar.dart';
import 'package:inkling/features/auth/service/auth_notifier.dart';
import 'package:inkling/models/user_prefrence.dart';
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
  bool obscurePassword = true;
  String text = '';
  Color color = Colors.red;

  Future<void> routeCheck() async {
    if (!mounted) return;

    var authNotifier = ref.watch(authNotifierProvider.notifier);
    UserPreference? pref = await authNotifier.getUserPreference();

    if (pref != null &&
        pref.daily_goal != null &&
        pref.daily_goal!.isNotEmpty) {
      context.go('/main-screen', extra: true);
      return;
    } else {
      context.go('/preference');
      return;
    }
  }

  @override
  void initState() {
    super.initState();

    if (widget.showSnackBar) {
      showSnackBar = true;
      text = 'Sign up successful!, Now, log in';
      color = Colors.green;
    }

    ref.listenManual(authNotifierProvider, (previous, next) {
      if (next is AsyncData<String?>) {
        final email = next.value;

        if (email == emailController.text) {
          routeCheck();
        }
      } else if (next is AsyncError) {
        setState(() {
          showSnackBar = true;
          text = next.error.toString();
          color = Colors.red;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final auth = ref.read(authNotifierProvider.notifier);
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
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
                          obscureText: obscurePassword,

                          decoration: InputDecoration(
                            suffixIcon: IconButton(
                              icon: Icon(
                                !obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  obscurePassword = !obscurePassword;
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
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: authState.isLoading
                                ? null
                                : () {
                                    if (emailController.text.isEmpty ||
                                        passwordController.text.isEmpty) {
                                      setState(() {
                                        showSnackBar = true;
                                        text = 'Please fill in all fields';
                                        color = Colors.red;
                                      });
                                      return;
                                    }
                                    auth.signIn(
                                      email: emailController.text,
                                      password: passwordController.text,
                                    );
                                  },
                            child: authState.isLoading
                                ? SizedBox(
                                    height: 24,
                                    width: 24,
                                    child: CircularProgressIndicator(),
                                  )
                                : Text(
                                    'Sign in',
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
            if (showSnackBar)
              SnackBarWidget(
                text: text,
                backgroundColor: color,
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
