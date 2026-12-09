import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' show MobileAds;

import '../services/ad_consent_service.dart';
import '../services/analytics_service.dart';
import '../widgets/banner_ad_widget.dart' show adsInitializedNotifier;
import '../services/auth_service.dart';
import '../services/cloud/sync_controller.dart';
import '../services/backup_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_screen.dart';
import 'diag_screen.dart';
import '../services/habit_service.dart';
import '../services/music_service.dart';
import '../services/notification_service.dart';
import '../services/purchase_service.dart';
import '../services/theme_service.dart';
import '../widgets/cross_promo_card.dart';
import '../widgets/music_toggle_button.dart';
import 'invite_friend_screen.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _displayName = 'Habit User';
  bool _notificationsEnabled = true;
  bool _smartEnabled = true;
  bool _smartSilent = false;
  bool _streakGrace = true;
  bool _analyticsEnabled = true;
  TimeOfDay _dailyTime = const TimeOfDay(hour: 20, minute: 0);
  bool _isAdFree = false;
  // Real app version, read from the platform so it never goes stale.
  String _appVersion = '';
  // 7 taps on the version row open the hidden diagnostics screen.
  int _versionTaps = 0;
  DateTime? _lastVersionTap;

  void _onVersionTap() {
    final now = DateTime.now();
    if (_lastVersionTap == null ||
        now.difference(_lastVersionTap!) > const Duration(seconds: 2)) {
      _versionTaps = 0;
    }
    _lastVersionTap = now;
    _versionTaps++;
    if (_versionTaps >= 7) {
      _versionTaps = 0;
      Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const DiagScreen()));
    }
  }

  final _nameCtrl = TextEditingController(text: 'Habit User');

  @override
  void initState() {
    super.initState();
    _load();
    _loadVersion();
    PurchaseService.instance.adFreeNotifier.addListener(_onAdFreeChanged);
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      // Show build number too (diagnostics), e.g. "1.4.13 (35)".
      if (mounted) {
        setState(() => _appVersion = '${info.version} (${info.buildNumber})');
      }
    } catch (_) {
      // Leave blank if the platform channel is unavailable (e.g. tests).
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(kPrefsProfile);

    String name = _displayName;
    bool notif = true;
    bool smart = true;
    bool silent = false;
    bool grace = true;
    TimeOfDay time = _dailyTime;

    if (jsonStr != null) {
      try {
        final d = jsonDecode(jsonStr) as Map<String, dynamic>;
        name = d['name'] as String? ?? name;
        notif = d['notificationsEnabled'] as bool? ?? notif;
        smart = d['smartRemindersEnabled'] as bool? ?? smart;
        silent = d['smartRemindersSilent'] as bool? ?? silent;
        grace = d['streakGraceEnabled'] as bool? ?? grace;
        final h = (d['hour'] as num?)?.toInt() ?? time.hour;
        final m = (d['minute'] as num?)?.toInt() ?? time.minute;
        time = TimeOfDay(hour: h, minute: m);
      } catch (_) {}
    }

    final analyticsOn = await AnalyticsService.instance.isEnabled();

    if (!mounted) return;
    setState(() {
      _displayName = name;
      _notificationsEnabled = notif;
      _smartEnabled = smart;
      _smartSilent = silent;
      _streakGrace = grace;
      _analyticsEnabled = analyticsOn;
      _dailyTime = time;
      _nameCtrl.text = name;
      _isAdFree = PurchaseService.instance.isAdFree;
    });
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final fields = {
      'name': _displayName,
      'notificationsEnabled': _notificationsEnabled,
      'smartRemindersEnabled': _smartEnabled,
      'smartRemindersSilent': _smartSilent,
      'streakGraceEnabled': _streakGrace,
      'hour': _dailyTime.hour,
      'minute': _dailyTime.minute,
    };
    await prefs.setString(kPrefsProfile, jsonEncode(fields));
    // ЕТАП 2: mirror profile/settings to the cloud (LWW) so the other device
    // converges. No-op when cloud sync is off.
    await SyncController.instance.writeProfileCloud(fields);
  }

  Future<void> _editName() async {
    final l10n = AppLocalizations.of(context);
    _nameCtrl.text = _displayName;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.yourName),
        content: TextField(
          controller: _nameCtrl,
          decoration: InputDecoration(labelText: l10n.nickname),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () {
              final t = _nameCtrl.text.trim();
              if (t.isNotEmpty) {
                setState(() => _displayName = t);
                _saveProfile();
              }
              Navigator.pop(ctx);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked =
        await showTimePicker(context: context, initialTime: _dailyTime);
    if (picked != null) {
      setState(() => _dailyTime = picked);
      _saveProfile();
    }
  }

  Future<void> _applyNotifications() async {
    if (_notificationsEnabled) {
      await NotificationService().scheduleDailyReminderAt(_dailyTime);
    } else {
      await NotificationService().cancelDailyReminder();
    }
    await _saveProfile();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).remindersUpdated)),
    );
  }

  /// Persists the chosen language, applies it app-wide, and reschedules
  /// notifications so their text switches to the new language too.
  Future<void> _onLanguageChanged(String code) async {
    await saveLocalePreference(code);
    if (_notificationsEnabled) {
      await NotificationService().scheduleDailyReminderAt(_dailyTime);
    }
    final habits = await HabitService.loadHabits();
    await NotificationService().cancelSmartReminders();
    if (_smartEnabled) {
      await NotificationService().scheduleSmartRemindersForToday(habits);
    }
    if (mounted) setState(() {});
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    PurchaseService.instance.adFreeNotifier.removeListener(_onAdFreeChanged);
    _nameCtrl.dispose();
    super.dispose();
  }

  void _onAdFreeChanged() {
    if (mounted) {
      setState(() => _isAdFree = PurchaseService.instance.isAdFree);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        centerTitle: true,
        actions: const [MusicToggleButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // ── Standalone card on top (not collapsible) ──
          _Section(
            label: l10n.sectionAds,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _premiumCard(),
                const SizedBox(height: 8),
                _inviteTile(),
              ],
            ),
          ),
          const SizedBox(height: 4),

          // ── Collapsible logical groups ──
          SettingsGroup(
            key: const ValueKey('group-profile'),
            title: l10n.sectionProfile,
            icon: Icons.person_outline,
            color: const Color(0xFF26C6DA),
            children: [_profileTile()],
          ),
          SettingsGroup(
            title: l10n.groupAppearance,
            icon: Icons.palette_outlined,
            color: const Color(0xFF7C4DFF),
            children: [
              _subLabel(l10n.sectionAppearance),
              _themeSelector(),
              const SizedBox(height: 16),
              _subLabel(l10n.sectionViewMode),
              _viewModeSelector(),
              const SizedBox(height: 16),
              _subLabel(l10n.sectionLanguage),
              _languageSelector(),
              const SizedBox(height: 16),
              _subLabel(l10n.sectionMusic),
              _musicSection(),
            ],
          ),
          SettingsGroup(
            title: l10n.groupHabitsStreaks,
            icon: Icons.local_fire_department_outlined,
            color: const Color(0xFFFF7043),
            children: [_streakSection()],
          ),
          SettingsGroup(
            title: l10n.groupNotifications,
            icon: Icons.notifications_outlined,
            color: const Color(0xFF29B6F6),
            children: [_notificationsSection()],
          ),
          SettingsGroup(
            title: l10n.groupData,
            icon: Icons.storage_outlined,
            color: const Color(0xFF66BB6A),
            children: [_dataSection()],
          ),
          SettingsGroup(
            title: l10n.groupPrivacy,
            icon: Icons.privacy_tip_outlined,
            color: const Color(0xFF8D6E63),
            children: [_privacySection()],
          ),
          SettingsGroup(
            title: l10n.groupMore,
            icon: Icons.more_horiz,
            color: const Color(0xFF9E9E9E),
            children: [
              _infoSection(),
              const SizedBox(height: 8),
              // Cross-promo of our other app (hides itself when Taskify is
              // already installed on Android).
              const CrossPromoCard(),
            ],
          ),
        ],
      ),
    );
  }

  /// Small sub-heading used inside a group that bundles several former
  /// sections (e.g. Тема / Език / Музика under „Външен вид").
  Widget _subLabel(String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: scheme.onSurfaceVariant,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  // ── Language selector ────────────────────────────────────────────
  // A dropdown (not a segmented row) so new languages just extend the list
  // instead of fighting for width. Native language names come from l10n.
  Widget _languageSelector() {
    final current = localeNotifier.value.languageCode;
    final l10n = AppLocalizations.of(context);
    // languageCode → native display name (kept in the native language, l10n-backed).
    final names = <String, String>{
      'bg': l10n.languageBulgarian,
      'en': l10n.languageEnglish,
      'nl': l10n.languageDutch,
    };
    // Guard against a stored locale that isn't in the list (avoids a dropdown
    // assertion) by falling back to English.
    final value = names.containsKey(current) ? current : 'en';
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(
        isDense: true,
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
      items: [
        for (final e in names.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: (code) {
        if (code != null && code != current) _onLanguageChanged(code);
      },
    );
  }

  // ── Profile ──────────────────────────────────────────────────────
  Widget _profileTile() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final header = Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [
                scheme.primary.withValues(alpha: 0.35),
                scheme.tertiary.withValues(alpha: 0.6),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Icon(Icons.person, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _displayName,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                _isAdFree ? l10n.profileAdFree : l10n.profileFreePlan,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: _isAdFree
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _editName,
          icon: const Icon(Icons.edit_outlined),
          tooltip: l10n.editTooltip,
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const Divider(height: 24),
        _accountTile(),
      ],
    );
  }

  // ── Cloud account (optional) ─────────────────────────────────────
  Widget _accountTile() {
    return StreamBuilder(
      stream: AuthService.instance.authState,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final l10n = AppLocalizations.of(context);
        // An anonymous user is treated as "not signed in": offer Вход/Регистрация
        // (link), NEVER Изход — signing out an anon would orphan its data. The
        // Delete option stays, so an anon can intentionally clear its data.
        if (!AuthService.instance.hasRealAccount) {
          final isAnon = AuthService.instance.isAnonymous;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey('account-open-auth'),
                onPressed: _openAuth,
                icon: const Icon(Icons.cloud_outlined),
                label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l10n.accountSignInRegister)),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.accountSignInBlurb,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
              if (isAnon) ...[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _deleteAccount,
                    icon: Icon(Icons.delete_forever_outlined,
                        size: 18, color: scheme.error),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.accountDelete,
                          style: TextStyle(color: scheme.error)),
                    ),
                  ),
                ),
              ],
            ],
          );
        }
        final email = AuthService.instance.email ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_done_outlined, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.accountSynced,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(email,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Full-width, stacked — a long word like „Синхронизирай" must never
            // wrap mid-word (esp. at large system font). FittedBox shrinks the
            // label rather than breaking it, whatever the width / text scale.
            OutlinedButton.icon(
              onPressed: _syncNow,
              icon: const Icon(Icons.sync, size: 18),
              label: FittedBox(
                  fit: BoxFit.scaleDown, child: Text(l10n.accountSync)),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('account-logout'),
              onPressed: _logout,
              icon: const Icon(Icons.logout, size: 18),
              label: FittedBox(
                  fit: BoxFit.scaleDown, child: Text(l10n.accountLogout)),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _deleteAccount,
                icon: Icon(Icons.delete_forever_outlined,
                    size: 18, color: scheme.error),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(l10n.accountDelete,
                      style: TextStyle(color: scheme.error)),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openAuth() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
    if (!mounted) return;
    if (ok == true) {
      setState(() {}); // reflect logged-in state + refresh reads
      _snack(AppLocalizations.of(context).accountSignedInSyncing);
    }
  }

  Future<void> _syncNow() async {
    final l10n = AppLocalizations.of(context);
    _snack(l10n.accountSyncing);
    // ЕТАП 2: sync is real-time — the month/habit listeners keep the device in
    // step with the cloud continuously, so there is nothing to push/pull on
    // demand. Firestore flushes any buffered offline writes on its own; this just
    // confirms the live state.
    await FirebaseFirestore.instance.waitForPendingWrites();
    if (!mounted) return;
    setState(() {});
    _snack(l10n.accountSyncedUp);
  }

  Future<void> _logout() async {
    final l10n = AppLocalizations.of(context);
    await AuthService.instance.signOut();
    if (!mounted) return;
    setState(() {});
    // ЕТАП 2: with cloud sync, the data lives in the profile (not this device).
    _snack(l10n.accountLoggedOutCloud);
  }

  Future<void> _deleteAccount() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.accountDeleteTitle),
        content: Text(l10n.accountDeleteBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.accountDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // deleteAccount() removes the Firestore subtree (deleteProfile) + the Auth
    // user, then re-points sync at a fresh anonymous profile.
    final res = await AuthService.instance.deleteAccount();
    if (!mounted) return;
    setState(() {});
    _snack(res.ok
        ? l10n.accountDeleted
        : authErrorMessage(l10n, res.error ?? AuthError.generic));
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Ads card ─────────────────────────────────────────────────────
  Widget _premiumCard() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final price = PurchaseService.instance.removeAdsPrice;
    final tempUntil = PurchaseService.instance.adFreeUntil;
    if (PurchaseService.instance.isPermanentlyAdFree) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              scheme.primary.withValues(alpha: 0.12),
              scheme.secondary.withValues(alpha: 0.12),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.primary.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            const Text('✨', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    PurchaseService.instance.isPaidPro
                        ? l10n.proActiveTitle
                        : l10n.adsRemovedTitle,
                    style: TextStyle(
                        fontWeight: FontWeight.w700, color: scheme.primary),
                  ),
                  Text(
                    l10n.adsRemovedThanks,
                    style: TextStyle(
                        fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final store = PurchaseService.instance;
    final dateFmt =
        DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('⭐', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.proTitle,
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: scheme.onSurface),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.proSubtitle,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        if (tempUntil != null) ...[
          const SizedBox(height: 6),
          Text(
            l10n.proUntilLine(dateFmt.format(tempUntil)),
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.primary),
          ),
        ],
        if (store.isGrandfathered) ...[
          const SizedBox(height: 6),
          Text(
            l10n.proGrandfathered,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => PaywallScreen.open(context, source: 'settings'),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              l10n.proGetButton,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        // Старите потребители могат и само да махнат рекламите (старата цена).
        if (store.isGrandfathered && price != null)
          Center(
            child: TextButton(
              onPressed: _removeAds,
              child: Text(l10n.proLegacyRemoveAds(price)),
            ),
          ),
        // Магазините изискват видим начин за възстановяване на покупки.
        Center(
          child: TextButton(
            onPressed: _restorePurchases,
            child: Text(l10n.restorePurchasesBtn),
          ),
        ),
      ],
    );
  }

  /// „Покани приятел" — 30 дни Pro за двамата.
  Widget _inviteTile() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer.withValues(alpha: 0.5),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: const Text('🎁', style: TextStyle(fontSize: 22)),
        title: Text(l10n.inviteTitle,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(l10n.inviteSubtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const InviteFriendScreen()),
        ),
      ),
    );
  }

  Future<void> _removeAds() async {
    final started = await PurchaseService.instance.buyRemoveAds();
    if (!mounted || started) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).purchaseUnavailable),
      ),
    );
  }

  Future<void> _restorePurchases() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text(l10n.restoreChecking)));
    // Fire the restore; a recovered purchase arrives on the purchase stream and
    // flips adFreeNotifier, which _onAdFreeChanged already listens to and uses
    // to rebuild this card into the "ads removed" state.
    await PurchaseService.instance.restore();
  }

  // ── Music ────────────────────────────────────────────────────────
  Widget _musicSection() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.musicHint,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Text(
          l10n.sleepTimer,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface),
        ),
        const SizedBox(height: 8),
        ValueListenableBuilder<int>(
          valueListenable: MusicService.instance.sleepMinutes,
          builder: (context, mins, _) => Wrap(
            spacing: 8,
            children: [0, 10, 20, 30].map((m) {
              return ChoiceChip(
                label: Text(m == 0 ? l10n.timerOff : l10n.timerMinutes(m)),
                selected: mins == m,
                onSelected: (_) => MusicService.instance.setSleepTimer(m),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ── Streak ───────────────────────────────────────────────────────
  Widget _streakSection() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _streakGrace,
          onChanged: (v) {
            setState(() => _streakGrace = v);
            _saveProfile();
          },
          title: Text(l10n.streakFreeze),
          subtitle: Text(l10n.streakFreezeSub),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.event_busy_outlined,
                  size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.pauseSettingsHint,
                  style: TextStyle(
                      fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Data (backup / restore) ──────────────────────────────────────
  Widget _dataSection() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.dataHint,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _exportBackup,
            icon: const Icon(Icons.upload_file, size: 18),
            label: Text(l10n.backupBtn),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _importBackup,
            icon: const Icon(Icons.download, size: 18),
            label: Text(l10n.restoreBtn),
          ),
        ),
      ],
    );
  }

  Future<void> _exportBackup() async {
    final l10n = AppLocalizations.of(context);
    try {
      final json = await BackupService.exportJson();
      final path = await FilePicker.platform.saveFile(
        dialogTitle: l10n.saveBackupDialog,
        fileName: BackupService.suggestedFileName(),
        type: FileType.any,
        bytes: Uint8List.fromList(utf8.encode(json)),
      );
      if (!mounted) return;
      if (path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.backupSaved)),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.backupError)),
      );
    }
  }

  Future<void> _importBackup() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty) return;
    final path = result.files.single.path;
    if (path == null) return;

    // Validate (no writes yet) so we can warn/confirm before replacing data.
    BackupResult parsed;
    try {
      final content = await File(path).readAsString();
      parsed = BackupService.validate(content);
    } catch (_) {
      parsed = const BackupResult(BackupStatus.invalid);
    }
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (parsed.status == BackupStatus.tooNew) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.restoreTooNew)));
      return;
    }
    if (parsed.status != BackupStatus.ok || parsed.data == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.restoreInvalid)));
      return;
    }

    // Explicit confirmation — restoring overwrites all current data.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.restoreConfirmTitle),
        content: Text(l10n.restoreConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.restoreReplace),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await BackupService.apply(parsed.data!);
    if (!mounted) return;
    // Restart the widget tree so every screen reloads from the imported data.
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (r) => false);
    messenger.showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
  }

  // ── Theme selector ───────────────────────────────────────────────
  Widget _themeSelector() {
    // Read directly — outer ValueListenableBuilder in HabitApp handles rebuilds.
    // Icons are intentionally omitted so all three labels fit on narrow screens.
    final mode = themeNotifier.value;
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<ThemeMode>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        segments: [
          ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
          ButtonSegment(value: ThemeMode.system, label: Text(l10n.themeAuto)),
          ButtonSegment(value: ThemeMode.light, label: Text(l10n.themeLight)),
        ],
        selected: {mode},
        onSelectionChanged: (s) {
          saveThemePreference(s.first);
          setState(() {});
        },
      ),
    );
  }

  // ── Home layout (Standard list / Circles grid) ────────────────────
  // Persisted via viewModeNotifier; the Home screen listens and swaps the
  // day's habits between the restored card list and the fill-up circle grid.
  Widget _viewModeSelector() {
    final mode = viewModeNotifier.value;
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<HabitViewMode>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          visualDensity: VisualDensity.compact,
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        segments: [
          ButtonSegment(
              value: HabitViewMode.standard,
              label: Text(l10n.viewModeStandard)),
          ButtonSegment(
              value: HabitViewMode.circles,
              label: Text(l10n.viewModeCircles)),
        ],
        selected: {mode},
        onSelectionChanged: (s) {
          saveViewModePreference(s.first);
          setState(() {});
        },
      ),
    );
  }

  // ── Notifications ────────────────────────────────────────────────
  Widget _notificationsSection() {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _notificationsEnabled,
          onChanged: (v) {
            setState(() => _notificationsEnabled = v);
            _saveProfile();
          },
          title: Text(l10n.dailyReminder),
          subtitle: Text(l10n.dailyReminderSub),
        ),
        if (_notificationsEnabled)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.reminderTime),
            subtitle: Text(_fmt(_dailyTime)),
            trailing: const Icon(Icons.edit_outlined, size: 18),
            onTap: _pickTime,
          ),
        const Divider(height: 16),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _smartEnabled,
          onChanged: (v) {
            setState(() => _smartEnabled = v);
            _saveProfile();
          },
          title: Text(l10n.smartReminders),
          subtitle: Text(l10n.smartRemindersSub),
        ),
        if (_smartEnabled)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _smartSilent,
            onChanged: (v) {
              setState(() => _smartSilent = v);
              _saveProfile();
            },
            title: Text(l10n.silent),
            subtitle: Text(l10n.silentSub),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _applyNotifications,
          icon: const Icon(Icons.save_outlined, size: 18),
          label: Text(l10n.save),
        ),
      ],
    );
  }

  // ── Privacy ──────────────────────────────────────────────────────
  // No UMP/consent dialog exists in the app, so this toggle IS the
  // analytics-storage consent control (ON by default). Flipping it applies
  // live via AnalyticsService (collection + analytics_storage consent);
  // ad signals stay denied regardless.
  Widget _privacySection() {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _analyticsEnabled,
          onChanged: (v) {
            setState(() => _analyticsEnabled = v);
            AnalyticsService.instance.setEnabled(v);
          },
          title: Text(l10n.analyticsToggle),
          subtitle: Text(l10n.analyticsToggleSub),
        ),
        // Промяна/оттегляне на рекламното съгласие (GDPR) — само когато UMP
        // каже, че е нужно (ЕС/ЕИП/UK).
        ValueListenableBuilder<bool>(
          valueListenable: AdConsentService.instance.privacyOptionsRequired,
          builder: (context, needed, _) => needed
              ? ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.adConsentTitle),
                  subtitle: Text(l10n.adConsentSub),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _changeAdConsent,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Future<void> _changeAdConsent() async {
    await AdConsentService.instance.showPrivacyOptionsForm();
    // Ако съгласието е дадено едва сега — пускаме рекламния SDK.
    if (AdConsentService.instance.canRequestAds &&
        !adsInitializedNotifier.value) {
      try {
        await MobileAds.instance.initialize();
        adsInitializedNotifier.value = true;
      } catch (_) {}
    }
  }

  // ── Info ─────────────────────────────────────────────────────────
  Widget _infoSection() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onVersionTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.version),
              Text(_appVersion,
                  style: TextStyle(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
        const Divider(height: 20),
        Text(
          l10n.infoTagline,
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

}

// ── Collapsible group ─────────────────────────────────────────────
/// A collapsible logical group in Settings (Taskify model), styled with the
/// Навици palette. Purely a visual wrapper — each section's behaviour is
/// unchanged; it just moves inside a group.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
    this.initiallyExpanded = false,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.palette.border),
      ),
      child: Theme(
        // Hide ExpansionTile's default dividers for a cleaner look.
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.2,
            ),
          ),
          initiallyExpanded: initiallyExpanded,
          shape: const Border(),
          collapsedShape: const Border(),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          children: children,
        ),
      ),
    );
  }
}

// ── Section wrapper ───────────────────────────────────────────────
class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 5),
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
                letterSpacing: 1.1,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.palette.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.palette.border),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}
