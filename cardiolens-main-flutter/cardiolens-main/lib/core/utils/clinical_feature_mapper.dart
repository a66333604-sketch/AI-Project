import '../../features/assessment/data/models/assessment_input.dart';

/// Strict two-way mapper between CardioLens UI clinical labels and the
/// CardioLens OpenAPI 3.1.0 `PredictionRequest` / `AssessmentDetail.input_data` schema.
abstract final class ClinicalFeatureMapper {
  // ── UI -> API enum encodings ──────────────────────────────────────────────

  static int encodeSex(String? sex) => switch (sex) {
        'Woman' => 0,
        'Man' => 1,
        _ => throw ArgumentError.value(sex, 'sex', 'Unsupported sex option'),
      };

  static int encodeChestPain(String? cp) => switch (cp) {
        'Typical Angina' => 1,
        'Atypical Angina' => 2,
        'Non-anginal Pain' => 3,
        'Asymptomatic' => 4,
        _ => throw ArgumentError.value(cp, 'cp', 'Unsupported chest pain type'),
      };

  static int encodeYesNo(String? value) => switch (value) {
        'No' => 0,
        'Yes' => 1,
        _ => throw ArgumentError.value(value, 'value', 'Expected Yes or No'),
      };

  static int encodeRestingEcg(String? ecg) => switch (ecg) {
        'Normal' => 0,
        'ST-T Wave Abnormality' => 1,
        'Left Ventricular Hypertrophy' => 2,
        _ => throw ArgumentError.value(ecg, 'restecg', 'Unsupported ECG value'),
      };

  static int encodeStSlope(String? slope) => switch (slope) {
        'Upsloping' => 1,
        'Flat' => 2,
        'Downsloping' => 3,
        _ => throw ArgumentError.value(slope, 'slope', 'Unsupported ST slope'),
      };

  static int encodeMajorVessels(String? ca) {
    final parsed = int.tryParse((ca ?? '').trim());
    if (parsed == null || parsed < 0 || parsed > 3) {
      throw ArgumentError.value(ca, 'ca', 'Expected major vessels 0..3');
    }
    return parsed;
  }

  static int encodeThalassemia(String? thal) => switch (thal) {
        'Normal' => 3,
        'Fixed Defect' => 6,
        'Reversible Defect' => 7,
        _ => throw ArgumentError.value(thal, 'thal', 'Unsupported thalassemia'),
      };

  /// Encodes a validated [AssessmentInput] to the exact 13-key JSON body
  /// required by `POST /api/predict` (`additionalProperties: false`).
  static Map<String, dynamic> toPredictionRequestJson(AssessmentInput input) {
    return <String, dynamic>{
      'age': double.parse(input.ageText.trim()),
      'sex': encodeSex(input.sex),
      'cp': encodeChestPain(input.chestPainType),
      'trestbps': double.parse(input.restingBpText.trim()),
      'chol': double.parse(input.cholesterolText.trim()),
      'fbs': encodeYesNo(input.fastingSugarOver120),
      'restecg': encodeRestingEcg(input.restingEcg),
      'thalach': double.parse(input.maxHeartRateText.trim()),
      'exang': encodeYesNo(input.exerciseAngina),
      'oldpeak': double.parse(input.stDepressionText.trim().replaceAll(' ', '')),
      'slope': encodeStSlope(input.stSlope),
      'ca': encodeMajorVessels(input.majorVessels),
      'thal': encodeThalassemia(input.thalassemia),
    };
  }

  // ── API -> UI enum decodings ──────────────────────────────────────────────

  static String? decodeSex(num? value) => switch (value?.toInt()) {
        0 => 'Woman',
        1 => 'Man',
        _ => null,
      };

  static String? decodeChestPain(num? value) => switch (value?.toInt()) {
        1 => 'Typical Angina',
        2 => 'Atypical Angina',
        3 => 'Non-anginal Pain',
        4 => 'Asymptomatic',
        _ => null,
      };

  static String? decodeYesNo(num? value) => switch (value?.toInt()) {
        0 => 'No',
        1 => 'Yes',
        _ => null,
      };

  static String? decodeRestingEcg(num? value) => switch (value?.toInt()) {
        0 => 'Normal',
        1 => 'ST-T Wave Abnormality',
        2 => 'Left Ventricular Hypertrophy',
        _ => null,
      };

  static String? decodeStSlope(num? value) => switch (value?.toInt()) {
        1 => 'Upsloping',
        2 => 'Flat',
        3 => 'Downsloping',
        _ => null,
      };

