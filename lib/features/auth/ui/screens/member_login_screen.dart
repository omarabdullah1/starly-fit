import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/utils/view_status.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../logic/auth_cubit.dart';
import '../../logic/auth_state.dart';

/// Member login: phone number + password chosen during QR registration.
class MemberLoginScreen extends StatelessWidget {
  const MemberLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AuthCubit>.value(
      value: getIt<AuthCubit>(),
      child: const _MemberLoginView(),
    );
  }
}

class _MemberLoginView extends StatefulWidget {
  const _MemberLoginView();

  @override
  State<_MemberLoginView> createState() => _MemberLoginViewState();
}

class _MemberLoginViewState extends State<_MemberLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().signInMember(phone: _phone.text, password: _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: 'Member Login',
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
                    'WELCOME BACK',
                    style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                  ).hudIn(0),
                  SizedBox(height: 8.h),
                  Text(
                    'Sign in with your phone number (or "mem") and password.',
                    style: AppTypography.subtitle,
                  ).hudIn(1),
                  SizedBox(height: 28.h),
                  HudField(
                    label: 'Phone or Username',
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.text,
                      autofillHints: const [AutofillHints.username, AutofillHints.telephoneNumber],
                      validator: Validators.memberIdentifier,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        hintText: 'mem  or  01xxxxxxxxx',
                        prefixIcon: Icon(Icons.phone_iphone_rounded),
                      ),
                    ),
                  ).hudIn(2),
                  HudField(
                    label: 'Password',
                    child: TextFormField(
                      controller: _password,
                      obscureText: _obscure,
                      autofillHints: const [AutofillHints.password],
                      validator: Validators.password,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        hintText: '••••••',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                    ),
                  ).hudIn(3),
                  SizedBox(height: 24.h),
                  NeonButton(
                    label: 'Sign In',
                    icon: Icons.play_arrow_rounded,
                    loading: state.status.isSubmitting,
                    onPressed: _submit,
                  ).hudIn(4),
                  SizedBox(height: 16.h),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => context.pushReplacement(AppRoutes.memberQrJoin),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                      label: const Text('New member? Join via Coach QR'),
                    ),
                  ),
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
