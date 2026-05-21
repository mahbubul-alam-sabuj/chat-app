import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nes_ui/nes_ui.dart';

import '../providers/auth_provider.dart';
import '../widgets/auth_form_widget.dart';
import 'signup_page.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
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
                  title: 'Login',
                  icon: NesIcons.gamepad,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Welcome back',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                color: const Color(0xFFE6EAF2),
                                fontWeight: FontWeight.w700,
                              ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        AuthFormWidget(
                          buttonLabel: 'Login',
                          showNameField: false,
                          onSubmit: (name, email, password) async {
                            try {
                              await authNotifier.login(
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
                                text: 'Login failed: $message',
                                type: NesSnackbarType.error,
                              );
                            }
                          },
                          isLoading: authState.isLoading,
                        ),
                        const SizedBox(height: 20),
                        NesButton.text(
                          type: NesButtonType.normal,
                          text: 'Create account',
                          buttonWidth: double.infinity,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SignupPage(),
                              ),
                            );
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
