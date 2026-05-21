import 'package:flutter/material.dart';
import 'package:nes_ui/nes_ui.dart';

class AuthFormWidget extends StatefulWidget {
  const AuthFormWidget({
    super.key,
    required this.buttonLabel,
    required this.onSubmit,
    required this.showNameField,
    this.isLoading = false,
  });

  final String buttonLabel;
  final bool showNameField;
  final Future<void> Function(String? name, String email, String password)
  onSubmit;
  final bool isLoading;

  @override
  State<AuthFormWidget> createState() => _AuthFormWidgetState();
}

class _AuthFormWidgetState extends State<AuthFormWidget> {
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

  InputDecoration _fieldDecoration(String label, BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final focusColor = colorScheme.primary;
    final errorColor = colorScheme.error;

    return InputDecoration(
      labelText: label,
      labelStyle: theme.textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurface.withValues(alpha: 0.75),
      ),
      filled: true,
      fillColor: colorScheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: NesInputBorder(
        borderSide: BorderSide(
          color: colorScheme.onSurface.withValues(alpha: 0.45),
          width: 4,
        ),
      ),
      focusedBorder: NesInputBorder(
        borderSide: BorderSide(color: focusColor, width: 4),
      ),
      errorBorder: NesInputBorder(
        borderSide: BorderSide(color: errorColor, width: 4),
      ),
      focusedErrorBorder: NesInputBorder(
        borderSide: BorderSide(color: errorColor, width: 4),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await widget.onSubmit(
      widget.showNameField ? _nameController.text.trim() : null,
      _emailController.text.trim(),
      _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showNameField) ...[
            TextFormField(
              controller: _nameController,
              decoration: _fieldDecoration('Name', context),
              style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
              validator: (value) => value?.trim().isEmpty == true
                  ? 'Enter your display name'
                  : null,
            ),
            const SizedBox(height: 18),
          ],
          TextFormField(
            controller: _emailController,
            decoration: _fieldDecoration('Email', context),
            keyboardType: TextInputType.emailAddress,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            validator: (value) =>
                value?.contains('@') == true ? null : 'Enter a valid email',
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _passwordController,
            decoration: _fieldDecoration('Password', context),
            obscureText: true,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
            validator: (value) => value != null && value.length >= 6
                ? null
                : 'Password must be 6+ chars',
          ),
          const SizedBox(height: 26),
          if (widget.isLoading)
            const Center(child: NesHourglassLoadingIndicator())
          else
            NesButton.text(
              type: NesButtonType.primary,
              text: widget.buttonLabel,
              buttonWidth: double.infinity,
              onPressed: _submit,
            ),
        ],
      ),
    );
  }
}
