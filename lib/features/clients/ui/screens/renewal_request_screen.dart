import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/session/session_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_card.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../requests/data/repositories/requests_repository.dart';
import '../../../targets/data/repositories/targets_repository.dart';
import '../../data/models/client.dart';
import '../../data/models/subscription_package.dart';
import '../../data/repositories/clients_repository.dart';

/// Member subscription renewal screen: choose package (1/4/8/12/24), payment
/// type (Cash / InstaPay + screenshot / Starly Pass unavailable) & submit.
class RenewalRequestScreen extends StatefulWidget {
  const RenewalRequestScreen({super.key, this.initialTrainerId});

  final String? initialTrainerId;

  @override
  State<RenewalRequestScreen> createState() => _RenewalRequestScreenState();
}

class _RenewalRequestScreenState extends State<RenewalRequestScreen> {
  final _viewer = getIt<SessionStore>().requireUser;
  final _note = TextEditingController();
  final _picker = ImagePicker();

  String? _selectedTrainerId;
  int _sessions = 8;
  PaymentMethod _method = PaymentMethod.cash;
  Uint8List? _receiptBytes;
  bool _submitting = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _openInstaPay(String rawLink) async {
    final trimmed = rawLink.trim();
    if (trimmed.isEmpty) {
      showHudSnack(context, 'InstaPay link not configured by Director yet.', error: true);
      return;
    }
    final uri = Uri.tryParse(trimmed.startsWith('http') ? trimmed : 'https://$trimmed');
    if (uri == null || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) showHudSnack(context, 'Could not open InstaPay link.', error: true);
    }
  }

  Future<void> _pickScreenshot() async {
    final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _receiptBytes = bytes);
  }

  Future<void> _submit(
    Client client,
    GymAppConfig config,
    String trainerId,
    String? trainerName,
    TrainingType trainingType,
  ) async {
    if (trainerId.isEmpty) {
      showHudSnack(context, 'Select a coach to renew with.', error: true);
      return;
    }
    if (_method == PaymentMethod.instapay && _receiptBytes == null) {
      showHudSnack(context, 'Please attach your InstaPay screenshot.', error: true);
      return;
    }
    setState(() => _submitting = true);
    final price = config.priceFor(_sessions, trainingType);
    final r = await getIt<RequestsRepository>().createRenewalRequest(
      client: client,
      actor: _viewer,
      packageSessions: _sessions,
      packagePrice: price,
      paymentMethod: _method,
      trainerId: trainerId,
      trainerName: trainerName,
      receiptBytes: _receiptBytes,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    r.when(
      success: (_) {
        showHudSnack(context, 'Renewal request sent to ${trainerName ?? 'your coach'}');
        context.pop();
      },
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final clientId = _viewer.clientId;
    if (clientId == null) {
      return const HudScaffold(
        title: 'Renew Plan',
        body: EmptyState(icon: Icons.error_outline, title: 'No member record linked'),
      );
    }

    return StreamBuilder<Client?>(
      stream: getIt<ClientsRepository>().watchClient(clientId),
      builder: (context, clientSnap) {
        final client = clientSnap.data;
        if (client == null) {
          return const HudScaffold(title: 'Renew Plan', body: LoadingView());
        }
        return StreamBuilder<GymAppConfig>(
          stream: getIt<TargetsRepository>().watchAppConfig(),
          builder: (context, cfgSnap) {
            final config = cfgSnap.data ?? const GymAppConfig();
            final plans = client.allPlans;
            final activeTid = (_selectedTrainerId != null &&
                    plans.any((p) => p.trainerId == _selectedTrainerId))
                ? _selectedTrainerId!
                : (widget.initialTrainerId != null &&
                          plans.any((p) => p.trainerId == widget.initialTrainerId))
                    ? widget.initialTrainerId!
                    : (plans.firstOrNull?.trainerId ?? client.trainerId);
            final selectedPlan = client.planFor(activeTid);
            final effectiveType = selectedPlan?.trainingType ?? client.trainingType;
            final effectiveTrainerName = selectedPlan?.trainerName ?? client.trainerName;
            final price = config.priceFor(_sessions, effectiveType);

            return HudScaffold(
              title: 'Renew Subscription',
              counter: effectiveType.short,
              body: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
                children: [
                  const SectionHeader(title: '1. Choose Coach'),
                  if (plans.isEmpty)
                    const HudNotice(
                      icon: Icons.sports_gymnastics_rounded,
                      color: AppColors.warning,
                      title: 'No subscribed coaches',
                      message: 'Scan a coach QR from your Home screen and wait for approval first.',
                    )
                  else
                    for (final plan in plans)
                      Padding(
                        padding: EdgeInsets.only(bottom: 8.h),
                        child: HudCard(
                          highlighted: plan.trainerId == activeTid,
                          onTap: () => setState(() => _selectedTrainerId = plan.trainerId),
                          padding: EdgeInsets.all(12.r),
                          child: Row(
                            children: [
                              Icon(
                                Icons.sports_rounded,
                                color: plan.trainerId == activeTid
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      plan.trainerName ?? 'Coach',
                                      style: AppTypography.title.copyWith(fontSize: 15),
                                    ),
                                    Text(
                                      '${plan.trainingType.label} · ${plan.remainingSessions}/${plan.packageSessions} sessions left',
                                      style: AppTypography.caption,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                plan.trainerId == activeTid
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: plan.trainerId == activeTid
                                    ? AppColors.primary
                                    : AppColors.textHint,
                              ),
                            ],
                          ),
                        ),
                      ),
                  const SectionHeader(title: '2. Select Package'),
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 8.h,
                    children: [
                      for (final count in kPackageSessions)
                        _PackageChip(
                          sessions: count,
                          price: config.priceFor(count, effectiveType),
                          selected: _sessions == count,
                          onTap: () => setState(() => _sessions = count),
                        ),
                    ],
                  ),
                  SizedBox(height: 12.h),
                  HudCard(
                    highlighted: true,
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('SELECTED PLAN', style: AppTypography.hudLabel),
                              Text(
                                '$_sessions ${effectiveType.label} Sessions${effectiveTrainerName != null ? ' · $effectiveTrainerName' : ''}',
                                style: AppTypography.title,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${price.toStringAsFixed(0)} EGP',
                          style: AppTypography.number.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  const SectionHeader(title: '3. Payment Method'),
                  for (final m in PaymentMethod.values)
                    Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: _PaymentTile(
                        method: m,
                        selected: _method == m,
                        onTap: m.isAvailable ? () => setState(() => _method = m) : null,
                      ),
                    ),
                  if (_method == PaymentMethod.instapay) ...[
                    const SectionHeader(title: 'InstaPay Transfer'),
                    HudCard(
                      highlighted: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('DIRECTOR INSTAPAY ACCOUNT', style: AppTypography.hudLabel),
                          SizedBox(height: 4.h),
                          if (config.instapayAccountName.isNotEmpty)
                            Text(config.instapayAccountName, style: AppTypography.title),
                          Text(
                            config.instapayLink.isEmpty
                                ? 'Link not configured yet. Ask your Director.'
                                : config.instapayLink,
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.primary),
                          ),
                          SizedBox(height: 12.h),
                          NeonButton(
                            label: 'Open InstaPay Link',
                            icon: Icons.open_in_new_rounded,
                            variant: NeonVariant.ghost,
                            onPressed: () => _openInstaPay(config.instapayLink),
                          ),
                          SizedBox(height: 12.h),
                          Text('UPLOAD PAYMENT SCREENSHOT', style: AppTypography.hudLabel),
                          SizedBox(height: 8.h),
                          if (_receiptBytes != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10.r),
                              child: Image.memory(
                                _receiptBytes!,
                                height: 180.h,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                            SizedBox(height: 8.h),
                          ],
                          NeonButton(
                            label: _receiptBytes == null ? 'Attach Screenshot' : 'Change Screenshot',
                            icon: Icons.add_photo_alternate_rounded,
                            variant: NeonVariant.ghost,
                            onPressed: _pickScreenshot,
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SectionHeader(title: 'Note (optional)'),
                  TextField(
                    controller: _note,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Any note for your trainer...'),
                  ),
                  SizedBox(height: 22.h),
                  NeonButton(
                    label: 'Send Renewal Request',
                    icon: Icons.send_rounded,
                    loading: _submitting,
                    onPressed: plans.isEmpty
                        ? null
                        : () => _submit(
                              client,
                              config,
                              activeTid,
                              effectiveTrainerName,
                              effectiveType,
                            ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PackageChip extends StatelessWidget {
  const _PackageChip({
    required this.sessions,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final int sessions;
  final double price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 108.w,
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.primaryGradient : AppColors.cardGradient,
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: selected ? Colors.transparent : AppColors.border),
          boxShadow: selected ? const [BoxShadow(color: AppColors.glow, blurRadius: 12)] : null,
        ),
        child: Column(
          children: [
            Text(
              '$sessions',
              style: AppTypography.number.copyWith(
                fontSize: 22,
                color: selected ? AppColors.onPrimary : AppColors.primary,
              ),
            ),
            Text(
              sessions == 1 ? 'SESSION' : 'SESSIONS',
              style: AppTypography.hudLabel.copyWith(
                fontSize: 9,
                color: selected ? AppColors.onPrimary : AppColors.textSecondary,
              ),
            ),
            SizedBox(height: 4.h),
            Text(
              '${price.toStringAsFixed(0)} EGP',
              style: AppTypography.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.onPrimary : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.method, required this.selected, this.onTap});

  final PaymentMethod method;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final available = method.isAvailable;
    final icon = switch (method) {
      PaymentMethod.cash => Icons.payments_rounded,
      PaymentMethod.instapay => Icons.account_balance_wallet_rounded,
      PaymentMethod.starlyPass => Icons.qr_code_2_rounded,
    };
    return Opacity(
      opacity: available ? 1.0 : 0.48,
      child: HudCard(
        highlighted: selected && available,
        onTap: onTap,
        padding: EdgeInsets.all(12.r),
        child: Row(
          children: [
            Icon(icon, color: available ? AppColors.primary : AppColors.textHint),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(method.label, style: AppTypography.title.copyWith(fontSize: 15)),
                  Text(
                    switch (method) {
                      PaymentMethod.cash => 'Pay in cash & your trainer confirms',
                      PaymentMethod.instapay => 'Pay via InstaPay link & upload screenshot',
                      PaymentMethod.starlyPass => 'غير متاح حاليا · Digital gym pass coming soon',
                    },
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            if (!available)
              const HudBadge(text: 'غير متاح حاليا', color: AppColors.danger)
            else if (selected)
              const Icon(Icons.check_circle_rounded, color: AppColors.primary)
            else
              const Icon(Icons.radio_button_unchecked_rounded, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
