import 'package:flutter/material.dart';
import '../api/registration_api.dart';
import '../controllers/registration_controller.dart';
import '../l10n/app_text.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class RegistrationScreen extends StatefulWidget {
  final RegistrationApi? api;
  const RegistrationScreen({super.key, this.api});
  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  late final RegistrationController controller;
  final form = GlobalKey<FormState>();
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool obscure = true;
  @override
  void initState() {
    super.initState();
    controller = RegistrationController(widget.api ?? RegistrationApi());
  }

  @override
  void dispose() {
    controller.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    final ok = await controller.submit(password.text, confirmation.text);
    if (ok && mounted) Navigator.pop(context, controller.login);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text(T.register)),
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
                  const SizedBox(height: 32),
                  Text(
                    T.createAccount,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    T.registerSubtitle,
                    style: TextStyle(color: Palette.muted),
                  ),
                  const SizedBox(height: 24),
                  WhiteCard(
                    child: Form(
                      key: form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (controller.error != null)
                            ErrorNotice(
                              controller.error!,
                              allowConnection: true,
                            ),
                          TextFormField(
                            enabled: !controller.busy,
                            autocorrect: false,
                            maxLength: 32,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.newUsername],
                            decoration: const InputDecoration(
                              labelText: T.login,
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            onChanged: controller.setLogin,
                            validator: RegistrationController.validateLogin,
                          ),
                          if (controller.checking)
                            const Text(
                              T.checkingLogin,
                              style: TextStyle(color: Palette.muted),
                            ),
                          if (controller.available != null)
                            Text(
                              controller.available!
                                  ? T.loginAvailable
                                  : T.loginTaken,
                              style: TextStyle(
                                color: controller.available!
                                    ? Palette.primary
                                    : Colors.red.shade700,
                              ),
                            ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: password,
                            enabled: !controller.busy,
                            obscureText: obscure,
                            autocorrect: false,
                            enableSuggestions: false,
                            autofillHints: const [AutofillHints.newPassword],
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: T.password,
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                tooltip: T.password,
                                onPressed: () =>
                                    setState(() => obscure = !obscure),
                                icon: Icon(
                                  obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            validator: (v) =>
                                v == null || v.isEmpty ? T.requiredError : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: confirmation,
                            enabled: !controller.busy,
                            obscureText: obscure,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: const InputDecoration(
                              labelText: T.repeatPassword,
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (v) =>
                                RegistrationController.confirmPassword(
                                  v,
                                  password.text,
                                ),
                            onFieldSubmitted: (_) => submit(),
                          ),
                          const SizedBox(height: 24),
                          FilledButton(
                            onPressed: controller.busy ? null : submit,
                            child: controller.busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(T.createAccount),
                          ),
                          TextButton(
                            onPressed: controller.busy
                                ? null
                                : () => Navigator.pop(context),
                            child: const Text(T.backToLogin),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
