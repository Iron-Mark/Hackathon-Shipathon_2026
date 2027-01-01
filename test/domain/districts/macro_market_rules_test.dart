import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/districts/macro_market_rules.dart';

void main() {
  group('meal builder', () {
    test('replacing a group choice updates its macro estimate', () {
      final progress = MacroMarketProgress()
          .withMealFood('beans')
          .withMealFood('rice')
          .withMealFood('tomato')
          .withMealFood('eggs');

      expect(progress.mealFoodIds, {
        MacroFoodGroup.protein: 'eggs',
        MacroFoodGroup.energy: 'rice',
        MacroFoodGroup.produce: 'tomato',
      });
      expect(progress.mealIsBalanced, isTrue);
      expect(progress.macroEstimate.proteinGrams, 18);
      expect(progress.macroEstimate.carbohydrateGrams, 51);
      expect(progress.macroEstimate.fatGrams, 10);
    });

    test('requires a flexible mix of protein, energy food, and produce', () {
      final pressFocused = MacroMarketProgress()
          .withMealFood('beans')
          .withMealFood('eggs')
          .withMealFood('nuts');

      expect(pressFocused.mealIsBalanced, isFalse);
      expect(() => pressFocused.completeMealBuilder(), throwsStateError);
      expect(
        pressFocused
            .withMealFood('rice')
            .withMealFood('spinach')
            .mealIsBalanced,
        isTrue,
      );
    });

    test('includes the chosen drink in the approximate totals', () {
      final progress = MacroMarketProgress()
          .withMealFood('beans')
          .withHydrationChoice('milk');

      expect(progress.macroEstimate.proteinGrams, 20);
      expect(progress.macroEstimate.carbohydrateGrams, 34);
      expect(progress.macroEstimate.fatGrams, 6);
    });
  });

  group('grocery challenge', () {
    test('accepts three different groups including produce', () {
      final basket = MacroMarketProgress()
          .toggleGroceryFood('beans')
          .toggleGroceryFood('rice')
          .toggleGroceryFood('tomato');

      expect(basket.groceryBasketIsReady, isTrue);
      expect(
        basket.completeGroceryChallenge().groceryChallengeComplete,
        isTrue,
      );
      expect(
        basket
            .completeGroceryChallenge()
            .toggleGroceryFood('tomato')
            .groceryChallengeComplete,
        isFalse,
      );
    });

    test('rejects repeated roles or a basket without produce', () {
      final sameRole = MacroMarketProgress()
          .toggleGroceryFood('beans')
          .toggleGroceryFood('eggs')
          .toggleGroceryFood('tomato');
      final noProduce = MacroMarketProgress()
          .toggleGroceryFood('beans')
          .toggleGroceryFood('rice')
          .toggleGroceryFood('nuts');

      expect(sameRole.groceryBasketIsReady, isFalse);
      expect(noProduce.groceryBasketIsReady, isFalse);
      expect(() => noProduce.completeGroceryChallenge(), throwsStateError);
    });

    test('does not allow more than three basket items', () {
      final basket = MacroMarketProgress()
          .toggleGroceryFood('beans')
          .toggleGroceryFood('rice')
          .toggleGroceryFood('tomato');

      expect(() => basket.toggleGroceryFood('nuts'), throwsStateError);
    });
  });

  group('versioned progress', () {
    test('round-trips the meal, drink, and completed challenge', () {
      final progress = MacroMarketProgress()
          .withMealFood('beans')
          .withMealFood('rice')
          .withMealFood('tomato')
          .completeMealBuilder()
          .withHydrationChoice('tea')
          .toggleGroceryFood('plain_yogurt')
          .toggleGroceryFood('oats')
          .toggleGroceryFood('banana')
          .completeGroceryChallenge();

      final decoded = MacroMarketProgress.fromJson(progress.toJson());
      expect(decoded.mealFoodIds, progress.mealFoodIds);
      expect(decoded.hydrationChoiceId, 'tea');
      expect(decoded.groceryBasketIds, ['plain_yogurt', 'oats', 'banana']);
      expect(decoded.mealBuilderComplete, isTrue);
      expect(decoded.groceryChallengeComplete, isTrue);
    });

    test('rejects unsupported versions and mismatched food groups', () {
      expect(
        () => MacroMarketProgress.fromJson(
          '{"version":2,"mealFoodIds":{},"hydrationChoiceId":null,'
          '"groceryBasketIds":[],"mealBuilderComplete":false,'
          '"groceryChallengeComplete":false}',
        ),
        throwsFormatException,
      );
      expect(
        () => MacroMarketProgress.fromJson(
          '{"version":1,"mealFoodIds":{"protein":"rice"},'
          '"hydrationChoiceId":null,"groceryBasketIds":[],'
          '"mealBuilderComplete":false,"groceryChallengeComplete":false}',
        ),
        throwsFormatException,
      );
    });
  });
}
