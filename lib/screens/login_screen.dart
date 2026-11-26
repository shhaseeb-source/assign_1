import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../validators.dart';
import '../widgets.dart';
import 'product_list_screen.dart';
import 'sign_up_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.signIn(_email.text.trim(), _password.text);
      if (!mounted) {
        return;
      }
      // Clear the back stack: Back will not return to login.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ProductListScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _loading = false);
      showMessage(context, AuthService.message(e));
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim();
    if (Validators.email(email) != null) {
      showMessage(context, 'Enter your email above, then tap Forgot password');
      return;
    }
    try {
      await AuthService.instance.sendPasswordReset(email);
      if (!mounted) {
        return;
      }
      showMessage(context, 'Reset link sent to $email');
    } catch (e) {
      if (!mounted) {
        return;
      }
      showMessage(context, AuthService.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Welcome back',
      subtitle: 'Log in to keep shopping',
      child: Form(
        key: _form,
        child: Column(
          children: [
            AppTextField(
              controller: _email,
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              action: TextInputAction.next,
              validator: Validators.email,
              autofillHints: const [AutofillHints.email],
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _password,
              label: 'Password',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              action: TextInputAction.done,
              validator: Validators.password,
              onSubmitted: (_) => _login(),
              autofillHints: const [AutofillHints.password],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _resetPassword,
                child: const Text('Forgot password?'),
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton(
              label: 'Log in',
              loading: _loading,
              onPressed: _login,
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('New here?'),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SignUpScreen()),
                  ),
                  child: const Text('Sign up'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
