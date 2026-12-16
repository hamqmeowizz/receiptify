import 'dart:async';

import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/services/receipt_processing_service.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';
import 'package:receiptify/models/receipt_processing_failure.dart';

class ControlledProcessingService implements ReceiptProcessingService {
  bool ignoreCancellation = false;
  Object? startError;
  final List<ReceiptImage> images = [];
  final List<ControlledProcessingOperation> operations = [];

  @override
  ReceiptProcessingOperation start(ReceiptImage image) {
    images.add(image);
    if (startError case final error?) throw error;
    final operation = ControlledProcessingOperation(ignoreCancellation);
    operations.add(operation);
    return operation;
  }
}

class ControlledProcessingOperation implements ReceiptProcessingOperation {
  ControlledProcessingOperation(this.ignoreCancellation);

  final bool ignoreCancellation;
  final Completer<ReceiptProcessingOutcome> _completion =
      Completer<ReceiptProcessingOutcome>();
  int cancelCalls = 0;

  @override
  Future<ReceiptProcessingOutcome> get result => _completion.future;

  void complete([ProcessingResult result = ProcessingResult.completed]) {
    if (!_completion.isCompleted) {
      _completion.complete(switch (result) {
        ProcessingResult.completed => ReceiptProcessingOutcome.completed(
          MockReceiptFixtures.missingReceiptNumber,
          isMock: true,
        ),
        ProcessingResult.cancelled =>
          const ReceiptProcessingOutcome.cancelled(),
        ProcessingResult.failed => const ReceiptProcessingOutcome.failed(),
      });
    }
  }

  void fail() =>
      _completion.completeError(StateError('Simulated service failure'));

  void completeFailure(ReceiptProcessingFailure failure) {
    if (!_completion.isCompleted) {
      _completion.complete(
        ReceiptProcessingOutcome.failed(failure: failure, isMock: true),
      );
    }
  }

  void completeOutcome(ReceiptProcessingOutcome outcome) {
    if (!_completion.isCompleted) _completion.complete(outcome);
  }

  @override
  void cancel() {
    cancelCalls++;
    if (!ignoreCancellation) complete(ProcessingResult.cancelled);
  }
}
