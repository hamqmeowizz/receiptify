import 'dart:async';

import '../models/service_settings.dart';

enum ConnectionTestResult {
  success,
  connectionFailure,
  timeout,
  authenticationFailure,
  cancelled,
}

abstract interface class ConnectionTestService {
  // Future live adapters receive an immutable draft, not the saved store.
  // Also replace SettingsScreen's simulated feedback copy when going live.
  ConnectionTestOperation start(ServiceSettings settings);
}

abstract interface class ConnectionTestOperation {
  Future<ConnectionTestResult> get result;
  void cancel();
}

/// No transport, token inspection or logging. A real adapter can replace this
/// contract without inheriting its simulation timer.
class MockConnectionTestService implements ConnectionTestService {
  const MockConnectionTestService({
    this.duration = const Duration(milliseconds: 900),
    this.outcome = ConnectionTestResult.success,
  });

  final Duration duration;
  final ConnectionTestResult outcome;

  @override
  ConnectionTestOperation start(ServiceSettings settings) =>
      _MockConnectionOperation(duration, outcome);
}

class _MockConnectionOperation implements ConnectionTestOperation {
  _MockConnectionOperation(Duration duration, ConnectionTestResult outcome) {
    _timer = Timer(duration, () => _finish(outcome));
  }

  final _completion = Completer<ConnectionTestResult>();
  Timer? _timer;

  @override
  Future<ConnectionTestResult> get result => _completion.future;

  void _finish(ConnectionTestResult result) {
    if (_completion.isCompleted) return;
    _timer?.cancel();
    _timer = null;
    _completion.complete(result);
  }

  @override
  void cancel() => _finish(ConnectionTestResult.cancelled);
}
