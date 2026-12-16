import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_practical_t_masendeke/core/formatters.dart';
import 'package:flutter_practical_t_masendeke/core/validators.dart';
import 'package:flutter_practical_t_masendeke/features/identity/image_store.dart';

void main() {
  group('AppFormatters.currency', () {
    test('groups thousands and keeps cents', () {
      expect(AppFormatters.currency(2486.35), r'$2,486.35');
      expect(AppFormatters.currency(1000000), r'$1,000,000.00');
      expect(AppFormatters.currency(0), r'$0.00');
    });

    test('negative amounts get a leading minus', () {
      expect(AppFormatters.currency(-42.5), r'-$42.50');
    });

    test('signedCurrency shows sign for activity rows', () {
      expect(AppFormatters.signedCurrency(120), r'+$120.00');
      expect(AppFormatters.signedCurrency(-12), r'-$12.00');
      expect(AppFormatters.signedCurrency(0), r'$0.00');
    });

    test('maskedLast4 and groupPan never reveal more than needed', () {
      expect(AppFormatters.maskedLast4('4242'), '•••• 4242');
      expect(AppFormatters.groupPan('4242424242424242'), '4242 4242 4242 4242');
    });

    test('date and expiry labels', () {
      expect(AppFormatters.dateLabel(DateTime(2026, 12, 12)), '12 Dec 2026');
      expect(AppFormatters.expiryLabel(9, 2028), '09/28');
    });
  });

  group('OtpValidator', () {
    test('accepts any six-digit code except 000000', () {
      expect(OtpValidator.isAccepted('123456'), isTrue);
      expect(OtpValidator.isAccepted('999999'), isTrue);
      expect(OtpValidator.isAccepted('000001'), isTrue);
    });

    test('rejects 000000, short, empty and non-digit codes', () {
      expect(OtpValidator.isAccepted('000000'), isFalse);
      expect(OtpValidator.isAccepted('12345'), isFalse);
      expect(OtpValidator.isAccepted(''), isFalse);
      expect(OtpValidator.isAccepted('12a456'), isFalse);
      expect(OtpValidator.validate('000000'), contains('incorrect'));
    });
  });

  group('DocumentFileValidator', () {
    test('accepts jpg/png/pdf up to 5 MB', () {
      expect(
        DocumentFileValidator.validate(fileName: 'id.jpg', sizeBytes: 1024),
        isNull,
      );
      expect(
        DocumentFileValidator.validate(
          fileName: 'scan.PDF',
          sizeBytes: 5 * 1024 * 1024,
        ),
        isNull,
      );
    });

    test('rejects wrong types, oversize and empty files', () {
      expect(
        DocumentFileValidator.validate(fileName: 'notes.txt', sizeBytes: 10),
        contains('JPG'),
      );
      expect(
        DocumentFileValidator.validate(
          fileName: 'id.png',
          sizeBytes: 5 * 1024 * 1024 + 1,
        ),
        contains('5 MB'),
      );
      expect(
        DocumentFileValidator.validate(fileName: 'id.png', sizeBytes: 0),
        contains('empty'),
      );
    });

    test('extensionOf handles paths', () {
      expect(DocumentFileValidator.extensionOf('/tmp/a/b/photo.JPEG'), 'jpeg');
      expect(DocumentFileValidator.extensionOf('noext'), '');
    });
  });

  group('InMemoryImageStore (encryption staging)', () {
    test('stages and deletes encrypted copies', () async {
      final store = InMemoryImageStore();
      final id = await store.stageBytes([1, 2, 3, 4, 5]);
      expect(store.stagedCount, 1);
      expect(store.contains(id), isTrue);
      await store.deleteStaged(id);
      expect(store.stagedCount, 0);
      expect(store.contains(id), isFalse);
      expect(store.deleteCount, 1);
    });
  });
}
