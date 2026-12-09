import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/referral_service.dart';
import 'auth_screen.dart';

/// „Покани приятел": собственият код + споделяне, брой поканени и поле за код
/// от приятел. И двамата получават [ReferralService.rewardDays] дни без реклами.
class InviteFriendScreen extends StatefulWidget {
  const InviteFriendScreen({super.key});

  @override
  State<InviteFriendScreen> createState() => _InviteFriendScreenState();
}

const String _shareUrl = 'https://taskify1969.com/n?utm_source=referral';

class _InviteFriendScreenState extends State<InviteFriendScreen> {
  final _referral = ReferralService.instance;
  final _codeCtrl = TextEditingController();
  String? _myCode;
  bool _loadingCode = true;
  bool _applying = false;
  ReferralRedeemResult? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!_referral.canInvite) {
      setState(() => _loadingCode = false);
      return;
    }
    final code = await _referral.myCode();
    _referral.syncRewards();
    if (!mounted) return;
    setState(() {
      _myCode = code;
      _loadingCode = false;
    });
  }

  Future<void> _share(String code) async {
    final l10n = AppLocalizations.of(context);
    AnalyticsService.instance.logReferralShared();
    await Share.share(l10n.inviteShareText(code, _shareUrl));
  }

  Future<void> _copy(String code) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.inviteCopied)));
  }

  Future<void> _apply() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _applying = true;
      _result = null;
    });
    final r = await _referral.redeem(_codeCtrl.text);
    if (!mounted) return;
    setState(() {
      _applying = false;
      _result = r;
      if (r == ReferralRedeemResult.success) _codeCtrl.clear();
    });
  }

  String _resultText(AppLocalizations l10n, ReferralRedeemResult r) =>
      switch (r) {
        ReferralRedeemResult.success => l10n.inviteSuccess,
        ReferralRedeemResult.invalid => l10n.inviteInvalid,
        ReferralRedeemResult.ownCode => l10n.inviteOwn,
        ReferralRedeemResult.alreadyUsed => l10n.inviteAlready,
        ReferralRedeemResult.notNewAccount => l10n.inviteNotNew,
        ReferralRedeemResult.notSignedIn => l10n.inviteLogin,
        ReferralRedeemResult.error => l10n.inviteError,
      };

  Future<void> _signIn() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
    if (!mounted) return;
    setState(() => _loadingCode = true);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.inviteTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('🎁',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 52)),
          const SizedBox(height: 12),
          Text(
            l10n.inviteSubtitle,
            textAlign: TextAlign.center,
            style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.inviteHowTo,
            textAlign: TextAlign.center,
            style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 24),
          if (!_referral.canInvite)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(l10n.inviteLogin, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      icon: const Icon(Icons.login),
                      label: Text(l10n.inviteSignIn),
                      onPressed: _signIn,
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _myCodeCard(l10n, scheme, text),
            const SizedBox(height: 24),
            _redeemCard(l10n, scheme, text),
          ],
        ],
      ),
    );
  }

  Widget _myCodeCard(
      AppLocalizations l10n, ColorScheme scheme, TextTheme text) {
    final code = _myCode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(l10n.inviteYourCode, style: text.labelLarge),
            const SizedBox(height: 8),
            if (_loadingCode)
              const Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              )
            else if (code == null)
              Text(l10n.inviteError, style: TextStyle(color: scheme.error))
            else ...[
              InkWell(
                onTap: () => _copy(code),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SelectableText(
                        code,
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.copy, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.share),
                label: Text(l10n.inviteShare),
                onPressed: () => _share(code),
              ),
            ],
            const SizedBox(height: 12),
            ValueListenableBuilder<int>(
              valueListenable: _referral.invitedCount,
              builder: (_, n, __) => Text(
                l10n.inviteJoined(
                  n > ReferralService.maxRewards ? ReferralService.maxRewards : n,
                  ReferralService.maxRewards,
                ),
                style: text.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _redeemCard(
      AppLocalizations l10n, ColorScheme scheme, TextTheme text) {
    final r = _result;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.inviteHaveCode, style: text.titleMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _codeCtrl,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.inviteEnterCode,
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _applying ? null : _apply(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _applying ? null : _apply,
              child: _applying
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.inviteApply),
            ),
            if (r != null) ...[
              const SizedBox(height: 12),
              Text(
                _resultText(l10n, r),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: r == ReferralRedeemResult.success
                      ? scheme.primary
                      : scheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
