import 'dart:async';

import '../models/receipt_image.dart';
import '../models/receipt_data.dart';
import '../models/receipt_processing_failure.dart';
import 'mock_receipt_fixtures.dart';

enum ProcessingResult { completed, cancelled, failed }

class ReceiptProcessingOutcome {
  const ReceiptProcessingOutcome.completed(this.receipt, {this.isMock = false})
    : status = ProcessingResult.completed,
      failure = null;
  const ReceiptProcessingOutcome.cancelled()
    : status = ProcessingResult.cancelled,
      receipt = null,
      failure = null,
      isMock = false;
  const ReceiptProcessingOutcome.failed({
    this.failure = ReceiptProcessingFailure.invalidResponse,
    this.isMock = false,
  }) : status = ProcessingResult.failed,
       receipt = null;

  final ProcessingResult status;
  final ExtractedReceipt? receipt;
  final bool isMock;
  final ReceiptProcessingFailure? failure;
}

/// A future API adapter can implement this contract without inheriting any
/// simulation delay. Cancellation should abort work where supported; the UI
/// also invalidates results from operations that cannot be aborted.
abstract interface class ReceiptProcessingService {
  ReceiptProcessingOperation start(ReceiptImage image);
}

abstract interface class ReceiptProcessingOperation {
  Future<ReceiptProcessingOutcome> get result;
  void cancel();
}

class MockReceiptProcessingService implements ReceiptProcessingService {
  const MockReceiptProcessingService({
    this.duration = defaultDuration,
    this.receipt,
    this.failure,
  });

  static const defaultDuration = Duration(seconds: 3);
  final Duration duration;
  final ExtractedReceipt? receipt;
  final ReceiptProcessingFailure? failure;

  @override
  ReceiptProcessingOperation start(ReceiptImage image) => _MockOperation(
    duration,
    failure == null
        ? ReceiptProcessingOutcome.completed(
            receipt ?? MockReceiptFixtures.missingReceiptNumber,
            isMock: true,
          )
        : ReceiptProcessingOutcome.failed(failure: failure, isMock: true),
  );
}

class _MockOperation implements ReceiptProcessingOperation {
  _MockOperation(Duration duration, ReceiptProcessingOutcome outcome) {
    _timer = Timer(duration, () => _finish(outcome));
  }

  final Completer<ReceiptProcessingOutcome> _completion =
      Completer<ReceiptProcessingOutcome>();
  Timer? _timer;

  @override
  Future<ReceiptProcessingOutcome> get result => _completion.future;

  @override
  void cancel() => _finish(const ReceiptProcessingOutcome.cancelled());

  void _finish(ReceiptProcessingOutcome result) {
    if (_completion.isCompleted) return;
    _timer?.cancel();
    _timer = null;
    _completion.complete(result);
  }
}
