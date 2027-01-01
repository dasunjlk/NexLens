import '../../../domain/pipeline/contracts.dart';
import '../../product/enrichment/models/offer.dart';

String? _string(Object? value) {
  if (value is String && value.trim().isNotEmpty) return value.trim();
  return null;
}

String _lastUpdated(Object? value) {
  final fetchedAt = value is String ? DateTime.tryParse(value) : null;
  if (fetchedAt == null) return '-';

  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final day = fetchedAt.day.toString().padLeft(2, '0');
  final hour = fetchedAt.hour.toString().padLeft(2, '0');
  final minute = fetchedAt.minute.toString().padLeft(2, '0');
  return 'Last updated: $day ${months[fetchedAt.month - 1]} '
      '${fetchedAt.year}, $hour:$minute';
}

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
  final String? imageUrl;
  final bool isPublication;
  final bool isStale;
  final List<Offer> offers;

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
    this.imageUrl,
    this.isPublication = false,
    this.isStale = false,
    this.offers = const [],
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

  factory MockProductData.fromResult(UnifiedResult result) {
    final payload = result.payload;
    final isPublication = payload['lookup_type'] == 'publication';
    final rawOffers = payload['offers'];
    final offers = <Offer>[];
    if (rawOffers is List) {
      for (final rawOffer in rawOffers) {
        if (rawOffer is! Map) continue;
        try {
          offers.add(Offer.fromJson(Map<String, Object?>.from(rawOffer)));
        } on FormatException {
          continue;
        }
      }
    }
    final nutrition = payload['nutrition'];
    final nutritionMap = nutrition is Map
        ? Map<String, Object?>.from(nutrition)
        : null;

    String nutritionValue(String key, String suffix) {
      final value = nutritionMap?[key];
      if (value == null) return '-';
      return '$value$suffix';
    }

    if (isPublication) {
      final authors = payload['authors'];
      final authorText = authors is List
          ? authors.whereType<String>().join(', ')
          : null;
      return MockProductData(
        title:
            _string(payload['title']) ??
            result.label ??
            result.entity ??
            'Publication',
        brand: authorText ?? '-',
        barcode: _string(payload['isbn']) ?? '',
        provider: result.dataSource?.sourceName ?? 'Unknown source',
        age: _string(payload['publish_date']) ?? '-',
        energyKcal: '-',
        sugarG: '-',
        proteinG: '-',
        sodiumG: '-',
        prices: const {},
        imageUrl: _string(payload['cover_url']),
        isPublication: true,
        isStale: payload['is_stale'] == true,
        offers: offers,
      );
    }

    return MockProductData(
      title:
          _string(payload['name']) ??
          result.label ??
          result.entity ??
          'Packaged product',
      brand: _string(payload['brand']) ?? '-',
      barcode: _string(payload['barcode']) ?? result.entity ?? '',
      provider: result.dataSource?.sourceName ?? 'Unknown source',
      age: _lastUpdated(payload['fetched_at']),
      energyKcal: nutritionValue('energy-kcal_100g', ' kcal'),
      sugarG: nutritionValue('sugars_100g', ' g'),
      proteinG: nutritionValue('proteins_100g', ' g'),
      sodiumG: nutritionValue('sodium_100g', ' g'),
      prices: const {},
      imageUrl: _string(payload['image_url']),
      isStale: payload['is_stale'] == true,
      offers: offers,
    );
  }
}

class MockTextData {
  final String domainLabel;
  final String provider;
  final String selectedLanguagePair;
  final String contentText;
  final String audioTimestamp;
  final String transcript;
  final String translation;
  final String summary;
  final String explanation;

  const MockTextData({
    required this.domainLabel,
    required this.provider,
    required this.selectedLanguagePair,
    required this.contentText,
    required this.audioTimestamp,
    this.transcript = '',
    this.translation = '',
    this.summary = '',
    this.explanation = '',
  });

  static const sample = MockTextData(
    domainLabel: 'Text',
    provider: 'On-device OCR',
    selectedLanguagePair: 'Sinhala — English',
    contentText: 'Notice to all residents: the water supply will be interrupted on Saturday, 14 November, between 9:00 and 15:00 for maintenance on the main pipeline. Please store enough water in advance. Thank you for your cooperation.',
    audioTimestamp: '0:08 / 0:24',
  );

  factory MockTextData.fromResult(UnifiedResult result) {
    final payload = result.payload;
    final transcription =
        _string(payload['transcription']) ?? result.label ?? 'No text detected';
    final languages = payload['detected_languages'];
    final languagePair = languages is List
        ? languages.whereType<String>().join(' / ')
        : null;
    return MockTextData(
      domainLabel: 'Text',
      provider: result.dataSource?.sourceName ?? 'On-device OCR',
      selectedLanguagePair: languagePair?.isNotEmpty == true
          ? languagePair!
          : 'Detected text',
      contentText: transcription,
      audioTimestamp: 'Live result',
      transcript: transcription,
      translation:
          _string(payload['translation']) ??
          'Translation unavailable for this result.',
      summary:
          _string(payload['summary']) ?? 'Summary unavailable for this result.',
      explanation:
          _string(payload['explanation']) ??
          'Explanation unavailable for this result.',
    );
  }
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

  factory MockEquationData.fromResult(UnifiedResult result) {
    final payload = result.payload;
    final expression =
        _string(payload['parsed_expression']) ??
        _string(payload['raw_expression']) ??
        result.label ??
        result.entity ??
        'Expression unavailable';
    final rawSteps = payload['steps'];
    final steps = <Map<String, String>>[];
    if (rawSteps is List) {
      for (final rawStep in rawSteps) {
        if (rawStep is Map) {
          final step = Map<String, Object?>.from(rawStep);
          final title =
              _string(step['title']) ??
              (_string(step['step']) == null ? null : 'Step ${step['step']}');
          final detail = _string(step['detail']);
          final math = _string(step['math']);
          steps.add({
            'step': title ?? detail ?? 'Solution step',
            'detail': title != null && detail != null ? detail : '',
            'math': math ?? '',
          });
        }
      }
    }
    final answer = payload['answer'];
    return MockEquationData(
      domainLabel: 'Equation',
      provider: result.dataSource?.sourceName ?? 'Symbolic solver',
      expression: expression,
      solutionSteps: steps.isEmpty
          ? const [
              {'step': 'No solution steps returned', 'math': ''},
            ]
          : steps,
      answer: answer == null ? '-' : answer.toString(),
    );
  }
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
