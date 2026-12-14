import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';

/// Email + password login for trainers, assistants, managers and directors.
class CrewLoginScreen extends StatelessWidget {
  const CrewLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(value: getIt<AuthCubit>(), child: const _CrewLoginView());
  }
}

class _CrewLoginView extends StatefulWidget {
  const _CrewLoginView();

  @override
  State<_CrewLoginView> createState() => _CrewLoginViewState();
}

class _CrewLoginViewState extends State<_CrewLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().signInCrew(email: _email.text.trim(), password: _password.text);
  }

  Future<void> _forgot() async {
    final error = Validators.crewIdentifier(_email.text);
    if (error != null) {
      showHudSnack(context, 'Enter your username or email first', error: true);
      return;
    }
    final result = await context.read<AuthCubit>().resetPassword(_email.text);
    if (!mounted) return;
    showHudSnack(
      context,
      result ?? 'Reset link sent to ${_email.text.trim()}',
      error: result != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: 'Crew Access',
      body: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, state) {
          if (state.status == ViewStatus.failure && state.error != null) {
            showHudSnack(context, state.error!, error: true);
          }
        },
        builder: (context, state) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
                child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TRAINERS · ASSISTANTS · MANAGERS · DIRECTORS',
                    style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                  ).hudIn(0),
                  SizedBox(height: 8.h),
                  Text(
                    'Sign in with the account your manager created for you.',
                    style: AppTypography.subtitle,
                  ).hudIn(1),
                  SizedBox(height: 28.h),
                  HudField(
                    label: 'Username or Email',
                    child: TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.text,
                      autofillHints: const [AutofillHints.username, AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      validator: Validators.crewIdentifier,
                      decoration: const InputDecoration(
                        hintText: 'ptd · fm · am · cpt  or  coach@gym.com',
                        prefixIcon: Icon(Icons.alternate_email_rounded),
                      ),
                    ),
                  ).hudIn(2),
                  HudField(
                    label: 'Password',
                    child: TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      validator: Validators.password,
                      decoration: InputDecoration(
                        hintText: '••••••••',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(
                            _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          ),
                        ),
                      ),
                    ),
                  ).hudIn(3),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: _forgot, child: const Text('FORGOT PASSWORD?')),
                  ),
                  SizedBox(height: 18.h),
                  NeonButton(
                    label: 'Enter',
                    icon: Icons.login_rounded,
                    loading: state.status.isSubmitting,
                    onPressed: _submit,
                  ).hudIn(4),
                ],
              ),
            ),
          ),
        ),
      );
        },
      ),
    );
  }
}
