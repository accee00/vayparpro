import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vayparpro/core/route/app_routes.dart';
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

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _signUp() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(
      AuthSignUpRequested(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  void _signUpWithGoogle() {
    // TODO(auth): Google sign-in through FirebaseAuth.
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      buildWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          context.go(AppRoutes.storeSetup);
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
              title: 'Create your account',
              description: 'Set up your shop in under a minute.',
            ),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: AutofillGroup(
                child: Column(
                  children: [
                    AppTextField(
                      label: 'Full name',
                      hint: 'Your full name',
                      controller: _nameController,
                      validator: (v) =>
                          Validators.requiredField(v, 'Enter your name'),
                      keyboardType: TextInputType.name,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                    ),
                    const SizedBox(height: 14),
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
                      hint:
                          'At least ${Validators.minPasswordLength} characters',
                      controller: _passwordController,
                      validator: Validators.newPassword,
                      isPassword: true,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) {
                        if (!isLoading) _signUp();
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
          actions: [
            AuthPrimaryButton(
              label: 'Create account',
              onPressed: _signUp,
              isLoading: isLoading,
            ),
            const SizedBox(height: 14),
            const AuthDivider(),
            const SizedBox(height: 14),
            GoogleAuthButton(
              label: 'Sign up with Google',
              onPressed: isLoading ? null : _signUpWithGoogle,
            ),
          ],
          footer: AuthSwitchPrompt(
            prompt: 'Already have an account?',
            action: 'Sign in',
            onTap: () => context.go(AppRoutes.signIn),
          ),
        );
      },
    );
  }
}
