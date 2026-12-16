/// Session-only configuration. Never include credentials in diagnostics.
class ServiceSettings {
  const ServiceSettings({this.serviceUrl = '', this.apiToken = ''});

  final String serviceUrl;
  final String apiToken;

  @override
  String toString() => 'ServiceSettings([redacted])';
}

class ServiceSettingsStore {
  ServiceSettings value = const ServiceSettings();

  void clear() => value = const ServiceSettings();
}
