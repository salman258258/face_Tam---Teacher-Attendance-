import 'dart:math' as math;

class MathUtils {
  /// Calculates Euclidean distance between two vectors
  static double euclideanDistance(List<double> vector1, List<double> vector2) {
    if (vector1.length != vector2.length) {
      throw Exception('Vectors must have the same length');
    }
    
    double sum = 0.0;
    for (int i = 0; i < vector1.length; i++) {
      double diff = vector1[i] - vector2[i];
      sum += diff * diff;
    }
    
    return math.sqrt(sum);
  }

  /// Calculates cosine similarity between two vectors (0 to 1, where 1 is identical)
  static double cosineSimilarity(List<double> vector1, List<double> vector2) {
    if (vector1.length != vector2.length) {
      throw Exception('Vectors must have the same length');
    }

    double dotProduct = 0.0;
    double magnitude1 = 0.0;
    double magnitude2 = 0.0;

    for (int i = 0; i < vector1.length; i++) {
      dotProduct += vector1[i] * vector2[i];
      magnitude1 += vector1[i] * vector1[i];
      magnitude2 += vector2[i] * vector2[i];
    }

    magnitude1 = math.sqrt(magnitude1);
    magnitude2 = math.sqrt(magnitude2);

    if (magnitude1 == 0.0 || magnitude2 == 0.0) {
      return 0.0;
    }

    return dotProduct / (magnitude1 * magnitude2);
  }

  /// Normalizes a vector to unit length
  static List<double> normalizeVector(List<double> vector) {
    double magnitude = math.sqrt(
      vector.fold(0.0, (sum, val) => sum + val * val),
    );

    if (magnitude == 0.0) {
      return List.from(vector);
    }

    return vector.map((val) => val / magnitude).toList().cast<double>();
  }

  /// Calculates average of embeddings for multi-photo registration
  static List<double> averageEmbeddings(List<List<double>> embeddings) {
    if (embeddings.isEmpty) {
      throw Exception('At least one embedding is required');
    }

    int length = embeddings[0].length;
    List<double> average = List.filled(length, 0.0);

    for (var embedding in embeddings) {
      if (embedding.length != length) {
        throw Exception('All embeddings must have the same length');
      }
      for (int i = 0; i < length; i++) {
        average[i] += embedding[i];
      }
    }

    for (int i = 0; i < length; i++) {
      average[i] /= embeddings.length;
    }

    return average;
  }

  /// Converts similarity score to percentage (for UI display)
  static double similarityToPercentage(double similarity) {
    return (similarity * 100).clamp(0.0, 100.0);
  }

  /// Checks if two embeddings match based on threshold
  /// threshold typically ranges from 0.4 (strict) to 0.6 (lenient)
  static bool isMatching(
    List<double> embedding1,
    List<double> embedding2, {
    double threshold = 0.5,
  }) {
    double similarity = cosineSimilarity(embedding1, embedding2);
    return similarity >= threshold;
  }
}
