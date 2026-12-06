/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/deck_config.pbenum.dart';

Set<int> disabledNewSortOrderValues(int gatherPriority) {
  if (gatherPriority ==
      DeckConfig_Config_NewCardGatherPriority
          .NEW_CARD_GATHER_PRIORITY_RANDOM_NOTES
          .value) {
    return {
      DeckConfig_Config_NewCardSortOrder
          .NEW_CARD_SORT_ORDER_TEMPLATE_THEN_RANDOM
          .value,
      DeckConfig_Config_NewCardSortOrder
          .NEW_CARD_SORT_ORDER_RANDOM_NOTE_THEN_TEMPLATE
          .value,
    };
  }
  if (gatherPriority ==
      DeckConfig_Config_NewCardGatherPriority
          .NEW_CARD_GATHER_PRIORITY_RANDOM_CARDS
          .value) {
    return {
      DeckConfig_Config_NewCardSortOrder
          .NEW_CARD_SORT_ORDER_TEMPLATE_THEN_RANDOM
          .value,
      DeckConfig_Config_NewCardSortOrder
          .NEW_CARD_SORT_ORDER_RANDOM_NOTE_THEN_TEMPLATE
          .value,
      DeckConfig_Config_NewCardSortOrder.NEW_CARD_SORT_ORDER_RANDOM_CARD.value,
    };
  }
  return const {};
}

int projectNewCardSortOrder(int gatherPriority, int sortOrder) {
  final disabled = disabledNewSortOrderValues(gatherPriority);
  final known = DeckConfig_Config_NewCardSortOrder.valueOf(sortOrder) != null;
  if (!known || disabled.contains(sortOrder)) {
    return DeckConfig_Config_NewCardSortOrder
        .NEW_CARD_SORT_ORDER_TEMPLATE
        .value;
  }
  return sortOrder;
}

bool isReviewOrderAvailable(int reviewOrder, {required bool fsrs}) {
  final order = DeckConfig_Config_ReviewCardOrder.valueOf(reviewOrder);
  if (order == null) return false;
  return fsrs ||
      (order !=
              DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING &&
          order !=
              DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING);
}
