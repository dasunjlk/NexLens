class MockProductData {
  final String title;
  final String brand;
  final String barcode;
  final String provider;
  final String age;
  final String energyKcal;
  final String sugarG;
  final String proteinG;
  final String sodiumG;
  final Map<String, String> prices;

  const MockProductData({
    required this.title,
    required this.brand,
    required this.barcode,
    required this.provider,
    required this.age,
    required this.energyKcal,
    required this.sugarG,
    required this.proteinG,
    required this.sodiumG,
    required this.prices,
  });

  static const sample = MockProductData(
    title: 'Oat Biscuits 200 g',
    brand: 'Oatie Crunch',
    barcode: '4006381333931',
    provider: 'Open Food Facts',
    age: '2 d ago',
    energyKcal: '452 kcal',
    sugarG: '18 g',
    proteinG: '6 g',
    sodiumG: '0.4 g',
    prices: {'Keells': 'Rs 380', 'Cargills': 'Rs 395'},
  );
}

class MockTextData {
  final String domainLabel;
  final String provider;
  final String selectedLanguagePair;
  final String contentText;
  final String audioTimestamp;

  const MockTextData({
    required this.domainLabel,
    required this.provider,
    required this.selectedLanguagePair,
    required this.contentText,
    required this.audioTimestamp,
  });

  static const sample = MockTextData(
    domainLabel: 'Text',
    provider: 'On-device OCR',
    selectedLanguagePair: 'Sinhala — English',
    contentText: 'Notice to all residents: the water supply will be interrupted on Saturday, 14 November, between 9:00 and 15:00 for maintenance on the main pipeline. Please store enough water in advance. Thank you for your cooperation.',
    audioTimestamp: '0:08 / 0:24',
  );
}

class MockEquationData {
  final String domainLabel;
  final String provider;
  final String expression;
  final List<Map<String, String>> solutionSteps;
  final String answer;

  const MockEquationData({
    required this.domainLabel,
    required this.provider,
    required this.expression,
    required this.solutionSteps,
    required this.answer,
  });

  static const sample = MockEquationData(
    domainLabel: 'Equation',
    provider: 'Printed',
    expression: '∫₀³ x² dx',
    solutionSteps: [
      {'step': 'Step 1: Find antiderivative', 'math': 'x³/3'},
      {'step': 'Step 2: Evaluate bounds', 'math': '27/3 - 0'},
    ],
    answer: '9',
  );
}

class MockFoodData {
  final String title;
  final String domainLabel;
  final List<String> alternatives;
  final List<String> estimatedIngredients;
  final Map<String, String> nutrition;

  const MockFoodData({
    required this.title,
    required this.domainLabel,
    required this.alternatives,
    required this.estimatedIngredients,
    this.nutrition = const {
      'Calories': 'Approx. 620 kcal',
      'Protein': 'Approx. 31 g',
    },
  });

  static const sample = MockFoodData(
    title: 'Likely: Chicken kottu',
    domainLabel: 'Prepared food',
    alternatives: ['Fried rice', 'Biryani'],
    estimatedIngredients: ['Roti', 'Chicken', 'Egg', 'Leeks'],
  );
}

class MockFloraData {
  final String domainLabel;
  final String provider;
  final List<Map<String, dynamic>> speciesMatches;
  final String careNote;
  final String taxonomy;

  const MockFloraData({
    required this.domainLabel,
    required this.provider,
    required this.speciesMatches,
    required this.careNote,
    this.taxonomy = 'Family: Araceae · Genus: Monstera',
  });

  static const sample = MockFloraData(
    domainLabel: 'Flora',
    provider: 'Pl@ntNet',
    speciesMatches: [
      {'name': 'Monstera deliciosa', 'percentage': 0.46, 'percentText': '46%'},
      {'name': 'Philodendron', 'percentage': 0.30, 'percentText': '30%'},
      {'name': 'Epipremnum', 'percentage': 0.14, 'percentText': '14%'},
    ],
    careNote: 'Care: bright indirect light; water when top 2–3 cm of soil is dry. Toxic to pets if chewed. Not a guide to what is safe to eat or touch.',
  );
}
