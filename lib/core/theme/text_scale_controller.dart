import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TextSizeOption {
  normal('Normal', 1.0),
  large('Large', 1.2),
  extraLarge('Extra large', 1.4);

  const TextSizeOption(this.label, this.scale);

  final String label;
  final double scale;
}

/// Manages the user's preferred app-wide text size multiplier, persisted via
/// [SharedPreferences] and applied on top of the device's system font scale.
class TextScaleController {
  TextScaleController._() {
    load();
  }

  static final TextScaleController instance = TextScaleController._();
  static const String _prefsKey = 'tmds_text_size_option';

  final ValueNotifier<TextSizeOption> option = ValueNotifier<TextSizeOption>(
    TextSizeOption.normal,
  );

  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefsKey);
      if (saved != null) {
        for (final value in TextSizeOption.values) {
          if (value.name == saved) {
            option.value = value;
            break;
          }
        }
      }
    } catch (_) {
      // Keep default Normal scale if SharedPreferences is unavailable.
    }
  }

  Future<void> setOption(TextSizeOption next) async {
    option.value = next;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, next.name);
    } catch (_) {
      // Preference update still applies in memory for this session.
    }
  }
}
