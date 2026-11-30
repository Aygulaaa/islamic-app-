import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:islamic_app/core/theme/app_styles.dart';
import 'package:islamic_app/core/widgets/app_background.dart';
import 'package:islamic_app/core/widgets/app_button.dart';
import 'package:islamic_app/core/widgets/app_text_field.dart';
import 'package:islamic_app/core/widgets/eight_point_star.dart';
import 'package:islamic_app/core/widgets/fade_in.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_cubit.dart';
import 'package:islamic_app/features/auth/presentation/providers/auth_state.dart';

class CupertinoLoginScreen extends StatefulWidget {
  const CupertinoLoginScreen({super.key});

  @override
  State<CupertinoLoginScreen> createState() => _CupertinoLoginScreenState();
}

class _CupertinoLoginScreenState extends State<CupertinoLoginScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    final cubit = context.read<AuthCubit>();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_isSignUp) {
      cubit.signUpWithEmail(
        email: email,
        password: password,
        name: _nameController.text.trim(),
      );
    } else {
      cubit.signInWithEmail(email: email, password: password);
    }
  }

  /// Turns raw Supabase/network errors into something a person can act on.
  String _friendlyError(String raw) {
    final message = raw.toLowerCase();
    if (message.contains('socketexception') ||
        message.contains('failed host lookup') ||
        message.contains('retryablefetch')) {
      return "We couldn't reach the server. Check your connection and try again.";
    }
    if (message.contains('invalid login credentials')) {
      return 'That email and password don\'t match. Please try again.';
    }
    if (message.contains('email not confirmed')) {
      return 'Please confirm your email first. Check your inbox for the link.';
    }
    if (message.contains('already registered')) {
      return 'An account with this email already exists. Try signing in.';
    }
    return 'Something went wrong. Please try again.';
  }

  void _showError(String message) {
    showCupertinoDialog(
      context: context,
      builder: (dialogContext) => CupertinoAlertDialog(
        title: Text(_isSignUp ? "Couldn't create account" : "Couldn't sign in"),
        content: Text(_friendlyError(message)),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return CupertinoPageScaffold(
      child: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            context.go('/home');
          } else if (state is AuthError) {
            _showError(state.message);
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return AppBackground(
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 32.h,
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FadeIn(
                          child: Column(
                            children: [
                              EightPointStar(
                                size: 88.r,
                                strokeWidth: 1.5,
                                child: Icon(
                                  CupertinoIcons.moon_stars,
                                  size: 30.r,
                                  color: colors.accent,
                                ),
                              ),
                              SizedBox(height: 24.h),
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 250),
                                child: Text(
                                  _isSignUp
                                      ? 'Create your account'
                                      : 'Welcome back',
                                  key: ValueKey(_isSignUp),
                                  style: context.text.display,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              Text(
                                'A calm place for the Quran, dhikr\nand stories.',
                                textAlign: TextAlign.center,
                                style: context.text.caption.copyWith(
                                  fontSize: 15.sp,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 36.h),
                        FadeIn(
                          index: 1,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AnimatedSize(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeInOut,
                                child: _isSignUp
                                    ? Padding(
                                        padding: EdgeInsets.only(bottom: 12.h),
                                        child: AppTextField(
                                          controller: _nameController,
                                          placeholder: 'Your name',
                                          icon: CupertinoIcons.person,
                                          autofillHints: const [
                                            AutofillHints.name,
                                          ],
                                        ),
                                      )
                                    : SizedBox(width: double.infinity),
                              ),
                              AppTextField(
                                controller: _emailController,
                                placeholder: 'Email',
                                icon: CupertinoIcons.mail,
                                keyboardType: TextInputType.emailAddress,
                                autofillHints: const [AutofillHints.email],
                              ),
                              SizedBox(height: 12.h),
                              AppTextField(
                                controller: _passwordController,
                                placeholder: 'Password',
                                icon: CupertinoIcons.lock,
                                obscureText: true,
                                textInputAction: TextInputAction.done,
                                autofillHints: [
                                  _isSignUp
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                onSubmitted: (_) {
                                  if (!isLoading) _submit();
                                },
                              ),
                              SizedBox(height: 24.h),
                              AppButton(
                                label: _isSignUp ? 'Create account' : 'Sign in',
                                loading: isLoading,
                                onPressed: _submit,
                              ),
                              SizedBox(height: 12.h),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _isSignUp
                                        ? 'Already have an account?'
                                        : 'New here?',
                                    style: context.text.caption.copyWith(
                                      fontSize: 14.sp,
                                    ),
                                  ),
                                  CupertinoButton(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 6.w,
                                    ),
                                    onPressed: isLoading
                                        ? null
                                        : () => setState(
                                            () => _isSignUp = !_isSignUp,
                                          ),
                                    child: Text(
                                      _isSignUp ? 'Sign in' : 'Create account',
                                      style: context.text.caption.copyWith(
                                        fontSize: 14.sp,
                                        color: colors.accent,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
