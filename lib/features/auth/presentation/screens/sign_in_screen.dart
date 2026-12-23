import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/extension/context_extension.dart';
import 'package:vayparpro/core/route/app_routes.dart';
import 'package:vayparpro/core/theme/app_radius.dart';
import 'package:vayparpro/core/utils/app_snackbar.dart';
import 'package:vayparpro/core/utils/validators.dart';

import '../bloc/auth_bloc.dart';
import '../widgets/auth_divider.dart';
import '../widgets/auth_header.dart';
import '../widgets/auth_layout.dart';
import '../widgets/auth_primary_button.dart';
import '../widgets/auth_switch_prompt.dart';

import 'package:vayparpro/core/widgets/app_text_field.dart';

import '../widgets/google_auth_button.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _signIn() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthSignInRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  void _forgotPassword() {
    FocusScope.of(context).unfocus();
    // TODO(auth): send FirebaseAuth password reset email.
  }

  void _continueWithGoogle() {
    // TODO(auth): Google sign-in through FirebaseAuth.
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      buildWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          final hasStore = state.user?.hasStore ?? false;
          context.go(hasStore ? AppRoutes.home : AppRoutes.storeSetup);
        } else if (state.status == AuthStatus.failure &&
            state.errorMessage != null) {
          showAppSnackBar(
            context,
            state.errorMessage!,
            type: SnackBarType.failure,
          );
        }
      },
      builder: (context, state) {
        final isLoading = state.isLoading;

        return AuthLayout(
          content: [
            const AuthHeader(
              title: 'Welcome back',
              description: 'Sign in to continue to your shop.',
            ),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Email',
                      hint: 'you@yourstore.com',
                      controller: _emailController,
                      validator: Validators.email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Password',
                      hint: 'Your password',
                      controller: _passwordController,
                      validator: Validators.requiredPassword,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) {
                        if (!isLoading) _signIn();
                      },
                      labelTrailing: TextButton(
                        onPressed: _forgotPassword,
                        style: TextButton.styleFrom(
                          foregroundColor: context.colors.textSecondary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                        ),
                        child: Text(
                          'Forgot password?',
                          style: context.textTheme.labelSmall?.copyWith(
                            color: context.colors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          actions: [
            AuthPrimaryButton(
              label: 'Sign in',
              onPressed: _signIn,
              isLoading: isLoading,
            ),
            const SizedBox(height: 14),
            const AuthDivider(),
            const SizedBox(height: 14),
            GoogleAuthButton(
              label: 'Continue with Google',
              onPressed: isLoading ? null : _continueWithGoogle,
            ),
          ],
          footer: AuthSwitchPrompt(
            prompt: 'New to VayparPro?',
            action: 'Create account',
            onTap: () => context.go(AppRoutes.signUp),
          ),
        );
      },
    );
  }
}
