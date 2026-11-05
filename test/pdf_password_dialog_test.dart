import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacycam/domain/pdf_models.dart';
import 'package:privacycam/presentation/screens/pdf_scanning_screen.dart';
import 'package:privacycam/services/pdf_service.dart';
import 'package:privacycam/state/pdf_providers.dart';

class _PasswordPdfService extends PdfService {
  @override
  Future<PdfInspection> inspect(String path, {String? password}) async {
    if (password == null) throw const PdfPasswordRequiredException();
    throw const PdfPasswordIncorrectException();
  }
}

void main() {
  testWidgets('protected PDF asks for a password and explains a wrong one', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pdfServiceProvider.overrideWithValue(_PasswordPdfService()),
        ],
        child: const MaterialApp(
          home: PdfScanningScreen(path: '/private/records.pdf'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Unlock PDF'), findsOneWidget);
    expect(
      find.textContaining('records.pdf is password protected'),
      findsOneWidget,
    );
    expect(find.textContaining('does not save it'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'wrong');
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('did not unlock records.pdf'), findsOneWidget);
  });
}
