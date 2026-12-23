import 'package:flutter_test/flutter_test.dart';

import 'package:daftar_erp/erp_repository.dart';
import 'package:daftar_erp/models.dart';

void main() {
  group('JournalEntry balance validation', () {
    test('accepts equal debit and credit totals', () {
      final entry = JournalEntry(
        id: 'J-1',
        date: DateTime(2026, 1, 1),
        description: 'Balanced entry',
        lines: const [
          JournalLine(accountCode: '1000', debitCents: 12500, creditCents: 0),
          JournalLine(accountCode: '4000', debitCents: 0, creditCents: 12500),
        ],
      );

      expect(entry.isBalanced, isTrue);
    });

    test('rejects unequal totals and zero-value entries', () {
      final unbalanced = JournalEntry(
        id: 'J-2',
        date: DateTime(2026, 1, 1),
        description: 'Unbalanced entry',
        lines: const [
          JournalLine(accountCode: '1000', debitCents: 12500, creditCents: 0),
          JournalLine(accountCode: '4000', debitCents: 0, creditCents: 10000),
        ],
      );
      final zeroValue = JournalEntry(
        id: 'J-3',
        date: DateTime(2026, 1, 1),
        description: 'Zero entry',
        lines: const [
          JournalLine(accountCode: '1000', debitCents: 0, creditCents: 0),
          JournalLine(accountCode: '4000', debitCents: 0, creditCents: 0),
        ],
      );

      expect(unbalanced.isBalanced, isFalse);
      expect(zeroValue.isBalanced, isFalse);
    });

    test('rejects a line with both debit and credit amounts', () {
      final entry = JournalEntry(
        id: 'J-4',
        date: DateTime(2026, 1, 1),
        description: 'Invalid line',
        lines: const [
          JournalLine(accountCode: '1000', debitCents: 10000, creditCents: 0),
          JournalLine(accountCode: '4000', debitCents: 5000, creditCents: 5000),
        ],
      );

      expect(entry.isBalanced, isFalse);
    });
  });

  group('ErpRepository', () {
    late ErpRepository repository;

    setUp(() async {
      repository = ErpRepository(databasePath: ':memory:');
      await repository.initialize();
    });

    tearDown(() async {
      await repository.close();
    });

    test('seeds a balanced chart and persists a posted entry', () async {
      expect(repository.accounts, hasLength(11));
      expect(repository.entries.every((entry) => entry.isBalanced), isTrue);

      await repository.createJournalEntry(
        JournalEntry(
          id: 'J-TEST-1',
          date: DateTime(2026, 12, 23),
          description: 'Cash sale',
          lines: const [
            JournalLine(accountCode: '1000', debitCents: 50000, creditCents: 0),
            JournalLine(accountCode: '4000', debitCents: 0, creditCents: 50000),
          ],
        ),
      );

      expect(repository.entries.first.id, 'J-TEST-1');
      expect(repository.entries.first.isBalanced, isTrue);
      expect(
        repository.balanceCents(
          repository.accounts.firstWhere((account) => account.code == '1000'),
        ),
        14810000,
      );
    });

    test(
      'rejects unbalanced entries and duplicate document references',
      () async {
        final unbalanced = JournalEntry(
          id: 'J-BAD',
          date: DateTime(2026, 12, 23),
          description: 'Unbalanced',
          lines: const [
            JournalLine(accountCode: '1000', debitCents: 50000, creditCents: 0),
            JournalLine(accountCode: '4000', debitCents: 0, creditCents: 40000),
          ],
        );
        await expectLater(
          repository.createJournalEntry(unbalanced),
          throwsArgumentError,
        );

        final document = BusinessDocument(
          id: 'INV-UNIQUE',
          date: DateTime(2026, 12, 23),
          dueDate: DateTime(2027, 1, 23),
          party: 'Customer',
          amountCents: 10000,
        );
        await repository.createDocument(isSales: true, document: document);
        await expectLater(
          repository.createDocument(isSales: true, document: document),
          throwsStateError,
        );
      },
    );
  });
}
