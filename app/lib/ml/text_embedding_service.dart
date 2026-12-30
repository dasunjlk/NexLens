import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../data/local/vector_store.dart';
import '../domain/pipeline/contracts.dart';

/// Configuration for the on-device text embedding encoder (AI/ML §5; AGENTS.md).
class EmbeddingConfig {
  const EmbeddingConfig({
    this.modelAssetPath = 'assets/models/minilm_l6_v2_int8.tflite',
    this.vocabAssetPath = 'assets/models/minilm_vocab.txt',
    this.modelVersion = 'minilm-l6-v2-int8-v1',
    this.dimensions = 384,
    this.maxSequenceLength = 128,
  });

  final String modelAssetPath;
  final String vocabAssetPath;
  final String modelVersion;
  final int dimensions;
  final int maxSequenceLength;
}

/// On-device sentence embedding generator for local history indexing (AI/ML §4.4, §5).
abstract interface class TextEmbeddingService {
  String get modelVersion;

  int get dimensions;

  Future<List<double>> embedText(String text);

  Future<void> dispose();
}

/// Extracts indexable semantic text from a [UnifiedResult] across all five
/// recognition domains (HLD §4.2, §4.3).
String buildIndexableTextFromResult(UnifiedResult result) {
  final parts = <String>[];

  void addIfNonEmpty(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        parts.add(trimmed);
      }
    } else if (value is List) {
      for (final item in value) {
        addIfNonEmpty(item);
      }
    }
  }

  addIfNonEmpty(result.domain?.wireValue);
  addIfNonEmpty(result.label);
  addIfNonEmpty(result.entity);

  const priorityKeys = <String>[
    'transcription',
    'text',
    'summary',
    'explanation',
    'translated_text',
    'product_name',
    'title',
    'brand',
    'brands',
    'categories',
    'ingredients_text',
    'dish_name',
    'ingredients',
    'species_name',
    'common_name',
    'scientific_name',
    'habitat',
    'care_notes',
    'parsed_expression',
    'solution',
  ];

  for (final key in priorityKeys) {
    addIfNonEmpty(result.payload[key]);
  }

  if (parts.isEmpty) {
    return result.unresolved ? 'unresolved capture' : '';
  }

  final combined = parts.join(' ').replaceAll(RegExp(r'\s+'), ' ').trim();
  const maxChars = 2000;
  return combined.length <= maxChars
      ? combined
      : combined.substring(0, maxChars);
}

/// LiteRT (TFLite) MiniLM-class sentence encoder for on-device embeddings
/// (AI/ML §5; HLD §5.3).
class LiteRtTextEmbeddingService implements TextEmbeddingService {
  LiteRtTextEmbeddingService._({
    required this.config,
    required this._interpreter,
    required this._vocab,
  });

  final EmbeddingConfig config;
  final Interpreter _interpreter;
  final Map<String, int> _vocab;

  @override
  String get modelVersion => config.modelVersion;

  @override
  int get dimensions => config.dimensions;

  /// Loads the TFLite model and WordPiece vocabulary from Flutter assets.
  static Future<LiteRtTextEmbeddingService> create({
    EmbeddingConfig config = const EmbeddingConfig(),
    AssetBundle? bundle,
  }) async {
    final effectiveBundle = bundle ?? rootBundle;
    final vocabRaw = await effectiveBundle.loadString(config.vocabAssetPath);
    final vocab = _parseVocab(vocabRaw);
    final interpreter = await Interpreter.fromAsset(config.modelAssetPath);
    return LiteRtTextEmbeddingService._(
      config: config,
      interpreter: interpreter,
      vocab: vocab,
    );
  }

  static Map<String, int> _parseVocab(String raw) {
    final map = <String, int>{};
    final lines = const LineSplitter().convert(raw);
    for (var i = 0; i < lines.length; i++) {
      final token = lines[i].trim();
      if (token.isNotEmpty) {
        map[token] = i;
      }
    }
    return map;
  }

