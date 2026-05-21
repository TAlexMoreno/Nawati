import 'dart:math';
import 'dart:typed_data';

import 'package:dart_sentencepiece_tokenizer/dart_sentencepiece_tokenizer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_onnxruntime/flutter_onnxruntime.dart';

class SentenceTransformer {
  SentencePieceTokenizer? _tokenizer;
  OrtSession? _session;
  bool caseSensitive = false;

  static const int bosToken = 0; //<s>
  static const int padToken = 1; //<pad>
  static const int eosToken = 2; //</s>
  static const int sequenceLength = 128;

  Future<void> initialize() async {
    final modelBytes = await rootBundle.load(
      'assets/llm_models/sentencepiece.bpe.model',
    );
    _tokenizer = SentencePieceTokenizer.fromBytes(
      modelBytes.buffer.asUint8List(),
    );
    final ort = OnnxRuntime();
    _session = await ort.createSessionFromAsset(
      "assets/llm_models/paraphrase_multilingual_mini_lm_l12_v2.onnx",
    );
  }

  Future<List<double>> getEmbeddings(String text) async {
    if (_tokenizer == null || _session == null) {
      throw Exception("SentenceTransformer not initialized");
    }

    if (!caseSensitive) {
      text = text.toLowerCase();
    }

    Encoding token = _tokenizer!.encode(text);

    final rawTokens = (token.ids.length > sequenceLength - 2)
        ? token.ids.sublist(0, sequenceLength - 2)
        : token.ids;

    List<int> finalTokens = [bosToken, ...rawTokens, eosToken];
    Int64List inputIds = Int64List(sequenceLength);
    Int64List attentionMask = Int64List(sequenceLength);
    Int64List tokenTypeIds = Int64List(sequenceLength);

    for (int i = 0; i < sequenceLength; i++) {
      if (i < finalTokens.length) {
        inputIds[i] = finalTokens[i];
        attentionMask[i] = 1;
      } else {
        inputIds[i] = padToken;
        attentionMask[i] = 0;
      }
    }

    final shape = [1, sequenceLength];
    final inputIdsTensor = await OrtValue.fromList(inputIds, shape);
    final attentionMaskTensor = await OrtValue.fromList(attentionMask, shape);
    final tokenTypeIdsTensor = await OrtValue.fromList(tokenTypeIds, shape);

    final inputs = {
      'input_ids': inputIdsTensor,
      'attention_mask': attentionMaskTensor,
      'token_type_ids': tokenTypeIdsTensor,
    };

    final runOptions = OrtRunOptions();
    final outputs = await _session!.run(inputs, options: runOptions);
    final OrtValue? sentenceEmbeddingTensor = outputs['sentence_embedding'];

    if (sentenceEmbeddingTensor == null) {
      throw Exception("Model did not output 'sentence_embedding'");
    }

    final embeddings = (await sentenceEmbeddingTensor.asFlattenedList())
        .cast<double>();

    await inputIdsTensor.dispose();
    await attentionMaskTensor.dispose();
    await tokenTypeIdsTensor.dispose();
    await sentenceEmbeddingTensor.dispose();
    for (var value in outputs.values) {
      await value.dispose();
    }

    return embeddings;
  }

  static double cosineSimilarity(List<double> vectorA, List<double> vectorB) {
    if (vectorA.length != vectorB.length) {
      throw ArgumentError("Vectors must have the same length.");
    }

    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < vectorA.length; i++) {
      dotProduct += vectorA[i] * vectorB[i];
      normA += vectorA[i] * vectorA[i];
      normB += vectorB[i] * vectorB[i];
    }

    // Prevent division by zero if a vector is completely empty (all 0s)
    if (normA == 0.0 || normB == 0.0) {
      return 0.0;
    }

    return dotProduct / (sqrt(normA) * sqrt(normB));
  }

  /// Calculates the Cosine Distance between two vectors.
  /// Returns a value between 0.0 and 2.0. Lower is more similar.
  double cosineDistance(List<double> vectorA, List<double> vectorB) {
    return 1.0 - cosineSimilarity(vectorA, vectorB);
  }

  void dispose() {
    _session?.close();
  }
}
