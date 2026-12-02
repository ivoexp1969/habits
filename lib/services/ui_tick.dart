import 'package:flutter/foundation.dart';

/// Bumping this asks the three main screens (Home / Calendar / Stats) to reload
/// their data. Used after a debug-clock change on the diagnostics screen. Normal
/// cloud-driven updates do NOT go through here — they arrive live via
/// SyncController's month / habit / profile streams.
final ValueNotifier<int> screenReloadTick = ValueNotifier<int>(0);
