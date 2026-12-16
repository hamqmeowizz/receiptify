abstract final class ServiceSettingsValidation {
  static String? urlError(String input) {
    final value = input.trim();
    if (value.isEmpty) return 'Enter a service URL.';
    try {
      final uri = Uri.tryParse(value);
      if (uri == null ||
          !['http', 'https'].contains(uri.scheme) ||
          !uri.hasAuthority ||
          uri.host.isEmpty ||
          RegExp(r'\s').hasMatch(value)) {
        return 'Use a full http:// or https:// service URL.';
      }
      if (uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) {
        return 'Use a base URL without credentials, queries or fragments.';
      }
      if (uri.port < 1 ||
          uri.port > 65535 ||
          uri.host.contains('..') ||
          uri.host.startsWith('.')) {
        return 'Check the server address and port.';
      }
      return null;
    } on FormatException {
      return 'Check the server address and port.';
    }
  }

  static String? tokenError(String input) =>
      input.trim().isEmpty ? 'Enter a dummy API token.' : null;
}
