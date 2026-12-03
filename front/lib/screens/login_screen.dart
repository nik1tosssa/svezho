import 'package:flutter/material.dart';
import '../controllers/auth_controller.dart';
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../controllers/registration_controller.dart';
import 'registration_screen.dart';

class LoginScreen extends StatefulWidget {
  final AuthController? controller;
  const LoginScreen({super.key, this.controller});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _registered = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState!.validate()) {
      await widget.controller?.signIn(_email.text, _password.text);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Brand(),
                const SizedBox(height: 48),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: Palette.primary,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: const Icon(
                    Icons.eco_outlined,
                    color: Colors.white,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 26),
                Text(
                  T.loginTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(fontSize: 34),
                ),
                const SizedBox(height: 14),
                const Text(
                  T.loginSubtitle,
                  style: TextStyle(
                    color: Palette.muted,
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 30),
                WhiteCard(
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.controller == null)
                          const ErrorNotice(T.configError),
                        if (_registered)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 16),
                            child: Text(
                              T.accountCreated,
                              style: TextStyle(color: Palette.primary),
                            ),
                          ),
                        if (widget.controller?.error != null)
                          ErrorNotice(widget.controller!.error!),
                        TextFormField(
                          controller: _email,
                          decoration: const InputDecoration(
                            labelText: T.loginOrEmail,
                            prefixIcon: Icon(Icons.alternate_email),
                          ),
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          validator: (v) =>
                              v != null &&
                                  (v.contains('@')
                                      ? RegExp(
                                          r'^\S+@\S+\.\S+$',
                                        ).hasMatch(v.trim())
                                      : RegistrationController.validateLogin(
                                              v,
                                            ) ==
                                            null)
                              ? null
                              : T.requiredError,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _password,
                          obscureText: _obscure,
                          autofillHints: const [AutofillHints.password],
                          decoration: InputDecoration(
                            labelText: T.password,
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: T.password,
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? T.requiredError : null,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed:
                              widget.controller == null ||
                                  widget.controller!.busy
                              ? null
                              : _submit,
                          child: widget.controller?.busy == true
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(T.signIn),
                        ),
                        TextButton(
                          onPressed:
                              widget.controller == null ||
                                  widget.controller!.busy
                              ? null
                              : () async {
                                  final login = await Navigator.push<String>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const RegistrationScreen(),
                                    ),
                                  );
                                  if (login != null && mounted) {
                                    setState(() {
                                      _email.text = login;
                                      _registered = true;
                                    });
                                  }
                                },
                          child: const Text(T.register),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    T.tagline,
                    style: TextStyle(color: Palette.primary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
