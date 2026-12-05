// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/notes.pbenum.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as proto;
import 'package:anki_backend_protocol/anki/deck_config.pbenum.dart' as deck;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as proto;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:fixnum/fixnum.dart';

void main() {
  final legacyEvaluation = evaluateFsrsParametersLegacy(
    [
      const FsrsTrainingItem(
        reviews: [
          FsrsTrainingReview(rating: 3, deltaT: 0),
          FsrsTrainingReview(rating: 3, deltaT: 7),
        ],
      ),
    ],
    initializeFsrsTrainingModelParameters(freezeShortTermStability: false),
  );
  if (!legacyEvaluation.logLoss.isFinite ||
      !legacyEvaluation.rmseBins.isFinite) {
    throw StateError('legacy FSRS evaluation smoke failed');
  }

  final filteredTrainingItems = filterFsrsTrainingItemsByMaxSequenceLength([
    WeightedFsrsTrainingItem(
      item: FsrsTrainingItem(
        reviews: [const FsrsTrainingReview(rating: 3, deltaT: 1)],
      ),
      weight: 0.5,
    ),
    WeightedFsrsTrainingItem(
      item: FsrsTrainingItem(
        reviews: [
          const FsrsTrainingReview(rating: 3, deltaT: 1),
          const FsrsTrainingReview(rating: 3, deltaT: 2),
        ],
      ),
      weight: 1.0,
    ),
  ], maxSequenceLength: 1);
  if (filteredTrainingItems.length != 1 ||
      filteredTrainingItems.single.weight != 0.5) {
    throw StateError('FSRS training sequence filtering differs on JavaScript');
  }

  final adam = stepFsrsAdam([1], [2], learningRate: 0.1);
  if (adam.state.time != 1 || (adam.parameters.single - 0.9).abs() > 1e-6) {
    throw StateError('FSRS Adam update differs on JavaScript');
  }

  final composedUpdate = updateFsrsTrainingParameters(
    List<double>.filled(21, 0.5),
    List<double>.filled(21, 1.0),
    learningRate: 0.1,
    freezeInitialStability: true,
    freezeShortTermStability: false,
    numRelearningSteps: 0,
  );
  if (composedUpdate.state.time != 1 ||
      composedUpdate.parameters.length != 21 ||
      composedUpdate.state.firstMoment.take(4).any((value) => value != 0)) {
    throw StateError('FSRS training parameter update differs on JavaScript');
  }

  final scheduledUpdate = updateFsrsTrainingParametersForScheduledBatch(
    FsrsCosineAnnealingLr(tMax: 4, initialLearningRate: 0.03),
    List<double>.filled(21, 0.5),
    List<double>.filled(21, 1.0),
    freezeInitialStability: false,
    freezeShortTermStability: false,
    numRelearningSteps: 0,
  );
  if (scheduledUpdate.learningRate != 0.03 ||
      scheduledUpdate.schedulerStepCount != 0 ||
      scheduledUpdate.state.time != 1 ||
      scheduledUpdate.parameters.length != 21) {
    throw StateError('Scheduled FSRS training update differs on JavaScript');
  }

  if (calculateFsrsTrainingIterationCount(
        itemsTotal: 8,
        batchSize: 4,
        epochTotal: 2,
      ) !=
      6) {
    throw StateError('FSRS training iteration count differs on JavaScript');
  }

  final defaultFsrsParameters = List<double>.generate(
    21,
    (index) => index.toDouble(),
  );
  final selectionInitializedParameters = List<double>.generate(
    21,
    (index) => 100 + index.toDouble(),
  );
  final trainingParameterSelection = selectFsrsTrainingParameters(
    trainingItemCount: 64,
    initializationItemCount: 64,
    defaultParameters: defaultFsrsParameters,
    initializedParameters: selectionInitializedParameters,
  );
  if (trainingParameterSelection.source !=
          FsrsTrainingParameterSource.initialized ||
      trainingParameterSelection.parameters?.join(',') !=
          selectionInitializedParameters.join(',')) {
    throw StateError('FSRS training parameter selection differs on JavaScript');
  }

  final batchShuffle = FsrsTrainingBatchShuffle(BigInt.zero);
  if (batchShuffle.nextPermutation(5).join(',') != '1,0,2,3,4' ||
      batchShuffle.nextPermutation(5).join(',') != '0,1,2,4,3') {
    throw StateError('FSRS training batch shuffle differs on JavaScript');
  }

  final firstTrainingBatch = FsrsTrainingBatch(
    timeHistories: const [],
    ratingHistories: const [],
    deltaTs: [10],
    labels: const [1],
    weights: const [1],
  );
  final secondTrainingBatch = FsrsTrainingBatch(
    timeHistories: const [],
    ratingHistories: const [],
    deltaTs: [20],
    labels: const [1],
    weights: const [1],
  );
  final batchIterator = FsrsTrainingBatchIterator(
    batches: [firstTrainingBatch, secondTrainingBatch],
    indices: [1, 0],
  );
  if (batchIterator.progress.itemsProcessed != 0 ||
      batchIterator.progress.itemsTotal != 2 ||
      batchIterator.progress.isComplete ||
      !identical(batchIterator.nextBatch(), secondTrainingBatch) ||
      batchIterator.progress.itemsProcessed != 1 ||
      !identical(batchIterator.nextBatch(), firstTrainingBatch) ||
      !batchIterator.progress.isComplete ||
      batchIterator.nextBatch() != null) {
    throw StateError('FSRS training batch iteration differs on JavaScript');
  }

  final batchLoader = FsrsTrainingBatchLoader(
    [firstTrainingBatch, secondTrainingBatch],
    BigInt.zero,
  );
  final firstLoadedIterator = batchLoader.iterator();
  final secondLoadedIterator = batchLoader.iterator();
  if (!identical(firstLoadedIterator.nextBatch(), secondTrainingBatch) ||
      !identical(firstLoadedIterator.nextBatch(), firstTrainingBatch) ||
      firstLoadedIterator.nextBatch() != null ||
      !identical(secondLoadedIterator.nextBatch(), firstTrainingBatch) ||
      !identical(secondLoadedIterator.nextBatch(), secondTrainingBatch) ||
      secondLoadedIterator.nextBatch() != null) {
    throw StateError('FSRS training batch loader differs on JavaScript');
  }

  final trainingProgress = FsrsTrainingProgress(
    splits: [
      FsrsTrainingSplitProgress(
        epoch: 1,
        epochTotal: 2,
        itemsProcessed: 1,
        itemsTotal: 4,
      ),
      FsrsTrainingSplitProgress(
        epoch: 2,
        epochTotal: 3,
        itemsProcessed: 2,
        itemsTotal: 5,
      ),
    ],
    finished: false,
  );
  final updatedTrainingProgress = updateFsrsTrainingProgressSplit(
    progress: trainingProgress,
    splitIndex: 1,
    epoch: 3,
    epochTotal: 4,
    itemsProcessed: 3,
    itemsTotal: 6,
  );
  if (updatedTrainingProgress.current != 16 ||
      updatedTrainingProgress.total != 32 ||
      updatedTrainingProgress.splits.first != trainingProgress.splits.first ||
      updatedTrainingProgress.finished) {
    throw StateError('FSRS training progress update differs on JavaScript');
  }

  final initializedFsrsParameters = initializeFsrsTrainingModelParameters(
    initialStability: const [0.5, 1.5, 2.5, 3.5],
    freezeShortTermStability: true,
  );
  final fsrsDefaults = Float32List.fromList([6.4133, 0.1542]);
  if (initializedFsrsParameters.length != 21 ||
      initializedFsrsParameters[0] != 0.5 ||
      initializedFsrsParameters[4] != fsrsDefaults[0] ||
      initializedFsrsParameters[17] != 0 ||
      initializedFsrsParameters[20] != fsrsDefaults[1]) {
    throw StateError(
        'FSRS training model initialization differs on JavaScript');
  }

  final predictionBatch = FsrsTrainingBatch(
    timeHistories: const [
      [0],
    ],
    ratingHistories: const [
      [3],
    ],
    deltaTs: const [5],
    labels: const [1],
    weights: const [1],
  );
  final prediction = predictFsrsTrainingBatchRetrievability(
    predictionBatch,
    initializeFsrsTrainingModelParameters(freezeShortTermStability: false),
  );
  if (prediction.length != 1 ||
      (prediction.single - 0.8388614058494568).abs() > 1e-7) {
    throw StateError('FSRS training prediction differs on JavaScript');
  }

  final maskedGradients = maskFsrsParameterGradients(
    List<double>.generate(21, (index) => index.toDouble()),
    freezeInitialStability: true,
    freezeShortTermStability: true,
  );
  if (maskedGradients.take(4).any((value) => value != 0.0) ||
      maskedGradients[4] != 4.0 ||
      maskedGradients[16] != 16.0 ||
      maskedGradients.skip(17).take(3).any((value) => value != 0.0) ||
      maskedGradients[20] != 20.0) {
    throw StateError('FSRS gradient masking differs on JavaScript');
  }
  final fsrsTrainingData = prepareFsrsTrainingData(
    const [
      FsrsTrainingItem(
        reviews: [
          FsrsTrainingReview(rating: 3, deltaT: 0),
          FsrsTrainingReview(rating: 4, deltaT: 5),
        ],
      ),
      FsrsTrainingItem(
        reviews: [
          FsrsTrainingReview(rating: 4, deltaT: 0),
          FsrsTrainingReview(rating: 3, deltaT: 5),
          FsrsTrainingReview(rating: 2, deltaT: 1),
        ],
      ),
    ],
    filterOutliers: false,
  );
  if (fsrsTrainingData.initializationItems.length != 1 ||
      fsrsTrainingData.trainingItems.length != 1) {
    throw StateError('FSRS training dataset preparation differs on JavaScript');
  }
  final smokeItems = [
    ...fsrsTrainingData.trainingItems,
    for (var index = 0; index < 3; index++) const FsrsTrainingItem(reviews: []),
  ];
  final weightedTrainingItems = weightFsrsTrainingItemsByRecency(smokeItems);
  const expectedWeights = [
    0.25,
    0.2777777910232544,
    0.472222238779068,
    1.0,
  ];
  if (weightedTrainingItems.length != expectedWeights.length ||
      weightedTrainingItems.asMap().entries.any(
            (entry) =>
                entry.value.item != smokeItems[entry.key] ||
                entry.value.weight != expectedWeights[entry.key],
          )) {
    throw StateError('FSRS recency weighting differs on JavaScript');
  }
  final sortedTrainingItems = sortFsrsTrainingItemsByReviewLength([
    weightedTrainingItems[2],
    weightedTrainingItems[0],
    weightedTrainingItems[3],
  ]);
  if (sortedTrainingItems[0] != weightedTrainingItems[2] ||
      sortedTrainingItems[1] != weightedTrainingItems[3] ||
      sortedTrainingItems[2] != weightedTrainingItems[0]) {
    throw StateError('FSRS training length sorting differs on JavaScript');
  }
  final sortedTrainingBatches = sortAndChunkFsrsTrainingItemsByReviewLength(
    [
      weightedTrainingItems[0],
      weightedTrainingItems[2],
      weightedTrainingItems[3]
    ],
    batchSize: 2,
  );
  if (sortedTrainingBatches.length != 2 ||
      sortedTrainingBatches[0].length != 2 ||
      sortedTrainingBatches[0][0] != weightedTrainingItems[2] ||
      sortedTrainingBatches[0][1] != weightedTrainingItems[3] ||
      sortedTrainingBatches[1].single != weightedTrainingItems[0]) {
    throw StateError('FSRS training batch chunking differs on JavaScript');
  }
  final packedBatch = packFsrsTrainingBatch([
    WeightedFsrsTrainingItem(
      item: const FsrsTrainingItem(
        reviews: [
          FsrsTrainingReview(rating: 4, deltaT: 0),
          FsrsTrainingReview(rating: 3, deltaT: 16777219),
          FsrsTrainingReview(rating: 1, deltaT: 16777217),
        ],
      ),
      weight: 0.3,
    ),
    const WeightedFsrsTrainingItem(
      item: FsrsTrainingItem(
        reviews: [
          FsrsTrainingReview(rating: 2, deltaT: 0),
          FsrsTrainingReview(rating: 4, deltaT: 2),
          FsrsTrainingReview(rating: 2, deltaT: 3),
        ],
      ),
      weight: 1,
    ),
  ]);
  final packingFailures = <String>[
    if (packedBatch.timeHistories.length != 2) 'row count',
    if (packedBatch.timeHistories[0][0] != 0) 'time row 0 item 0',
    if (packedBatch.timeHistories[0][1] != 0) 'time row 0 item 1',
    if (packedBatch.timeHistories[1][0] != 16777220) 'time row 1 item 0',
    if (packedBatch.timeHistories[1][1] != 2) 'time row 1 item 1',
    if (packedBatch.ratingHistories[0][0] != 4) 'rating row 0 item 0',
    if (packedBatch.ratingHistories[1][1] != 4) 'rating row 1 item 1',
    if (packedBatch.deltaTs[0] != 16777216) 'current delta',
    if (packedBatch.labels[0] != 0 || packedBatch.labels[1] != 1) 'labels',
    if ((packedBatch.weights[0] - 0.3).abs() > 0.0000001) 'weight',
  ];
  if (packingFailures.isNotEmpty) {
    throw StateError('FSRS training batch packing differs: $packingFailures');
  }

  final averageRecall = calculateAverageFsrsRecall([
    const FsrsTrainingItem(
      reviews: [FsrsTrainingReview(rating: 1, deltaT: 0)],
    ),
    const FsrsTrainingItem(
      reviews: [FsrsTrainingReview(rating: 2, deltaT: 0)],
    ),
    const FsrsTrainingItem(
      reviews: [FsrsTrainingReview(rating: 4, deltaT: 0)],
    ),
  ]);
  if (averageRecall != 0.6666666865348816) {
    throw StateError('FSRS average recall differs on JavaScript');
  }

  final weightedBce = calculateFsrsBinaryCrossEntropy(
    const [0.25, 0.75, 0.4],
    const [1.0, 0.0, 1.0],
    const [0.5, 2.0, 1.25],
    reduction: FsrsBceReduction.auto,
  );
  if (weightedBce != 1.2296264171600342) {
    throw StateError(
        'FSRS weighted binary cross entropy differs on JavaScript');
  }

  final trainingObjective = calculateFsrsTrainingBatchObjective(
    const [0.25, 0.75, 0.4],
    const [1.0, 0.0, 1.0],
    const [0.5, 2.0, 1.25],
    const [2.0],
    const [0.0],
    const [1.0],
    batchSize: 2,
    totalSize: 10,
    gamma: 0.5,
  );
  if (trainingObjective != 5.011099338531494) {
    throw StateError('FSRS training batch objective differs on JavaScript');
  }

  final initializedStabilities = initializeFsrsStabilityParameters(
    const [
      FsrsTrainingItem(reviews: [
        FsrsTrainingReview(rating: 1, deltaT: 0),
        FsrsTrainingReview(rating: 2, deltaT: 1),
      ]),
      FsrsTrainingItem(reviews: [
        FsrsTrainingReview(rating: 2, deltaT: 0),
        FsrsTrainingReview(rating: 1, deltaT: 2),
      ]),
    ],
    averageRecall: 0.5,
  );
  if (initializedStabilities.stabilities.length != 4 ||
      initializedStabilities.stabilities[0] >
          initializedStabilities.stabilities[1] ||
      initializedStabilities.ratingCounts[1] != 1 ||
      initializedStabilities.ratingCounts[2] != 1) {
    throw StateError('FSRS stability initialization differs on JavaScript');
  }
  final optimizedParameters = postProcessOptimizedFsrsParameters(
    [0.5, 1.5, 2.5, 8.5, ...List<double>.filled(17, 1.25)],
    const {1: 8, 2: 7, 3: 6, 4: 5},
  );
  if (optimizedParameters.length != 21 ||
      optimizedParameters[0] != 0.5 ||
      optimizedParameters[3] != 8.5 ||
      optimizedParameters[4] != 1.25) {
    throw StateError(
        'FSRS optimized stability post-processing differs on JavaScript');
  }

  final timeSeriesFolds = splitFsrsTrainingItemsByTimeSeries(
    smokeItems,
    nSplits: 1,
  );
  if (timeSeriesFolds.length != 1 ||
      timeSeriesFolds.single.trainingItems.length != 2 ||
      timeSeriesFolds.single.validationItems.length != 2 ||
      timeSeriesFolds.single.validationItems.first != smokeItems[2]) {
    throw StateError('FSRS time-series splitting differs on JavaScript');
  }

  if (fuzzLearningIntervalSecs(1200, BigInt.from(58205158)) != 1473) {
    throw StateError('seeded Learning fuzz differs on JavaScript');
  }
  final previewStates = FilteredPreviewState.current(scheduledSecs: 0)
      .nextStates(againDelaySecs: 30, hardDelaySecs: 0, goodDelaySecs: 90);
  if (previewStates.current.finished ||
      previewStates.again.scheduledSecs != 30 ||
      previewStates.hard.finished != true ||
      previewStates.good.finished ||
      previewStates.easy.finished != true) {
    throw StateError('filtered preview transitions differ on JavaScript');
  }

  final filteredPreviewCard = Card(
    id: Int64(10),
    deckId: Int64(20),
    ctype: CardType.learn,
    queue: CardQueue.previewRepeat,
    due: 1700000000,
    originalDeckId: Int64(30),
  );
  final filteredPreviewAnswer = scheduler.CardAnswer(
    cardId: filteredPreviewCard.id,
    currentState: scheduler.SchedulingState(
      filtered: scheduler.SchedulingState_Filtered(
        preview: scheduler.SchedulingState_Preview(
          scheduledSecs: 30,
          finished: false,
        ),
      ),
    ),
    newState: scheduler.SchedulingState(
      filtered: scheduler.SchedulingState_Filtered(
        preview: scheduler.SchedulingState_Preview(
          scheduledSecs: 0,
          finished: true,
        ),
      ),
    )..customData = '',
    rating: scheduler.CardAnswer_Rating.EASY,
  );
  final restoredPreviewCard = applyFilteredPreviewCardAnswerState(
    card: filteredPreviewCard,
    answer: filteredPreviewAnswer,
  );
  if (restoredPreviewCard.deckId != Int64(30) ||
      restoredPreviewCard.originalDeckId != Int64.ZERO ||
      restoredPreviewCard.queue != CardQueue.learn ||
      restoredPreviewCard.customData != '') {
    throw StateError('filtered Preview Card application differs on JavaScript');
  }

  final loadBalancerDay = LoadBalancerDay()
    ..add(CardId.parseInt('9223372036854775807'),
        NoteId.parseInt('9007199254740993'));
  if (!loadBalancerDay.hasSibling(NoteId.parseInt('9007199254740993'))) {
    throw StateError('load-balancer day state differs on JavaScript');
  }
  loadBalancerDay.remove(CardId.parseInt('9223372036854775807'));
  if (loadBalancerDay.hasSibling(NoteId.parseInt('9007199254740993'))) {
    throw StateError('load-balancer day removal differs on JavaScript');
  }
  if (intervalToWeekday(1, TimestampSecs(0)) !=
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true).toLocal().weekday -
          1) {
    throw StateError('interval weekday projection differs on JavaScript');
  }

  final easyDays = parseEasyDaysPercentages(
    const [1.0, 0.0, 0.5, 1.0, 1.0, 1.0, 1.0],
  );
  final easyModifiers = calculateEasyDaysModifiers(
    easyDays,
    const [0, 1, 2],
    const [0, 2, 3],
  );
  if (easyModifiers.length != 3 ||
      easyModifiers[0] != 1.0 ||
      easyModifiers[1] != 0.00009999999747378752) {
    throw StateError('easy-day load modifiers differ on JavaScript');
  }
  final intervalWeight = calculateIntervalLoadWeight(
    const IntervalLoadCandidate(targetInterval: 10, reviewCount: 5),
  );
  if ((intervalWeight - 0.000031420597224496305).abs() > 1e-12) {
    throw StateError('interval load weight differs on JavaScript');
  }
  final weightedInterval = selectWeightedInterval(
    const [
      IntervalLoadCandidate(targetInterval: 10, reviewCount: 0),
      IntervalLoadCandidate(targetInterval: 20, reviewCount: 0),
    ],
    BigInt.parse('8000000000000000', radix: 16),
  );
  if (weightedInterval != 20) {
    throw StateError('seeded weighted selection differs on JavaScript');
  }
  final history = List<List<LoadBalancerHistoryCard>>.generate(99, (_) => []);
  for (var day = 4; day <= 6; day++) {
    for (var card = 0; card < 10; card++) {
      history[day].add((
        CardId(day * 100 + card),
        NoteId(day * 100 + card),
        DeckId(7),
      ));
    }
  }
  final loadBalancerCache = LoadBalancerCache.fromHistory(
    cardsByDay: history,
    deckConfigByDeck: {DeckId(7): DeckConfigId(1)},
    configs: {DeckConfigId(1): DeckConfig.defaults()},
  );
  int? chooseLoadBalancedInterval() => findLoadBalancedInterval(
        daysByPreset: loadBalancerCache.daysByPreset,
        easyDaysByPreset: loadBalancerCache.easyDaysByPreset,
        nextDayAt: TimestampSecs(0),
        deckConfigId: Int64(1),
        noteId: null,
        interval: 5,
        minimum: 1,
        maximum: 20,
        fuzzSeed: BigInt.zero,
      );
  if (chooseLoadBalancedInterval() != 5 || chooseLoadBalancedInterval() != 5) {
    throw StateError('seeded load-balancer interval differs on JavaScript');
  }
  final card = Card(id: Int64(1));
  final note = Note(id: Int64(2));
  if (card.id.toInt() + note.id.toInt() != 3) {
    throw StateError('model package JS smoke compilation failed');
  }
  final answer = scheduler.CardAnswer(
    cardId: Int64.parseInt('9007199254740997'),
    currentState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        learning: scheduler.SchedulingState_Learning(scheduledSecs: 3599),
      ),
    ),
    newState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        review: scheduler.SchedulingState_Review(
          scheduledDays: 2,
          easeFactor: 2.5,
        ),
      ),
    ),
    rating: scheduler.CardAnswer_Rating.GOOD,
    answeredAtMillis: Int64.parseInt('9007199254740999'),
    millisecondsTaken: 45000,
  );
  final newAnswer = scheduler.CardAnswer(
    cardId: Int64(1),
    newState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        new_1: scheduler.SchedulingState_New(position: 17),
      ),
    )..customData = '',
    rating: scheduler.CardAnswer_Rating.EASY,
  );
  final appliedNewCard = applyNewCardAnswerState(
    card: Card(id: Int64(1), reps: 4, originalPosition: 3),
    answer: newAnswer,
    desiredRetention: 0.9,
  );
  if (appliedNewCard.ctype != CardType.newCard ||
      appliedNewCard.queue != CardQueue.newCard ||
      appliedNewCard.due != 17 ||
      appliedNewCard.reps != 5 ||
      appliedNewCard.originalPosition != null ||
      appliedNewCard.customData != '' ||
      appliedNewCard.desiredRetention == null ||
      (appliedNewCard.desiredRetention! - 0.9).abs() > 0.000001) {
    throw StateError('Normal/New CardAnswer application differs on JavaScript');
  }

  final learningAnswer = scheduler.CardAnswer(
    cardId: Int64(1),
    currentState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        new_1: scheduler.SchedulingState_New(position: 8),
      ),
    ),
    newState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        learning: scheduler.SchedulingState_Learning(
          remainingSteps: 2,
          memoryState: proto.FsrsMemoryState(stability: 3.5, difficulty: 4.5),
        ),
      ),
    )..customData = 'learning',
    rating: scheduler.CardAnswer_Rating.GOOD,
  );
  final appliedLearningCard = applyLearningCardAnswerState(
    card: Card(id: Int64(1), reps: 2),
    answer: learningAnswer,
    queue: CardQueue.learn,
    due: 1700000000,
    desiredRetention: null,
  );
  if (appliedLearningCard.ctype != CardType.learn ||
      appliedLearningCard.queue != CardQueue.learn ||
      appliedLearningCard.due != 1700000000 ||
      appliedLearningCard.remainingSteps != 2 ||
      appliedLearningCard.originalPosition != 8 ||
      appliedLearningCard.memoryState?.stability != 3.5 ||
      appliedLearningCard.customData != 'learning' ||
      appliedLearningCard.reps != 3) {
    throw StateError(
        'Normal/Learning CardAnswer application differs on JavaScript');
  }

  final reviewAnswer = scheduler.CardAnswer(
    cardId: Int64(1),
    currentState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        new_1: scheduler.SchedulingState_New(position: 8),
      ),
    ),
    newState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        review: scheduler.SchedulingState_Review(
          scheduledDays: 23,
          easeFactor: 2.3456,
          lapses: 7,
          memoryState: proto.FsrsMemoryState(stability: 9.5, difficulty: 3.25),
        ),
      ),
    )..customData = 'review',
    rating: scheduler.CardAnswer_Rating.EASY,
  );
  final appliedReviewCard = applyReviewCardAnswerState(
    card: Card(id: Int64(1), reps: 2, remainingStepsRaw: 3),
    answer: reviewAnswer,
    dueDay: 1700000010,
    desiredRetention: null,
  );
  if (appliedReviewCard.ctype != CardType.review ||
      appliedReviewCard.queue != CardQueue.review ||
      appliedReviewCard.due != 1700000010 ||
      appliedReviewCard.interval != 23 ||
      appliedReviewCard.easeFactorRaw != 2346 ||
      appliedReviewCard.lapses != 7 ||
      appliedReviewCard.remainingSteps != 0 ||
      appliedReviewCard.originalPosition != 8 ||
      appliedReviewCard.memoryState?.stability != 9.5 ||
      appliedReviewCard.customData != 'review' ||
      appliedReviewCard.desiredRetention != null ||
      appliedReviewCard.reps != 3) {
    throw StateError(
        'Normal/Review CardAnswer application differs on JavaScript');
  }

  final relearningAnswer = scheduler.CardAnswer(
    cardId: Int64(1),
    currentState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        relearning: scheduler.SchedulingState_Relearning(
          review: scheduler.SchedulingState_Review(scheduledDays: 1),
          learning: scheduler.SchedulingState_Learning(remainingSteps: 2),
        ),
      ),
    ),
    newState: scheduler.SchedulingState(
      normal: scheduler.SchedulingState_Normal(
        relearning: scheduler.SchedulingState_Relearning(
          review: scheduler.SchedulingState_Review(
            scheduledDays: 23,
            easeFactor: 2.3456,
            lapses: 7,
          ),
          learning: scheduler.SchedulingState_Learning(
            remainingSteps: 4,
            memoryState:
                proto.FsrsMemoryState(stability: 9.5, difficulty: 3.25),
          ),
        ),
      ),
    )..customData = 'relearning',
    rating: scheduler.CardAnswer_Rating.AGAIN,
  );
  final appliedRelearningCard = applyRelearningCardAnswerState(
    card: Card(id: Int64(1), reps: 2, originalPosition: 3),
    answer: relearningAnswer,
    queue: CardQueue.dayLearn,
    due: 17,
    desiredRetention: null,
  );
  if (appliedRelearningCard.ctype != CardType.relearn ||
      appliedRelearningCard.queue != CardQueue.dayLearn ||
      appliedRelearningCard.due != 17 ||
      appliedRelearningCard.interval != 23 ||
      appliedRelearningCard.easeFactorRaw != 2346 ||
      appliedRelearningCard.lapses != 7 ||
      appliedRelearningCard.remainingSteps != 4 ||
      appliedRelearningCard.originalPosition != 3 ||
      appliedRelearningCard.memoryState?.stability != 9.5 ||
      appliedRelearningCard.customData != 'relearning' ||
      appliedRelearningCard.reps != 3) {
    throw StateError(
        'Normal/Relearning CardAnswer application differs on JavaScript');
  }

  final revlog = revlogEntryFromCardAnswer(
    answer: answer,
    usn: 8,
    secsUntilDayRollover: 3600,
  );
  if (revlog.cardId != answer.cardId ||
      revlog.id.value != answer.answeredAtMillis ||
      revlog.interval != 2 ||
      revlog.lastInterval != -3599 ||
      revlog.buttonChosen != 3 ||
      revlog.reviewKind != RevlogReviewKind.learning) {
    throw StateError('CardAnswer revlog derivation differs on JavaScript');
  }
  final reviewCard = Card(
    ctype: CardType.review,
    interval: 10,
    easeFactorRaw: 2345,
    lapses: 2,
  );
  final currentReviewState = ReviewCardState.fromCard(
    reviewCard,
    effectiveDue: 105,
    daysElapsed: 100,
  );
  if (currentReviewState.elapsedDays != 5 ||
      currentReviewState.easeFactor != reviewCard.easeFactor ||
      currentReviewState.lapses != 2 ||
      currentReviewState.leeched) {
    throw StateError('review card state projection differs on JavaScript');
  }
  final reviewStates = ReviewCardState(
    scheduledDays: 10,
    elapsedDays: 14,
  ).nextStates(const ReviewSchedulingContext());
  if (reviewStates.hard.review.scheduledDays != 12 ||
      reviewStates.good.review.scheduledDays != 30 ||
      reviewStates.easy.review.scheduledDays != 46) {
    throw StateError('review-state calculation differs on JavaScript');
  }
  if (fieldChecksum('test') != 2840236005) {
    throw StateError('unsigned SHA-1 checksum differs on JavaScript');
  }
  final fields = fixNoteFieldCount(['front', 'back', 'extra'], 2);
  if (fields.length != 2 || fields[1] != 'back; extra') {
    throw StateError('field-count migration differs on JavaScript');
  }
  if (!fieldIsEmpty('<BR />') || fieldIsEmpty('\u00a0')) {
    throw StateError('field emptiness differs on JavaScript');
  }
  final nonempty = Note(fields: ['answer']).nonEmptyFields([
    NoteField(name: 'Back', config: proto.Notetype_Field_Config()),
  ]);
  if (!nonempty.contains('Back')) {
    throw StateError('nonempty Note fields differ on JavaScript');
  }
  final hasDuplicate = isDuplicateNoteField(
    note: Note(id: Int64(2), notetypeId: Int64(3), fields: ['answer']),
    firstFieldWithoutHtml: 'answer',
    loadFieldsByChecksum: (notetypeId, checksum) {
      if (notetypeId != Int64(3) || checksum != fieldChecksum('answer')) {
        throw StateError('duplicate Note query arguments differ on JavaScript');
      }
      return [
        NoteChecksumMatch(
          noteId: Int64(4),
          firstField: '<b>answer</b>',
        ),
      ];
    },
  );
  if (!hasDuplicate) {
    throw StateError('duplicate Note check differs on JavaScript');
  }
  final notetype = Notetype(
    id: NotetypeId(Int64(7)),
    fields: [
      NoteField(name: 'Front', config: proto.Notetype_Field_Config()),
    ],
    config: Notetype.defaultConfig(),
  );
  final state = noteFieldsCheck(
    note: Note(id: Int64(2), notetypeId: Int64(7), fields: ['front']),
    getNotetype: (_) => notetype,
    normalizeText: false,
    loadFieldsByChecksum: (_, __) => [],
  );
  if (containsCloze('{{c1::text}}') != true ||
      state != notes.NoteFieldsCheckResponse_State.NORMAL) {
    throw StateError('note field validation differs on JavaScript');
  }
  final rendererType = Notetype(
    id: NotetypeId(Int64(8)),
    fields: [
      NoteField(name: 'field', config: proto.Notetype_Field_Config()),
    ],
    templates: [
      CardTemplate(
        name: 'Card 1',
        config: proto.Notetype_Template_Config(
          qFormatBrowser: '{{hint:field}}',
          aFormatBrowser: '{{FrontSide}}',
        ),
      ),
    ],
    config: Notetype.defaultConfig(),
  );
  final rendered = const BrowserCardTemplateRenderer().render(
    note: Note(id: Int64(9), notetypeId: Int64(8), fields: ['foo']),
    card: Card(id: Int64(10)),
    notetype: rendererType,
  );
  if (!rendered.isAvailable ||
      !rendered.questionHtml!.contains('hint83fe48607f0f3a66')) {
    throw StateError('browser template rendering differs on JavaScript');
  }
  final training = computeFsrsTrainingItems(
    revlogsByCard: [
      [
        RevlogEntry(
          id: RevlogId(Int64(100000000)),
          cardId: Int64(1),
          buttonChosen: 1,
          reviewKind: RevlogReviewKind.learning,
        ),
        RevlogEntry(
          id: RevlogId(Int64(200000000)),
          cardId: Int64(1),
          buttonChosen: 4,
          reviewKind: RevlogReviewKind.review,
        ),
      ],
    ],
    nextDayAt: Int64(300000),
    ignoreRevlogsBefore: Int64.ZERO,
  );
  if (training.reviewCount != 2 ||
      training.items.length != 1 ||
      training.items.single.reviews.last.rating != 4) {
    throw StateError('FSRS training-item projection differs on JavaScript');
  }
  final optimizerInput = FsrsOptimizerTrainingInputPreparation(
    averageRecall: 1,
    trainingItemCount: 1,
    initializationItemCount: 0,
    initialStabilities: const [1, 2, 3, 4],
    initializationRatingCounts: const {},
    initializedParameters: const [1, 2, 3, 4],
    weightedTrainingItems: [
      WeightedFsrsTrainingItem(
        item: FsrsTrainingItem(
          reviews: const [
            FsrsTrainingReview(rating: 3, deltaT: 0),
            FsrsTrainingReview(rating: 3, deltaT: 2),
          ],
        ),
        weight: 1,
      ),
    ],
    weightedItemCountBeforeMaxHistoryFilter: 1,
  );
  final optimizerRunSetup = prepareFsrsOptimizerRunSetup(
    optimizerInput,
    enableShortTerm: false,
  );
  if (optimizerRunSetup.totalSize != 1 ||
      optimizerRunSetup.parameters.length != 21 ||
      optimizerRunSetup.parameters.sublist(17, 20).any((value) => value != 0) ||
      optimizerRunSetup.scheduler.tMax != 5 ||
      optimizerRunSetup.progress.finished) {
    throw StateError('FSRS optimizer run setup differs on JavaScript');
  }
  final queue = LearningQueue(
    nowSecs: 100,
    learningCutoffSecs: 100,
    learnAheadSecs: 30,
    nextDayAtSecs: 200,
    entries: [
      LearningQueueEntry(
        due: Int64(100),
        id: Int64(11),
        mtime: Int64.ZERO,
        reps: 1,
      ),
    ],
  );
  final mixed = interspersedQueues([1, 2], [11]);
  final sortedQueueCandidates = sortNewQueueCandidates(
    [
      MainQueueSortCandidate(
        id: Int64.parseInt('9007199254740997'),
        noteId: Int64(1),
        templateIndex: 0,
        mtime: Int64.ZERO,
      ),
      MainQueueSortCandidate(
        id: Int64.parseInt('-9007199254740997'),
        noteId: Int64(2),
        templateIndex: 0,
        mtime: Int64.ZERO,
      ),
      MainQueueSortCandidate(
        id: Int64(1),
        noteId: Int64(3),
        templateIndex: 0,
        mtime: Int64.ZERO,
      ),
    ],
    deck.DeckConfig_Config_NewCardSortOrder.NEW_CARD_SORT_ORDER_RANDOM_CARD,
    daysElapsed: 2,
  );
  final mainQueue = composeMainQueue(
    reviews: const [],
    dayLearning: [
      ReviewQueueEntry(
        id: Int64(21),
        mtime: Int64.ZERO,
        kind: ReviewQueueEntryKind.learning,
      ),
    ],
    newCards: [
      MainQueueSortCandidate(
        id: Int64(22),
        noteId: Int64(4),
        templateIndex: 0,
        mtime: Int64.ZERO,
      ),
    ],
    sortOrder:
        deck.DeckConfig_Config_NewCardSortOrder.NEW_CARD_SORT_ORDER_NO_SORT,
    daysElapsed: 2,
    dayLearningMix: deck.DeckConfig_Config_ReviewMix.REVIEW_MIX_AFTER_REVIEWS,
    newReviewMix: deck.DeckConfig_Config_ReviewMix.REVIEW_MIX_AFTER_REVIEWS,
  );
  if (queue.intradayNow.single.id != Int64(11) ||
      mixed.join(',') != '1,11,2' ||
      ReviewQueueEntry.fromCard(Card(queue: CardQueue.dayLearn)).kind !=
          ReviewQueueEntryKind.review ||
      sortedQueueCandidates.map((entry) => entry.id.toString()).join(',') !=
          '9007199254740997,-9007199254740997,1' ||
      mainQueue.map((entry) => entry.kind).join(',') !=
          'MainQueueEntryKind.interdayLearning,MainQueueEntryKind.newCard') {
    throw StateError('review-queue primitives differ on JavaScript');
  }
  final admitted = admitQueueCandidates(
    QueueAdmissionInput(
      time: const QueueAdmissionTime(
        nowSecs: 100,
        daysElapsed: 2,
        nextDayAtSecs: 200,
      ),
      rootDeckId: 1,
      newCardsIgnoreReviewLimit: false,
      intradayCandidatesForBuryState: [
        QueueCandidate<int, int, int>(
          cardId: 12,
          noteId: 5,
          currentDeckId: 2,
          originalDeckId: 2,
          buryMode: const QueueBuryMode(buryReviews: true),
        ),
      ],
      reviewCandidates: [
        QueueCandidate<int, int, int>(
          cardId: 13,
          noteId: 5,
          currentDeckId: 2,
          originalDeckId: 2,
          buryMode: const QueueBuryMode(),
        ),
      ],
      parentDeckIds: const {2: 1},
    ),
  );
  if (admitted.reviews.isNotEmpty) {
    throw StateError('queue admission differs on JavaScript');
  }

  final projectedSimulatorCard = convertCardToFsrsSimulationCard(
    card: Card(
      id: Int64.parseInt('9007199254740997'),
      ctype: CardType.review,
      queue: CardQueue.review,
      due: 10,
      interval: 20,
      lapses: 2,
    ),
    daysElapsed: 15,
    memoryState: FsrsMemoryState(stability: 2.5, difficulty: 7.25),
  );
  final syntheticSimulatorCards = createFsrsSimulatorNewCards(
    cards: [Card(ctype: CardType.newCard, queue: CardQueue.newCard)],
    extraDeckSize: 1,
    newLimit: 2,
    introducedTodayCount: 1,
  );
  if (projectedSimulatorCard?.id.toString() != '9007199254740997' ||
      projectedSimulatorCard?.due != -5 ||
      projectedSimulatorCard?.lastDate != -25 ||
      syntheticSimulatorCards.map((card) => card.id.toString()).join(',') !=
          '0,-1' ||
      syntheticSimulatorCards.map((card) => card.due).join(',') != '0,1') {
    throw StateError('FSRS simulator card projection differs on JavaScript');
  }
}
