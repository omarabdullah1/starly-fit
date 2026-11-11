import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

/// Member login: phone number + the 6-digit PIN given by the trainer.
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
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  int _shake = 0;

  @override
  void dispose() {
    _phone.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_pin.text.length != 6) {
      setState(() => _shake++);
      return;
    }
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().signInMember(phone: _phone.text, pin: _pin.text);
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: 'Member Login',
      body: BlocConsumer<AuthCubit, AuthState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, state) {
          if (state.status == ViewStatus.failure && state.error != null) {
            setState(() => _shake++);
            _pin.clear();
            showHudSnack(context, state.error!, error: true);
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 24.h),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'READY, PLAYER?',
                    style: AppTypography.hudLabel.copyWith(color: AppColors.primary),
                  ).hudIn(0),
                  SizedBox(height: 8.h),
                  Text(
                    'Use your phone number and the 6-digit PIN your trainer gave you.',
                    style: AppTypography.subtitle,
                  ).hudIn(1),
                  SizedBox(height: 28.h),
                  HudField(
                    label: 'Phone number',
                    child: TextFormField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      validator: Validators.phone,
                      textInputAction: TextInputAction.next,
                      onFieldSubmitted: (_) => _pinFocus.requestFocus(),
                      decoration: const InputDecoration(
                        hintText: '01xxxxxxxxx',
                        prefixIcon: Icon(Icons.phone_iphone_rounded),
                      ),
                    ),
                  ).hudIn(2),
                  Text('PIN CODE', style: AppTypography.hudLabel).hudIn(3),
                  SizedBox(height: 8.h),
                  PinBoxes(controller: _pin, focusNode: _pinFocus, onCompleted: (_) => _submit())
                      .animate(key: ValueKey(_shake), target: _shake > 0 ? 1 : 0)
                      .shakeX(hz: 6, amount: 6, duration: 420.ms),
                  SizedBox(height: 30.h),
                  NeonButton(
                    label: 'Start',
                    icon: Icons.play_arrow_rounded,
                    loading: state.status.isSubmitting,
                    onPressed: _submit,
                  ).hudIn(5),
                  SizedBox(height: 16.h),
                  Center(
                    child: Text(
                      'No PIN yet? Ask your trainer to generate one.',
                      style: AppTypography.caption,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Six glowing digit boxes backed by one hidden text field.
class PinBoxes extends StatelessWidget {
  const PinBoxes({super.key, required this.controller, required this.focusNode, this.onCompleted});

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String>? onCompleted;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: focusNode.requestFocus,
      child: Stack(
        children: [
          // Invisible field that owns the keyboard.
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 56.h,
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                keyboardType: TextInputType.number,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (v) {
                  if (v.length == 6) onCompleted?.call(v);
                },
                decoration: const InputDecoration(counterText: ''),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([controller, focusNode]),
            builder: (context, _) {
              final text = controller.text;
              return Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) SizedBox(width: 8.w),
                    Expanded(
                      child: _PinBox(
                        digit: i < text.length ? text[i] : null,
                        active: focusNode.hasFocus && i == text.length.clamp(0, 5),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PinBox extends StatelessWidget {
  const _PinBox({required this.digit, required this.active});

  final String? digit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final filled = digit != null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      height: 56.h,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? AppColors.primarySoft : AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: active || filled ? AppColors.primary : AppColors.border,
          width: active ? 1.6 : 1,
        ),
        boxShadow: active ? const [BoxShadow(color: Color(0x332BE4F4), blurRadius: 12)] : null,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 150),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: Text(
          digit == null ? '' : '•',
          key: ValueKey(digit),
          style: AppTypography.number.copyWith(color: AppColors.primary),
        ),
      ),
    );
  }
}
