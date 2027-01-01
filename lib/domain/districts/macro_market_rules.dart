import 'dart:convert';

const macroMarketRecordId = 'macro_market';
const macroMarketRecordVersion = 1;

enum MacroFoodGroup { protein, energy, produce, fats }

class MacroMarketFood {
  const MacroMarketFood({
    required this.id,
    required this.name,
    required this.group,
    required this.serving,
    required this.proteinGrams,
    required this.carbohydrateGrams,
    required this.fatGrams,
  });

  final String id;
  final String name;
  final MacroFoodGroup group;
  final String serving;
  final int proteinGrams;
  final int carbohydrateGrams;
  final int fatGrams;
}

class MacroMarketDrink {
  const MacroMarketDrink({
    required this.id,
    required this.name,
    required this.serving,
    required this.proteinGrams,
    required this.carbohydrateGrams,
    required this.fatGrams,
    required this.note,
  });

  final String id;
  final String name;
  final String serving;
  final int proteinGrams;
  final int carbohydrateGrams;
  final int fatGrams;
  final String note;
}

const macroMarketFoods = [
  MacroMarketFood(
    id: 'beans',
    name: 'Beans',
    group: MacroFoodGroup.protein,
    serving: '¾ cup cooked',
    proteinGrams: 12,
    carbohydrateGrams: 22,
    fatGrams: 1,
  ),
  MacroMarketFood(
    id: 'eggs',
    name: 'Eggs',
    group: MacroFoodGroup.protein,
    serving: '2 large',
    proteinGrams: 13,
    carbohydrateGrams: 1,
    fatGrams: 10,
  ),
  MacroMarketFood(
    id: 'plain_yogurt',
    name: 'Plain yogurt',
    group: MacroFoodGroup.protein,
    serving: '1 cup',
    proteinGrams: 17,
    carbohydrateGrams: 8,
    fatGrams: 4,
  ),
  MacroMarketFood(
    id: 'rice',
    name: 'Rice',
    group: MacroFoodGroup.energy,
    serving: '1 cup cooked',
    proteinGrams: 4,
    carbohydrateGrams: 45,
    fatGrams: 0,
  ),
  MacroMarketFood(
    id: 'oats',
    name: 'Oats',
    group: MacroFoodGroup.energy,
    serving: '½ cup dry',
    proteinGrams: 5,
    carbohydrateGrams: 27,
    fatGrams: 3,
  ),
  MacroMarketFood(
    id: 'whole_grain_bread',
    name: 'Whole-grain bread',
    group: MacroFoodGroup.energy,
    serving: '2 slices',
    proteinGrams: 8,
    carbohydrateGrams: 24,
    fatGrams: 2,
  ),
  MacroMarketFood(
    id: 'tomato',
    name: 'Tomato',
    group: MacroFoodGroup.produce,
    serving: '1 medium',
    proteinGrams: 1,
    carbohydrateGrams: 5,
    fatGrams: 0,
  ),
  MacroMarketFood(
    id: 'spinach',
    name: 'Spinach',
    group: MacroFoodGroup.produce,
    serving: '1 cup',
    proteinGrams: 3,
    carbohydrateGrams: 4,
    fatGrams: 0,
  ),
  MacroMarketFood(
    id: 'banana',
    name: 'Banana',
    group: MacroFoodGroup.produce,
    serving: '1 medium',
    proteinGrams: 1,
    carbohydrateGrams: 27,
    fatGrams: 0,
  ),
  MacroMarketFood(
    id: 'avocado',
    name: 'Avocado',
    group: MacroFoodGroup.fats,
    serving: '¼ fruit',
    proteinGrams: 2,
    carbohydrateGrams: 9,
    fatGrams: 15,
  ),
  MacroMarketFood(
    id: 'nuts',
    name: 'Mixed nuts',
    group: MacroFoodGroup.fats,
    serving: '¼ cup',
    proteinGrams: 6,
    carbohydrateGrams: 6,
    fatGrams: 14,
  ),
  MacroMarketFood(
    id: 'seeds',
    name: 'Seeds',
    group: MacroFoodGroup.fats,
    serving: '2 tablespoons',
    proteinGrams: 6,
    carbohydrateGrams: 5,
    fatGrams: 14,
  ),
];

const macroMarketDrinks = [
  MacroMarketDrink(
    id: 'water',
    name: 'Water',
    serving: '1 cup',
    proteinGrams: 0,
    carbohydrateGrams: 0,
    fatGrams: 0,
    note: 'A simple, familiar option.',
  ),
  MacroMarketDrink(
    id: 'tea',
    name: 'Unsweetened tea',
    serving: '1 cup',
    proteinGrams: 0,
    carbohydrateGrams: 0,
    fatGrams: 0,
    note: 'A flavored drink with no macro estimate in this serving.',
  ),
  MacroMarketDrink(
    id: 'milk',
    name: 'Milk',
    serving: '1 cup',
    proteinGrams: 8,
    carbohydrateGrams: 12,
    fatGrams: 5,
    note: 'Adds protein, carbohydrates, and fat to the estimate.',
  ),
  MacroMarketDrink(
    id: 'fruit_drink',
    name: 'Fruit drink',
    serving: '1 cup',
    proteinGrams: 0,
    carbohydrateGrams: 24,
    fatGrams: 0,
    note: 'Adds carbohydrates to the estimate.',
  ),
];

