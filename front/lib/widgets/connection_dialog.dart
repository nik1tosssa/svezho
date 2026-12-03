import 'package:flutter/material.dart';
import '../controllers/connection_controller.dart';
import '../l10n/app_text.dart';

Future<bool> showDirectConnection(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          ConnectionDialog(controller: ConnectionController.instance),
    ) ??
    false;

class ConnectionDialog extends StatefulWidget {
  final ConnectionController controller;
  const ConnectionDialog({super.key, required this.controller});
  @override
  State<ConnectionDialog> createState() => _ConnectionDialogState();
}

class _ConnectionDialogState extends State<ConnectionDialog> {
  final form = GlobalKey<FormState>();
  late final TextEditingController input;
  @override
  void initState() {
    super.initState();
    input = TextEditingController(text: widget.controller.address);
    widget.controller.error = null;
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> connect() async {
    if (!form.currentState!.validate()) return;
    if (await widget.controller.connect(input.text) && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) => PopScope(
      canPop: !widget.controller.busy,
      child: AlertDialog(
        title: const Text(T.directConnection),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(T.serverAddressHint),
              const SizedBox(height: 16),
              TextFormField(
                controller: input,
                enabled: !widget.controller.busy,
                autofocus: true,
                autocorrect: false,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: T.serverAddress,
                  hintText: T.serverAddressExample,
                ),
                validator: ConnectionController.validate,
                onFieldSubmitted: (_) => connect(),
              ),
              if (widget.controller.error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text(
                    widget.controller.error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: widget.controller.busy
                ? null
                : () => Navigator.pop(context, false),
            child: const Text(T.cancel),
          ),
          FilledButton(
            onPressed: widget.controller.busy ? null : connect,
            child: widget.controller.busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text(T.connect),
          ),
        ],
      ),
    ),
  );
}