  static String? decodeMajorVessels(num? value) {
    final i = value?.toInt();
    if (i == null || i < 0 || i > 3) return null;
    return '$i';
  }

  static String? decodeThalassemia(num? value) => switch (value?.toInt()) {
        3 => 'Normal',
        6 => 'Fixed Defect',
        7 => 'Reversible Defect',
        _ => null,
      };

  /// Reconstructs an [AssessmentInput] from `AssessmentDetail.input_data`.
  static AssessmentInput fromInputDataJson(Map<String, dynamic> raw) {
    num? readNum(String key) {
      final v = raw[key];
      if (v is num) return v;
      if (v is String) return num.tryParse(v);
      return null;
    }

    String formatIntOrNum(num? value) {
      if (value == null) return '';
      if (value == value.roundToDouble()) return value.toInt().toString();
      return value.toString();
    }

    String formatDecimal(num? value) {
      if (value == null) return '';
      return value.toString();
    }

    return AssessmentInput(
      ageText: formatIntOrNum(readNum('age')),
      sex: decodeSex(readNum('sex')),
      chestPainType: decodeChestPain(readNum('cp')),
      restingBpText: formatIntOrNum(readNum('trestbps')),
      cholesterolText: formatIntOrNum(readNum('chol')),
      fastingSugarOver120: decodeYesNo(readNum('fbs')),
      restingEcg: decodeRestingEcg(readNum('restecg')),
      maxHeartRateText: formatIntOrNum(readNum('thalach')),
      exerciseAngina: decodeYesNo(readNum('exang')),
      stDepressionText: formatDecimal(readNum('oldpeak')),
      stSlope: decodeStSlope(readNum('slope')),
      majorVessels: decodeMajorVessels(readNum('ca')),
      thalassemia: decodeThalassemia(readNum('thal')),
    );
  }

  // ── Feature display names & values (for SHAP & Global Importance) ─────────

  static String humanizeFeatureName(String apiFeature) => switch (apiFeature) {
        'age' => 'Age',
        'sex' => 'Sex',
        'cp' => 'Chest pain type',
        'trestbps' => 'Resting BP',
        'chol' => 'Cholesterol',
        'fbs' => 'Fasting sugar > 120',
        'restecg' => 'Resting ECG',
        'thalach' => 'Max heart rate',
        'exang' => 'Exercise angina',
        'oldpeak' => 'ST depression',
        'slope' => 'ST slope',
        'ca' => 'Major vessels',
        'thal' => 'Thalassemia',
        _ => apiFeature,
      };

  static String displayValueForFeature(String apiFeature, AssessmentInput input) {
    return switch (apiFeature) {
      'age' => input.ageText.isEmpty ? '-' : '${input.ageText} yrs',
      'sex' => input.sex ?? '-',
      'cp' => input.chestPainType ?? '-',
      'trestbps' => input.restingBpText.isEmpty ? '-' : '${input.restingBpText} mm Hg',
      'chol' => input.cholesterolText.isEmpty ? '-' : '${input.cholesterolText} mg/dl',
      'fbs' => input.fastingSugarOver120 ?? '-',
      'restecg' => input.restingEcg ?? '-',
      'thalach' => input.maxHeartRateText.isEmpty ? '-' : '${input.maxHeartRateText} bpm',
      'exang' => input.exerciseAngina ?? '-',
      'oldpeak' => input.stDepressionText.isEmpty ? '-' : input.stDepressionText,
      'slope' => input.stSlope ?? '-',
      'ca' => input.majorVessels ?? '-',
      'thal' => input.thalassemia ?? '-',
      _ => '-',
    };
  }

  /// Maps API validation field keys from FastAPI `422` errors to the UI
  /// `AssessmentInput.validate()` error keys.
  static String apiFieldToFormKey(String apiField) => switch (apiField) {
        'age' => 'age',
        'sex' => 'sex',
        'cp' => 'chestPainType',
        'trestbps' => 'restingBp',
        'chol' => 'cholesterol',
        'fbs' => 'fastingSugar',
        'restecg' => 'restingEcg',
        'thalach' => 'maxHeartRate',
        'exang' => 'exerciseAngina',
        'oldpeak' => 'stDepression',
        'slope' => 'stSlope',
        'ca' => 'majorVessels',
        'thal' => 'thalassemia',
        _ => apiField,
      };
}
