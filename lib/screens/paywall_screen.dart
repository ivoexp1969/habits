import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/purchase_service.dart';

/// Екран „Навици Pro": месец / година / завинаги от текущата оферта в RevenueCat.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key, required this.source});

  /// Откъде е отворен (за аналитиката): 'limit', 'settings', 'snack'.
  final String source;

  static Future<void> open(BuildContext context, {required String source}) {
    AnalyticsService.instance.logPaywallShown(source);
    return Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PaywallScreen(source: source)),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  final _store = PurchaseService.instance;
  List<Package> _packages = const [];
  Package? _selected;
  bool _loading = true;
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await _store.proPackages();
    p.sort((a, b) => _rank(a).compareTo(_rank(b)));
    if (!mounted) return;
    setState(() {
      _packages = p;
      _selected = null;
      for (final x in p) {
        if (x.packageType == PackageType.annual) _selected = x;
      }
      _selected ??= p.isNotEmpty ? p.first : null;
      _loading = false;
    });
  }

  /// Ред: година, завинаги, месец.
  int _rank(Package p) => switch (p.packageType) {
        PackageType.annual => 0,
        PackageType.lifetime => 1,
        PackageType.monthly => 2,
        _ => 3,
      };

  String _label(AppLocalizations l10n, Package p) => switch (p.packageType) {
        PackageType.annual => l10n.proYearly,
        PackageType.lifetime => l10n.proLifetime,
        PackageType.monthly => l10n.proMonthly,
        _ => p.storeProduct.title,
      };

  String _price(AppLocalizations l10n, Package p) {
    final s = p.storeProduct.priceString;
    return switch (p.packageType) {
      PackageType.annual => l10n.proPriceYear(s),
      PackageType.monthly => l10n.proPriceMonth(s),
      _ => l10n.proPriceOnce(s),
    };
  }

  Future<void> _buy() async {
    final p = _selected;
    if (p == null) return;
    setState(() => _buying = true);
    final ok = await _store.buyPackage(p);
    if (!mounted) return;
    setState(() => _buying = false);
    if (ok) {
      AnalyticsService.instance
          .logProPurchased(p.packageType.name, widget.source);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).proThanks)));
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    Widget feature(String emoji, String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: text.bodyLarge)),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.proTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const Text('⭐', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 52)),
          const SizedBox(height: 8),
          Text(l10n.proSubtitle,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),
          feature('♾️', l10n.proFeatureUnlimited),
          feature('🚫', l10n.proFeatureNoAds),
          feature('💙', l10n.proFeatureSupport),
          const SizedBox(height: 20),
          if (_store.isPaidPro)
            Card(
              child: ListTile(
                leading: const Text('✨', style: TextStyle(fontSize: 22)),
                title: Text(l10n.proActiveTitle),
                subtitle: Text(l10n.proThanks),
              ),
            )
          else if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_packages.isEmpty)
            Text(l10n.proUnavailable,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error))
          else ...[
            for (final p in _packages)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PackageTile(
                  title: _label(l10n, p),
                  price: _price(l10n, p),
                  badge: p.packageType == PackageType.annual
                      ? l10n.proBestValue
                      : null,
                  selected: identical(p, _selected),
                  onTap: () => setState(() => _selected = p),
                ),
              ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: _buying || _selected == null ? null : _buy,
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              child: _buying
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l10n.proContinue,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
            Text(l10n.proTerms,
                textAlign: TextAlign.center,
                style: text.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () async {
                await _store.restore();
                if (!context.mounted) return;
                if (_store.isPaidPro) Navigator.of(context).pop();
              },
              child: Text(l10n.restorePurchasesBtn),
            ),
          ),
        ],
      ),
    );
  }
}

class _PackageTile extends StatelessWidget {
  const _PackageTile({
    required this.title,
    required this.price,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String price;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? scheme.primaryContainer.withValues(alpha: 0.6)
          : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? scheme.primary : scheme.outlineVariant,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? scheme.primary : scheme.outline,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    Text(price),
                  ],
                ),
              ),
              if (badge != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(badge!,
                      style: TextStyle(
                          color: scheme.onPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
