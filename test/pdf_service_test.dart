import 'package:flutter_test/flutter_test.dart';
import 'package:privacycam/services/pdf_service.dart';

void main() {
  group('calculatePdfRenderSize', () {
    test('renders a normal portrait page at the preferred resolution', () {
      final size = calculatePdfRenderSize(612, 792);

      expect(size.width, 1836);
      expect(size.height, 2376);
    });

    test('keeps narrow PDF pages large enough for on-device detectors', () {
      final size = calculatePdfRenderSize(10000, 50);

      expect(size.width, 6400);
      expect(size.height, 32);
    });

    test('caps extreme pages and lets the scan layer report a warning', () {
      final size = calculatePdfRenderSize(100000, 10);

      expect(size.width, lessThanOrEqualTo(6400));
      expect(size.height, lessThan(32));
    });

    test('rejects invalid page dimensions with a useful error', () {
      expect(
        () => calculatePdfRenderSize(0, 792),
        throwsA(
          isA<PdfFeatureException>().having(
            (error) => error.message,
            'message',
            contains('invalid page size'),
          ),
        ),
      );
    });
  });
}