final _foodsById = {for (final food in macroMarketFoods) food.id: food};
final _drinksById = {for (final drink in macroMarketDrinks) drink.id: drink};

class MacroEstimate {
  const MacroEstimate({
    this.proteinGrams = 0,
    this.carbohydrateGrams = 0,
    this.fatGrams = 0,
  });

  final int proteinGrams;
  final int carbohydrateGrams;
  final int fatGrams;

  MacroEstimate plus({
    int proteinGrams = 0,
    int carbohydrateGrams = 0,
    int fatGrams = 0,
  }) => MacroEstimate(
    proteinGrams: this.proteinGrams + proteinGrams,
    carbohydrateGrams: this.carbohydrateGrams + carbohydrateGrams,
    fatGrams: this.fatGrams + fatGrams,
  );
}

MacroEstimate estimateMacroBreakdown(
  Iterable<String> foodIds, {
  String? drinkId,
}) {
  var total = const MacroEstimate();
  for (final id in foodIds) {
    final food = _foodsById[id];
    if (food == null) {
      throw ArgumentError.value(id, 'foodIds', 'Unknown Macro Market food');
    }
    total = total.plus(
      proteinGrams: food.proteinGrams,
      carbohydrateGrams: food.carbohydrateGrams,
      fatGrams: food.fatGrams,
    );
  }
  if (drinkId != null) {
    final drink = _drinksById[drinkId];
    if (drink == null) {
      throw ArgumentError.value(
        drinkId,
        'drinkId',
        'Unknown Macro Market drink',
      );
    }
    total = total.plus(
      proteinGrams: drink.proteinGrams,
      carbohydrateGrams: drink.carbohydrateGrams,
      fatGrams: drink.fatGrams,
    );
  }
  return total;
}

class MacroMarketProgress {
  MacroMarketProgress({
    Map<MacroFoodGroup, String> mealFoodIds = const {},
    this.hydrationChoiceId,
    Iterable<String> groceryBasketIds = const [],
    this.mealBuilderComplete = false,
    this.groceryChallengeComplete = false,
  }) : mealFoodIds = Map.unmodifiable(mealFoodIds),
       groceryBasketIds = List.unmodifiable(groceryBasketIds);

  final Map<MacroFoodGroup, String> mealFoodIds;
  final String? hydrationChoiceId;
  final List<String> groceryBasketIds;
  final bool mealBuilderComplete;
  final bool groceryChallengeComplete;

  bool get mealIsBalanced {
    final groups = mealFoodIds.keys.toSet();
    return groups.containsAll({
      MacroFoodGroup.protein,
      MacroFoodGroup.energy,
      MacroFoodGroup.produce,
    });
  }

  bool get groceryBasketIsReady {
    if (groceryBasketIds.length != 3 ||
        groceryBasketIds.toSet().length != groceryBasketIds.length) {
      return false;
    }
    final groups = groceryBasketIds.map((id) => _foodsById[id]?.group).toSet();
    return groups.length == 3 && groups.contains(MacroFoodGroup.produce);
  }

  bool get isVisitComplete =>
      mealBuilderComplete &&
      hydrationChoiceId != null &&
      groceryChallengeComplete;

  MacroEstimate get macroEstimate =>
      estimateMacroBreakdown(mealFoodIds.values, drinkId: hydrationChoiceId);

  MacroMarketProgress withMealFood(String foodId) {
    final food = _foodsById[foodId];
    if (food == null) {
      throw ArgumentError.value(foodId, 'foodId', 'Unknown Macro Market food');
    }
    return MacroMarketProgress(
      mealFoodIds: {...mealFoodIds, food.group: foodId},
      hydrationChoiceId: hydrationChoiceId,
      groceryBasketIds: groceryBasketIds,
      groceryChallengeComplete: groceryChallengeComplete,
    );
  }

  MacroMarketProgress withoutMealFood(MacroFoodGroup group) {
    final next = {...mealFoodIds}..remove(group);
    return MacroMarketProgress(
      mealFoodIds: next,
      hydrationChoiceId: hydrationChoiceId,
      groceryBasketIds: groceryBasketIds,
      groceryChallengeComplete: groceryChallengeComplete,
    );
  }

