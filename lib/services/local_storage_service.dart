import 'package:universal_html/html.dart' as html;

class LocalStorageService {
  static void setString(String key, String value) {
    html.window.localStorage[key] = value;
  }

  static String? getString(String key) {
    return html.window.localStorage[key];
  }

  static void setBool(String key, bool value) {
    html.window.localStorage[key] = value.toString();
  }

  static bool? getBool(String key) {
    final val = html.window.localStorage[key];
    if (val == null) return null;
    return val == 'true';
  }

  static void setInt(String key, int value) {
    html.window.localStorage[key] = value.toString();
  }

  static int? getInt(String key) {
    final val = html.window.localStorage[key];
    if (val == null) return null;
    return int.tryParse(val);
  }

  static void setDouble(String key, double value) {
    html.window.localStorage[key] = value.toString();
  }

  static double? getDouble(String key) {
    final val = html.window.localStorage[key];
    if (val == null) return null;
    return double.tryParse(val);
  }

  static void remove(String key) {
    html.window.localStorage.remove(key);
  }

  static void clear() {
    html.window.localStorage.clear();
  }
}
