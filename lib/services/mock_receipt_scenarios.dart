import '../models/receipt_image.dart';
import '../models/receipt_processing_failure.dart';
import 'mock_receipt_fixtures.dart';
import 'receipt_processing_service.dart';

/// Deterministic developer/test data, never inferred from image contents.
abstract final class MockReceiptScenarios {
  static final outcomes = <String, ReceiptProcessingOutcome>{
    'supermarket': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.supermarket,
      isMock: true,
    ),
    'restaurant': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.restaurant,
      isMock: true,
    ),
    'missing_number': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.missingReceiptNumber,
      isMock: true,
    ),
    'missing_total': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.missingTotal,
      isMock: true,
    ),
    'missing_merchant': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.missingMerchant,
      isMock: true,
    ),
    'missing_date': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.missingDate,
      isMock: true,
    ),
    'long': ReceiptProcessingOutcome.completed(
      MockReceiptFixtures.longMalaysianReceipt,
      isMock: true,
    ),
    'invalid': const ReceiptProcessingOutcome.failed(
      failure: ReceiptProcessingFailure.invalidResponse,
      isMock: true,
    ),
    'connection': const ReceiptProcessingOutcome.failed(
      failure: ReceiptProcessingFailure.connection,
      isMock: true,
    ),
    'timeout': const ReceiptProcessingOutcome.failed(
      failure: ReceiptProcessingFailure.timeout,
      isMock: true,
    ),
    'authentication': const ReceiptProcessingOutcome.failed(
      failure: ReceiptProcessingFailure.authentication,
      isMock: true,
    ),
  };
}

/// Attempts consume the supplied sequence, repeating the final outcome.
/// Cancellation invalidates the current attempt; no image is read or uploaded.
class SequenceMockReceiptService implements ReceiptProcessingService {
  SequenceMockReceiptService({
    required List<String> scenarios,
    this.duration = MockReceiptProcessingService.defaultDuration,
  }) : scenarios = List.unmodifiable(scenarios) {
    if (scenarios.isEmpty ||
        scenarios.any(
          (key) => !MockReceiptScenarios.outcomes.containsKey(key),
        )) {
      throw ArgumentError('Choose known mock receipt scenarios.');
    }
  }
  final List<String> scenarios;
  final Duration duration;
  int _attempt = 0;

  @override
  ReceiptProcessingOperation start(ReceiptImage image) {
    final index = _attempt < scenarios.length ? _attempt : scenarios.length - 1;
    _attempt++;
    final outcome = MockReceiptScenarios.outcomes[scenarios[index]]!;
    return MockReceiptProcessingService(
      duration: duration,
      receipt: outcome.receipt,
      failure: outcome.failure,
    ).start(image);
  }
}
