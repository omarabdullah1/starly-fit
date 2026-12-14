import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/hud_common.dart';
import '../../../../core/widgets/hud_scaffold.dart';
import '../../../../core/widgets/neon_button.dart';
import '../../../clients/data/models/subscription_package.dart';
import '../../data/repositories/targets_repository.dart';

/// Director-only settings for InstaPay link/account and package prices.
class DirectorSettingsScreen extends StatefulWidget {
  const DirectorSettingsScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<DirectorSettingsScreen> createState() => _DirectorSettingsScreenState();
}

class _DirectorSettingsScreenState extends State<DirectorSettingsScreen> {
  final _repo = getIt<TargetsRepository>();
  final _link = TextEditingController();
  final _account = TextEditingController();
  final Map<int, TextEditingController> _oneToOne = {};
  final Map<int, TextEditingController> _group = {};

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    for (final s in kPackageSessions) {
      _oneToOne[s] = TextEditingController();
      _group[s] = TextEditingController();
    }
    _load();
  }

  Future<void> _load() async {
    final cfg = await _repo.fetchAppConfig();
    if (!mounted) return;
    _link.text = cfg.instapayLink;
    _account.text = cfg.instapayAccountName;
    for (final s in kPackageSessions) {
      _oneToOne[s]!.text = (cfg.oneToOnePrices[s] ?? 0).toStringAsFixed(0);
      _group[s]!.text = (cfg.groupPrices[s] ?? 0).toStringAsFixed(0);
    }
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _link.dispose();
    _account.dispose();
    for (final c in [..._oneToOne.values, ..._group.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final one = <int, double>{
      for (final s in kPackageSessions)
        s: double.tryParse(_oneToOne[s]!.text.trim()) ?? GymAppConfig.defaultOneToOnePrices[s]!,
    };
    final grp = <int, double>{
      for (final s in kPackageSessions)
        s: double.tryParse(_group[s]!.text.trim()) ?? GymAppConfig.defaultGroupPrices[s]!,
    };
    final r = await _repo.saveAppConfig(
      GymAppConfig(
        instapayLink: _link.text.trim(),
        instapayAccountName: _account.text.trim(),
        oneToOnePrices: one,
        groupPrices: grp,
      ),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    r.when(
      success: (_) {
        showHudSnack(context, 'Settings saved');
        if (!widget.embedded && context.canPop()) context.pop();
      },
      failure: (e) => showHudSnack(context, e, error: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return widget.embedded
          ? const LoadingView()
          : const HudScaffold(title: 'Payment & Pricing', body: LoadingView());
    }
    final content = ListView(
      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 40.h),
      children: [
        if (widget.embedded) ...[
          Text('PAYMENT & PRICING', style: AppTypography.hudHeadline),
          SizedBox(height: 8.h),
        ],
        const SectionHeader(title: 'InstaPay Account (Director)'),
          HudField(
            label: 'Account Name / IPA Handle',
            child: TextField(
              controller: _account,
              decoration: const InputDecoration(hintText: 'e.g. gymics@instapay'),
            ),
          ),
          HudField(
            label: 'InstaPay Payment Link',
            child: TextField(
              controller: _link,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(hintText: 'https://ipn.eg/S/...'),
            ),
          ),
          const SectionHeader(title: '1 : 1 Package Prices (EGP)'),
          for (final s in kPackageSessions)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                children: [
                  SizedBox(
                    width: 110.w,
                    child: Text(
                      '$s ${s == 1 ? 'Session' : 'Sessions'}',
                      style: AppTypography.label.copyWith(color: AppColors.primary),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _oneToOne[s],
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(suffixText: 'EGP'),
                    ),
                  ),
                ],
              ),
            ),
          const SectionHeader(title: 'Group Package Prices (EGP)'),
          for (final s in kPackageSessions)
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Row(
                children: [
                  SizedBox(
                    width: 110.w,
                    child: Text(
                      '$s ${s == 1 ? 'Session' : 'Sessions'}',
                      style: AppTypography.label.copyWith(color: AppColors.violet),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _group[s],
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(suffixText: 'EGP'),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: 18.h),
          NeonButton(label: 'Save Settings', icon: Icons.save_rounded, loading: _saving, onPressed: _save),
        ],
      );
    if (widget.embedded) return content;
    return HudScaffold(title: 'Payment & Pricing', body: content);
  }
}
