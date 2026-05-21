import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../providers/auth_provider.dart';
import '../widgets/auth_form_widget.dart';

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final authNotifier = ref.read(authNotifierProvider.notifier);

    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      body: SafeArea(
        child: NesScaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: NesWindow(
                  width: 540,
                  title: 'Signup',
                  icon: NesIcons.keyHole,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Create your account',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: const Color(0xFFE6EAF2),
                                fontWeight: FontWeight.w700,
                              ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 24),
                        AuthFormWidget(
                          buttonLabel: 'Sign up',
                          showNameField: true,
                          onSubmit: (name, email, password) async {
                            try {
                              await authNotifier.signup(
                                name: name!,
                                email: email,
                                password: password,
                              );
                            } catch (error) {
                              if (!mounted) return;
                              final localContext = context;
                              final message = error.toString().replaceFirst(
                                'Exception: ',
                                '',
                              );
                              NesSnackbar.show(
                                localContext,
                                text: 'Signup failed: $message',
                                type: NesSnackbarType.error,
                              );
                            }
                          },
                          isLoading: authState.isLoading,
                        ),
                        const SizedBox(height: 20),
                        NesButton.text(
                          type: NesButtonType.normal,
                          text: 'Back to login',
                          buttonWidth: double.infinity,
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
