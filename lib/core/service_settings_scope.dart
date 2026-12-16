import 'package:flutter/widgets.dart';

import '../models/service_settings.dart';
import '../services/connection_test_service.dart';

/// Small application-session dependency holder, shared across Navigator routes.
class ServiceSettingsScope extends InheritedWidget {
  const ServiceSettingsScope({
    super.key,
    required this.store,
    required this.connectionTestService,
    required super.child,
  });

  final ServiceSettingsStore store;
  final ConnectionTestService connectionTestService;

  static ServiceSettingsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ServiceSettingsScope>();

  @override
  bool updateShouldNotify(ServiceSettingsScope oldWidget) =>
      store != oldWidget.store ||
      connectionTestService != oldWidget.connectionTestService;
}
