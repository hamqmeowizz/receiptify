import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receiptify/models/receipt_image.dart';
import 'package:receiptify/services/receipt_processing_service.dart';
import 'package:receiptify/services/mock_receipt_fixtures.dart';

void main() {
  final image = ReceiptImage(
    file: XFile('unused-original-receipt.png'),
    source: ReceiptImageSource.gallery,
    pixelWidth: 900,
    pixelHeight: 1350,
  );

  testWidgets(
    'Mock completes at three seconds and does not read or alter the image',
    (tester) async {
      final operation = const MockReceiptProcessingService().start(image);
      ProcessingResult? result;
      operation.result.then((value) => result = value.status);
      await tester.pump(const Duration(milliseconds: 2999));
      expect(result, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(result, ProcessingResult.completed);
      operation.cancel();
      await tester.pump();
      expect(result, ProcessingResult.completed);
      expect(image.localPath, 'unused-original-receipt.png');
    },
  );

  testWidgets(
    'Cancellation immediately settles the mock and removes its timer',
    (tester) async {
      final operation = const MockReceiptProcessingService().start(image);
      ProcessingResult? result;
      operation.result.then((value) => result = value.status);
      operation.cancel();
      operation.cancel();
      await tester.pump();
      expect(result, ProcessingResult.cancelled);
      await tester.pump(const Duration(seconds: 10));
      expect(result, ProcessingResult.cancelled);
    },
  );

  testWidgets('The configurable delay belongs only to the mock service', (
    tester,
  ) async {
    final operation = const MockReceiptProcessingService(
      duration: Duration(milliseconds: 40),
    ).start(image);
    ProcessingResult? result;
    operation.result.then((value) => result = value.status);
    await tester.pump(const Duration(milliseconds: 39));
    expect(result, isNull);
    await tester.pump(const Duration(milliseconds: 1));
    expect(result, ProcessingResult.completed);
  });

  testWidgets('A cancelled attempt does not affect an immediate new attempt', (
    tester,
  ) async {
    const service = MockReceiptProcessingService();
    final first = service.start(image);
    first.cancel();
    final retry = service.start(image);
    ProcessingResult? result;
    retry.result.then((value) => result = value.status);
    expect((await first.result).status, ProcessingResult.cancelled);
    await tester.pump(MockReceiptProcessingService.defaultDuration);
    expect(result, ProcessingResult.completed);
  });

  for (final fixture in [
    MockReceiptFixtures.missingReceiptNumber,
    MockReceiptFixtures.missingTotal,
    MockReceiptFixtures.complete,
    MockReceiptFixtures.multipleMissing,
    MockReceiptFixtures.allUnreadable,
  ].indexed) {
    testWidgets(
      'Injectable scenario ${fixture.$1 + 1} returns typed original metadata',
      (tester) async {
        final operation = MockReceiptProcessingService(
          duration: const Duration(milliseconds: 1),
          receipt: fixture.$2,
        ).start(image);
        await tester.pump(const Duration(milliseconds: 1));
        final outcome = await operation.result;
        expect(outcome.status, ProcessingResult.completed);
        expect(outcome.receipt, same(fixture.$2));
        expect(outcome.isMock, isTrue);
      },
    );
  }
}
