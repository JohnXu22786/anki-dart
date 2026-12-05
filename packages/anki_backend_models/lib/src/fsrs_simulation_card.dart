// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';

import 'card.dart';

/// The immutable card value consumed by FSRS 5.2.0's review simulator.
///
/// IDs use [Int64] so card identity remains exact on JavaScript runtimes.
class FsrsSimulationCard {
  FsrsSimulationCard({
    required this.id,
    required double difficulty,
    required double stability,
    required double lastDate,
    required double due,
    required double interval,
    required this.lapses,
  })  : difficulty = _float32(difficulty),
        stability = _float32(stability),
        lastDate = _float32(lastDate),
        due = _float32(due),
        interval = _float32(interval);

  final Int64 id;
  final double difficulty;
  final double stability;
  final double lastDate;
  final double due;
  final double interval;
  final int lapses;
}

/// Whether Core's FSRS simulator retains this stored card for projection.
bool isIncludedFsrsSimulatorCard(Card card) =>
    card.queue != CardQueue.suspended &&
    card.queue != CardQueue.previewRepeat &&
    card.ctype != CardType.newCard;

/// Projects one stored card using explicit elapsed days and effective memory.
///
/// The effective [memoryState] is caller supplied; this function does not read
/// the card's stored memory state or calculate an SM-2 fallback. Cards in the
/// new, preview-repeat, or suspended queues (and cards of the new type) return
/// null, matching Anki Core's FSRS simulator conversion.
FsrsSimulationCard? convertCardToFsrsSimulationCard({
  required Card card,
  required int daysElapsed,
  required FsrsMemoryState memoryState,
}) {
  if (card.ctype == CardType.newCard) return null;

  final due = card.originalDue != 0 ? card.originalDue : card.due;
  final interval = card.interval.toSigned(32);
  switch (card.queue) {
    case CardQueue.review:
    case CardQueue.dayLearn:
      final relativeDue = (due - daysElapsed).toSigned(32);
      final lastDate = (relativeDue - interval).toSigned(32);
      return FsrsSimulationCard(
        id: card.id,
        difficulty: memoryState.difficulty,
        stability: memoryState.stability,
        lastDate: lastDate < 0 ? lastDate.toDouble() : 0,
        due: relativeDue.toDouble(),
        interval: card.interval.toDouble(),
        lapses: card.lapses,
      );
    case CardQueue.learn:
    case CardQueue.schedBuried:
    case CardQueue.userBuried:
      return FsrsSimulationCard(
        id: card.id,
        difficulty: memoryState.difficulty,
        stability: memoryState.stability,
        lastDate: 0,
        due: 0,
        interval: card.interval.toDouble(),
        lapses: card.lapses,
      );
    case CardQueue.newCard:
    case CardQueue.previewRepeat:
    case CardQueue.suspended:
      return null;
  }
}

/// Creates Core-compatible synthetic new-card inputs for an FSRS simulation.
///
/// The count is the number of non-suspended stored new cards plus
/// [extraDeckSize]. [introducedTodayCount] is supplied by the caller and must
/// be within [newLimit]. IDs are 0, -1, -2, ... and due dates use Core's
/// integer division before conversion to Float32. No cards are emitted when
/// [newLimit] is zero.
List<FsrsSimulationCard> createFsrsSimulatorNewCards({
  required Iterable<Card> cards,
  required int extraDeckSize,
  required int newLimit,
  required int introducedTodayCount,
}) {
  if (extraDeckSize < 0) {
    throw ArgumentError.value(
        extraDeckSize, 'extraDeckSize', 'must be nonnegative');
  }
  if (newLimit < 0) {
    throw ArgumentError.value(newLimit, 'newLimit', 'must be nonnegative');
  }
  if (introducedTodayCount < 0 || introducedTodayCount > newLimit) {
    throw ArgumentError.value(
      introducedTodayCount,
      'introducedTodayCount',
      'must be between zero and newLimit',
    );
  }

  final count = cards
          .where((card) =>
              card.ctype == CardType.newCard &&
              card.queue != CardQueue.suspended)
          .length +
      extraDeckSize;
  if (newLimit == 0) {
    return List<FsrsSimulationCard>.unmodifiable(<FsrsSimulationCard>[]);
  }

  return List<FsrsSimulationCard>.unmodifiable(
    List<FsrsSimulationCard>.generate(
      count,
      (index) => FsrsSimulationCard(
        id: -Int64(index),
        difficulty: double.negativeInfinity,
        stability: 1e-8,
        lastDate: double.negativeInfinity,
        due: ((introducedTodayCount + index) ~/ newLimit).toDouble(),
        interval: double.negativeInfinity,
        lapses: 0,
      ),
      growable: false,
    ),
  );
}

double _float32(double value) => (Float32List(1)..[0] = value)[0];
