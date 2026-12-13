import 'package:flutter/foundation.dart';

/// Prediction from XGBoost local inference.
@immutable
class Prediction {
  final double class0Probability;
  final String level; // low, medium, high
  final String shapScale;
  final List<Factor>? factors;

  const Prediction({
    required this.class0Probability,
    required this.level,
    required this.shapScale,
    this.factors,
  });

  factory Prediction.fromMap(Map<String, dynamic> map) {
    return Prediction(
      class0Probability: (map['class_0_probability'] as num).toDouble(),
      level: map['level'] as String,
      shapScale: map['shap_scale'] as String,
      factors: (map['factors'] as List<dynamic>?)
          ?.map((f) => Factor.fromMap(f as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// SHAP factor explanation.
@immutable
class Factor {
  final String name;
  final double contribution;
  final String direction; // increases, decreases, neutral

  const Factor({
    required this.name,
    required this.contribution,
    required this.direction,
  });

  factory Factor.fromMap(Map<String, dynamic> map) {
    return Factor(
      name: map['name'] as String,
      contribution: (map['contribution'] as num).toDouble(),
      direction: map['direction'] as String,
    );
  }
}

/// Report source: gemini or local.
enum ReportSource { gemini, local }

/// Result data from the assessment API.
@immutable
class WellbeingResultData {
  final Result result;
  final Report report;
  final Prediction? prediction;
  final String? privateGuidance;

  const WellbeingResultData({
    required this.result,
    required this.report,
    required this.prediction,
    required this.privateGuidance,
  });

  factory WellbeingResultData.fromApiResponse(Map<String, dynamic> map) {
    final result = Result.fromMap(map);
    final report = Report.fromMap(map['report'] as Map<String, dynamic>);
    Prediction? prediction;
    if (map['prediction'] != null) {
      prediction = Prediction.fromMap(
        map['prediction'] as Map<String, dynamic>,
      );
    }
    final privateGuidance = map['private_guidance'] as String?;
    return WellbeingResultData(
      result: result,
      report: report,
      prediction: prediction,
      privateGuidance: privateGuidance,
    );
  }
}

/// Result from the assessment (persisted data).
@immutable
class Result {
  final String id;
  final String catalogVersion;
  final Map<String, dynamic> indicators;
  final DateTime createdAt;

  const Result({
    required this.id,
    required this.catalogVersion,
    required this.indicators,
    required this.createdAt,
  });

  factory Result.fromMap(Map<String, dynamic> map) {
    return Result(
      id: map['id'] as String,
      catalogVersion: map['catalog_version'] as String,
      indicators: map['indicators'] as Map<String, dynamic>,
      createdAt: DateTime.parse(map['created_at'] as String).toLocal(),
    );
  }
}

/// Report with source and suggestions.
@immutable
class Report {
  final ReportSource source;
  final List<String> suggestions; // exactly 2

  const Report({required this.source, required this.suggestions});

  factory Report.fromMap(Map<String, dynamic> map) {
    final sourceStr = map['source'] as String;
    final source = ReportSource.values.byName(sourceStr);
    final suggestions = (map['suggestions'] as List<dynamic>).cast<String>();
    if (suggestions.length != 2) throw const FormatException();
    return Report(source: source, suggestions: suggestions);
  }
}
