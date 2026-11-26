import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../validators.dart';
import '../widgets.dart';
import 'product_list_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_loading) {
      return;
    }
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) {
      return;
    }
    setState(() => _loading = true);
    try {
      await AuthService.instance.signUp(
        name: _name.text.trim(),
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) {
        return;
      }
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

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Create account',
      subtitle: 'Join ShopEase in a minute',
      showBack: true,
      child: Form(
        key: _form,
        child: Column(
          children: [
            AppTextField(
              controller: _name,
              label: 'Full name',
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
              action: TextInputAction.next,
              validator: Validators.name,
              autofillHints: const [AutofillHints.name],
            ),
            const SizedBox(height: 16),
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
              action: TextInputAction.next,
              validator: Validators.password,
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _confirm,
              label: 'Confirm password',
              icon: Icons.lock_reset_rounded,
              isPassword: true,
              action: TextInputAction.done,
              validator: (v) =>
                  v == _password.text ? null : 'Passwords do not match',
              onSubmitted: (_) => _signUp(),
            ),
            const SizedBox(height: 24),
            PrimaryButton(
              label: 'Sign up',
              loading: _loading,
              onPressed: _signUp,
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Have an account?'),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Log in'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