  MacroMarketProgress withHydrationChoice(String drinkId) {
    if (!_drinksById.containsKey(drinkId)) {
      throw ArgumentError.value(
        drinkId,
        'drinkId',
        'Unknown Macro Market drink',
      );
    }
    return MacroMarketProgress(
      mealFoodIds: mealFoodIds,
      hydrationChoiceId: drinkId,
      groceryBasketIds: groceryBasketIds,
      mealBuilderComplete: mealBuilderComplete,
      groceryChallengeComplete: groceryChallengeComplete,
    );
  }

  MacroMarketProgress toggleGroceryFood(String foodId) {
    if (!_foodsById.containsKey(foodId)) {
      throw ArgumentError.value(foodId, 'foodId', 'Unknown Macro Market food');
    }
    final next = [...groceryBasketIds];
    if (next.contains(foodId)) {
      next.remove(foodId);
    } else {
      if (next.length >= 3) {
        throw StateError('The grocery basket has three spaces');
      }
      next.add(foodId);
    }
    return MacroMarketProgress(
      mealFoodIds: mealFoodIds,
      hydrationChoiceId: hydrationChoiceId,
      groceryBasketIds: next,
      mealBuilderComplete: mealBuilderComplete,
    );
  }

  MacroMarketProgress completeMealBuilder() {
    if (!mealIsBalanced) {
      throw StateError('Choose protein, an energy food, and produce first');
    }
    return MacroMarketProgress(
      mealFoodIds: mealFoodIds,
      hydrationChoiceId: hydrationChoiceId,
      groceryBasketIds: groceryBasketIds,
      mealBuilderComplete: true,
      groceryChallengeComplete: groceryChallengeComplete,
    );
  }

  MacroMarketProgress completeGroceryChallenge() {
    if (!groceryBasketIsReady) {
      throw StateError('Choose three varied foods, including produce');
    }
    return MacroMarketProgress(
      mealFoodIds: mealFoodIds,
      hydrationChoiceId: hydrationChoiceId,
      groceryBasketIds: groceryBasketIds,
      mealBuilderComplete: mealBuilderComplete,
      groceryChallengeComplete: true,
    );
  }

  String toJson() => jsonEncode({
    'version': macroMarketRecordVersion,
    'mealFoodIds': {
      for (final entry in mealFoodIds.entries) entry.key.name: entry.value,
    },
    'hydrationChoiceId': hydrationChoiceId,
    'groceryBasketIds': groceryBasketIds,
    'mealBuilderComplete': mealBuilderComplete,
    'groceryChallengeComplete': groceryChallengeComplete,
  });

  factory MacroMarketProgress.fromJson(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != macroMarketRecordVersion ||
        decoded['mealFoodIds'] is! Map ||
        decoded['groceryBasketIds'] is! List ||
        decoded['mealBuilderComplete'] is! bool ||
        decoded['groceryChallengeComplete'] is! bool) {
      throw const FormatException('Unsupported Macro Market record');
    }

    final mealFoodIds = <MacroFoodGroup, String>{};
    for (final entry in (decoded['mealFoodIds'] as Map).entries) {
      if (entry.key is! String || entry.value is! String) {
        throw const FormatException('Invalid Macro Market meal selection');
      }
      final group = MacroFoodGroup.values.where(
        (value) => value.name == entry.key,
      );
      final food = _foodsById[entry.value as String];
      if (group.isEmpty || food == null || food.group != group.first) {
        throw const FormatException('Invalid Macro Market meal selection');
      }
      mealFoodIds[group.first] = food.id;
    }

    final rawDrink = decoded['hydrationChoiceId'];
    if (rawDrink != null &&
        (rawDrink is! String || !_drinksById.containsKey(rawDrink))) {
      throw const FormatException('Invalid Macro Market drink selection');
    }

    final rawBasket = decoded['groceryBasketIds'] as List;
    final groceryBasketIds = <String>[];
    for (final value in rawBasket) {
      if (value is! String || !_foodsById.containsKey(value)) {
        throw const FormatException('Invalid Macro Market grocery basket');
      }
      groceryBasketIds.add(value);
    }
    if (groceryBasketIds.length > 3 ||
        groceryBasketIds.toSet().length != groceryBasketIds.length) {
      throw const FormatException('Invalid Macro Market grocery basket');
    }

    final progress = MacroMarketProgress(
      mealFoodIds: mealFoodIds,
      hydrationChoiceId: rawDrink as String?,
      groceryBasketIds: groceryBasketIds,
      mealBuilderComplete: decoded['mealBuilderComplete'] as bool,
      groceryChallengeComplete: decoded['groceryChallengeComplete'] as bool,
    );
    if ((progress.mealBuilderComplete && !progress.mealIsBalanced) ||
        (progress.groceryChallengeComplete && !progress.groceryBasketIsReady)) {
      throw const FormatException('Invalid Macro Market completion state');
    }
    return progress;
  }
}
