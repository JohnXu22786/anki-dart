// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:anki_app/deck_options_display_order.dart';
import 'package:anki_backend_protocol/anki/deck_config.pbenum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('new card sort order projection', () {
    test('disables equivalent and inapplicable choices by gather priority', () {
      expect(
        disabledNewSortOrderValues(
          DeckConfig_Config_NewCardGatherPriority
              .NEW_CARD_GATHER_PRIORITY_RANDOM_NOTES
              .value,
        ),
        {
          DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_TEMPLATE_THEN_RANDOM
              .value,
          DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_RANDOM_NOTE_THEN_TEMPLATE
              .value,
        },
      );
      expect(
        disabledNewSortOrderValues(
          DeckConfig_Config_NewCardGatherPriority
              .NEW_CARD_GATHER_PRIORITY_RANDOM_CARDS
              .value,
        ),
        {
          DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_TEMPLATE_THEN_RANDOM
              .value,
          DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_RANDOM_NOTE_THEN_TEMPLATE
              .value,
          DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_RANDOM_CARD
              .value,
        },
      );
      expect(
        disabledNewSortOrderValues(
          DeckConfig_Config_NewCardGatherPriority
              .NEW_CARD_GATHER_PRIORITY_DECK
              .value,
        ),
        isEmpty,
      );
    });

    test('projects a newly disabled or unknown selection to Core default', () {
      final randomNotes = DeckConfig_Config_NewCardGatherPriority
          .NEW_CARD_GATHER_PRIORITY_RANDOM_NOTES
          .value;
      final templateThenRandom = DeckConfig_Config_NewCardSortOrder
          .NEW_CARD_SORT_ORDER_TEMPLATE_THEN_RANDOM
          .value;
      final template =
          DeckConfig_Config_NewCardSortOrder.NEW_CARD_SORT_ORDER_TEMPLATE.value;
      expect(
        projectNewCardSortOrder(randomNotes, templateThenRandom),
        template,
      );
      expect(projectNewCardSortOrder(0, 100), template);
      expect(projectNewCardSortOrder(0, 3), 3);
    });
  });

  test(
    'review order availability follows FSRS without projecting the draft',
    () {
      final ease = DeckConfig_Config_ReviewCardOrder
          .REVIEW_CARD_ORDER_EASE_ASCENDING
          .value;
      final retrievability = DeckConfig_Config_ReviewCardOrder
          .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING
          .value;
      expect(isReviewOrderAvailable(ease, fsrs: false), isTrue);
      expect(isReviewOrderAvailable(ease, fsrs: true), isTrue);
      expect(isReviewOrderAvailable(retrievability, fsrs: false), isFalse);
      expect(isReviewOrderAvailable(retrievability, fsrs: true), isTrue);
    },
  );
}