  @override
  Future<List<double>> embedText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return List<double>.filled(config.dimensions, 0.0, growable: false);
    }

    final inputTensors = _interpreter.getInputTensors();
    final outputTensors = _interpreter.getOutputTensors();
    final firstInputShape = inputTensors.isNotEmpty
        ? inputTensors.first.shape
        : <int>[1, config.maxSequenceLength];
    final batchSize = firstInputShape.isNotEmpty && firstInputShape[0] > 0
        ? firstInputShape[0]
        : 1;
    final seqLen = firstInputShape.length > 1 && firstInputShape[1] > 0
        ? firstInputShape[1]
        : config.maxSequenceLength;

    final encoded = _encodeWordPiece(trimmed, _vocab, seqLen);
    final inputIds = Int32List(batchSize * seqLen);
    final attentionMask = Int32List(batchSize * seqLen);
    final tokenTypeIds = Int32List(batchSize * seqLen);
    for (var i = 0; i < seqLen; i++) {
      inputIds[i] = encoded.inputIds[i];
      attentionMask[i] = encoded.attentionMask[i];
    }

    final inputs = <Object>[
      inputIds.reshape([batchSize, seqLen]),
      attentionMask.reshape([batchSize, seqLen]),
    ];
    if (inputTensors.length >= 3) {
      inputs.add(tokenTypeIds.reshape([batchSize, seqLen]));
    }

    final outShape = outputTensors.isNotEmpty
        ? outputTensors.first.shape
        : <int>[batchSize, seqLen, config.dimensions];

    if (outShape.length == 2) {
      final dims = outShape[1] > 0 ? outShape[1] : config.dimensions;
      final outputBuffer = Float32List(batchSize * dims);
      final outputs = <int, Object>{
        0: outputBuffer.reshape([batchSize, dims]),
      };
      _interpreter.runForMultipleInputs(inputs, outputs);
      return normalizeL2(outputBuffer.sublist(0, dims));
    }

    final outSeqLen = outShape.length > 1 && outShape[1] > 0
        ? outShape[1]
        : seqLen;
    final dims = outShape.length > 2 && outShape[2] > 0
        ? outShape[2]
        : config.dimensions;
    final outputBuffer = Float32List(batchSize * outSeqLen * dims);
    final outputs = <int, Object>{
      0: outputBuffer.reshape([batchSize, outSeqLen, dims]),
    };

    _interpreter.runForMultipleInputs(inputs, outputs);

    final pooled = _meanPool(
      outputBuffer,
      encoded.attentionMask,
      outSeqLen,
      dims,
    );
    return normalizeL2(pooled);
  }

  @override
  Future<void> dispose() async {
    _interpreter.close();
  }

  static ({List<int> inputIds, List<int> attentionMask}) _encodeWordPiece(
    String text,
    Map<String, int> vocab,
    int maxLen,
  ) {
    final clsId = vocab['[CLS]'] ?? 101;
    final sepId = vocab['[SEP]'] ?? 102;
    final unkId = vocab['[UNK]'] ?? 100;
    final padId = vocab['[PAD]'] ?? 0;

    final tokens = <int>[clsId];
    final words = text
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty);

    for (final word in words) {
      if (tokens.length >= maxLen - 1) {
        break;
      }
      var start = 0;
      final wordTokens = <int>[];
      var isBad = false;
      while (start < word.length) {
        var end = word.length;
        int? matchId;
        while (start < end) {
          final substr = start == 0
              ? word.substring(start, end)
              : '##${word.substring(start, end)}';
          final id = vocab[substr];
          if (id != null) {
            matchId = id;
            break;
          }
          end--;
        }
        if (matchId == null) {
          isBad = true;
          break;
        }
        wordTokens.add(matchId);
        start = end;
      }
      if (isBad) {
        tokens.add(unkId);
      } else {
        for (final id in wordTokens) {
          if (tokens.length >= maxLen - 1) {
            break;
          }
          tokens.add(id);
        }
      }
    }

    tokens.add(sepId);
    final attentionMask = List<int>.filled(maxLen, 0);
    final inputIds = List<int>.filled(maxLen, padId);
    for (var i = 0; i < tokens.length && i < maxLen; i++) {
      inputIds[i] = tokens[i];
      attentionMask[i] = 1;
    }
    return (inputIds: inputIds, attentionMask: attentionMask);
  }

  static List<double> _meanPool(
    Float32List tokenEmbeddings,
    List<int> attentionMask,
    int seqLen,
    int dims,
  ) {
    final pooled = List<double>.filled(dims, 0.0);
    var activeTokens = 0;
    for (var t = 0; t < seqLen; t++) {
      if (attentionMask[t] == 0) {
        continue;
      }
      activeTokens++;
      final offset = t * dims;
      for (var d = 0; d < dims; d++) {
        pooled[d] += tokenEmbeddings[offset + d];
      }
    }
    if (activeTokens > 0) {
      for (var d = 0; d < dims; d++) {
        pooled[d] /= activeTokens;
      }
    }
    return pooled;
  }
}

/// Deterministic, zero-asset fallback [TextEmbeddingService] using signed
/// character n-gram & token feature hashing. Used in unit tests and whenever
/// the `.tflite` MiniLM asset is not yet bundled; versioned separately so
/// `SRS DR-05` automatically rebuilds vectors once the MiniLM model ships.
class HashingFallbackTextEmbeddingService implements TextEmbeddingService {
  const HashingFallbackTextEmbeddingService({
    this.dimensions = 384,
    this.modelVersion = 'fallback-hash-v1',
  });

  @override
  final int dimensions;

  @override
  final String modelVersion;

  @override
  Future<List<double>> embedText(String text) async {
    final normalized = text.toLowerCase().trim();
    if (normalized.isEmpty) {
      return List<double>.filled(dimensions, 0.0, growable: false);
    }

    final vector = List<double>.filled(dimensions, 0.0);
    final tokens = normalized
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.isNotEmpty);

    for (final token in tokens) {
      _accumulateFeature(vector, 'w:$token', 2.0);
      if (token.length >= 3) {
        for (var i = 0; i <= token.length - 3; i++) {
          _accumulateFeature(vector, 'g:${token.substring(i, i + 3)}', 1.0);
        }
      }
    }
    return normalizeL2(vector);
  }

  void _accumulateFeature(List<double> vector, String feature, double weight) {
    final h1 = _fnv1a(feature);
    final h2 = _fnv1a('$feature#sign');
    final index = h1 % dimensions;
    final sign = (h2 & 1) == 0 ? 1.0 : -1.0;
    vector[index] += sign * weight;
  }

  int _fnv1a(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return math.max(0, hash);
  }

  @override
  Future<void> dispose() async {}
}
