import 'dart:async';

import 'package:receiptify/models/service_settings.dart';
import 'package:receiptify/services/connection_test_service.dart';

class ControlledConnectionService implements ConnectionTestService {
  final List<ServiceSettings> calls = [];
  final List<ControlledConnectionOperation> operations = [];
  bool ignoreCancellation = false;
  bool throwOnStart = false;

  @override
  ConnectionTestOperation start(ServiceSettings settings) {
    calls.add(settings);
    if (throwOnStart) throw StateError('Simulated transport startup failure');
    final operation = ControlledConnectionOperation(ignoreCancellation);
    operations.add(operation);
    return operation;
  }
}

class ControlledConnectionOperation implements ConnectionTestOperation {
  ControlledConnectionOperation(this.ignoreCancellation);
  final bool ignoreCancellation;
  final _completion = Completer<ConnectionTestResult>();
  int cancelCalls = 0;

  @override
  Future<ConnectionTestResult> get result => _completion.future;

  void complete(ConnectionTestResult result) {
    if (!_completion.isCompleted) _completion.complete(result);
  }

  @override
  void cancel() {
    cancelCalls++;
    if (!ignoreCancellation) complete(ConnectionTestResult.cancelled);
  }
}
