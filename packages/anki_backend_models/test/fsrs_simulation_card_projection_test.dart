// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

void main() {
  group('FSRS simulator stored-card projection', () {
    test('matches the CardType and CardQueue conversion matrix', () {
      final memory = FsrsMemoryState(stability: 2.5, difficulty: 7.25);
      for (final type in CardType.values) {
        for (final queue in CardQueue.values) {
          final card = Card(
            id: Int64(42),
            ctype: type,
            queue: queue,
            interval: 8,
            lapses: 3,
          );
          final converted = convertCardToFsrsSimulationCard(
            card: card,
            daysElapsed: 5,
            memoryState: memory,
          );
          final expected = type != CardType.newCard &&
              switch (queue) {
                CardQueue.review ||
                CardQueue.dayLearn ||
                CardQueue.learn ||
                CardQueue.schedBuried ||
                CardQueue.userBuried =>
                  true,
                CardQueue.newCard ||
                CardQueue.previewRepeat ||
                CardQueue.suspended =>
                  false,
              };
          expect(
            isIncludedFsrsSimulatorCard(card),
            type != CardType.newCard &&
                queue != CardQueue.suspended &&
                queue != CardQueue.previewRepeat,
            reason: 'inclusion $type / $queue',
          );
          expect(converted != null, expected, reason: '$type / $queue');
        }
      }
      expect(
        convertCardToFsrsSimulationCard(
          card: Card(ctype: CardType.newCard, queue: CardQueue.review),
          daysElapsed: 0,
          memoryState: memory,
        ),
        isNull,
      );
    });

    test('preserves signed 64-bit IDs and projects due dates exactly', () {
      final card = Card(
        id: Int64.parseInt('9007199254740997'),
        ctype: CardType.review,
        queue: CardQueue.review,
        due: 10,
        originalDue: 12,
        interval: 20,
        lapses: 4,
      );
      final projected = convertCardToFsrsSimulationCard(
        card: card,
        daysElapsed: 15,
        memoryState: FsrsMemoryState(stability: 17.5, difficulty: 6.25),
      )!;
      final repeated = convertCardToFsrsSimulationCard(
        card: card,
        daysElapsed: 15,
        memoryState: FsrsMemoryState(stability: 17.5, difficulty: 6.25),
      )!;
      expect(identical(projected, repeated), isFalse);
      expect(repeated.id, projected.id);
      expect(repeated.due, projected.due);
      expect(card.due, 10);
      expect(card.originalDue, 12);
      expect(projected.id.toString(), '9007199254740997');
      expect(projected.due, -3);
      expect(projected.lastDate, -23);
      expect(projected.interval, 20);
      expect(projected.lapses, 4);
      expect(projected.stability, 17.5);
      expect(projected.difficulty, 6.25);

      final currentDue = convertCardToFsrsSimulationCard(
        card: Card(
          ctype: CardType.relearn,
          queue: CardQueue.dayLearn,
          due: 7,
          interval: 3,
        ),
        daysElapsed: 9,
        memoryState: FsrsMemoryState(stability: 1, difficulty: 2),
      )!;
      expect(currentDue.due, -2);
      expect(currentDue.lastDate, -5);

      final roundedDue = convertCardToFsrsSimulationCard(
        card: Card(
          ctype: CardType.review,
          queue: CardQueue.review,
          due: 16777217,
        ),
        daysElapsed: 0,
        memoryState: FsrsMemoryState(stability: 1, difficulty: 2),
      )!;
      expect(roundedDue.due, 16777216);
    });

    test('buried and learning queues use zero dates while retaining memory',
        () {
      for (final queue in [
        CardQueue.learn,
        CardQueue.schedBuried,
        CardQueue.userBuried,
      ]) {
        final projected = convertCardToFsrsSimulationCard(
          card: Card(
            id: Int64(-9007199254740997),
            ctype: CardType.relearn,
            queue: queue,
            due: 99,
            interval: 12,
            lapses: 8,
          ),
          daysElapsed: 10,
          memoryState: FsrsMemoryState(stability: 3, difficulty: 4),
        )!;
        expect(projected.due, 0);
        expect(projected.lastDate, 0);
        expect(projected.id.toString(), '-9007199254740997');
        expect(projected.interval, 12);
        expect(projected.lapses, 8);
      }
    });
  });

  group('FSRS simulator synthetic new cards', () {
    test('uses non-suspended new count, negative IDs, and Core division', () {
      final cards = [
        Card(ctype: CardType.newCard, queue: CardQueue.newCard),
        Card(ctype: CardType.newCard, queue: CardQueue.suspended),
        Card(ctype: CardType.newCard, queue: CardQueue.learn),
        Card(ctype: CardType.review, queue: CardQueue.newCard),
      ];
      final created = createFsrsSimulatorNewCards(
        cards: cards,
        extraDeckSize: 2,
        newLimit: 2,
        introducedTodayCount: 1,
      );
      expect(
          created.map((card) => card.id.toString()), ['0', '-1', '-2', '-3']);
      expect(created.map((card) => card.due), [0, 1, 1, 2]);
      for (final card in created) {
        expect(card.difficulty, double.negativeInfinity);
        expect(card.stability, closeTo(1e-8, 1e-15));
        expect(card.lastDate, double.negativeInfinity);
        expect(card.interval, double.negativeInfinity);
        expect(card.lapses, 0);
      }
      final noNewCards = createFsrsSimulatorNewCards(
        cards: cards,
        extraDeckSize: 5,
        newLimit: 0,
        introducedTodayCount: 0,
      );
      expect(noNewCards, isEmpty);
      expect(() => noNewCards.add(created.first), throwsUnsupportedError);
    });

    test('is pure and rejects negative limits and invalid introduced count',
        () {
      final cards = [Card(ctype: CardType.newCard, queue: CardQueue.newCard)];
      final first = createFsrsSimulatorNewCards(
        cards: cards,
        extraDeckSize: 1,
        newLimit: 3,
        introducedTodayCount: 2,
      );
      final second = createFsrsSimulatorNewCards(
        cards: cards,
        extraDeckSize: 1,
        newLimit: 3,
        introducedTodayCount: 2,
      );
      expect(cards, hasLength(1));
      expect(first[0].due, 0);
      expect(first[1].due, 1);
      expect(second[0].due, 0);
      expect(second[1].due, 1);
      expect(identical(first, second), isFalse);
      expect(() => first.add(first.first), throwsUnsupportedError);
      expect(
        createFsrsSimulatorNewCards(
          cards: cards,
          extraDeckSize: 0,
          newLimit: 2,
          introducedTodayCount: 2,
        ).single.due,
        1,
      );
      expect(
        () => createFsrsSimulatorNewCards(
          cards: cards,
          extraDeckSize: 0,
          newLimit: -1,
          introducedTodayCount: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => createFsrsSimulatorNewCards(
          cards: cards,
          extraDeckSize: 0,
          newLimit: 2,
          introducedTodayCount: 3,
        ),
        throwsArgumentError,
      );
    });
  });
}
