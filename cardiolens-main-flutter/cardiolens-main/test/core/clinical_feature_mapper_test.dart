import 'package:cardiolens/core/utils/clinical_feature_mapper.dart';
import 'package:cardiolens/core/utils/date_formatter.dart';
import 'package:cardiolens/features/assessment/data/models/assessment_input.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClinicalFeatureMapper', () {
    test('encodes all 13 clinical parameters to exact OpenAPI PredictionRequest',
        () {
      final json = ClinicalFeatureMapper.toPredictionRequestJson(
        AssessmentInput.sampleHighRisk,
      );

      expect(json.keys.length, 13);
      expect(json['age'], 58.0);
      expect(json['sex'], 1);
      expect(json['cp'], 4);
      expect(json['trestbps'], 148.0);
      expect(json['chol'], 190.0);
      expect(json['fbs'], 0);
      expect(json['restecg'], 0);
      expect(json['thalach'], 112.0);
      expect(json['exang'], 1);
      expect(json['oldpeak'], 2.3);
      expect(json['slope'], 2);
      expect(json['ca'], 2);
      expect(json['thal'], 7);
    });

    test('round-trips AssessmentInput -> JSON -> AssessmentInput accurately',
        () {
      const original = AssessmentInput(
        ageText: '52',
        sex: 'Woman',
        chestPainType: 'Atypical Angina',
        restingBpText: '125',
        cholesterolText: '220',
        fastingSugarOver120: 'Yes',
        restingEcg: 'ST-T Wave Abnormality',
        maxHeartRateText: '160',
        exerciseAngina: 'No',
        stDepressionText: '1.1',
        stSlope: 'Downsloping',
        majorVessels: '0',
        thalassemia: 'Fixed Defect',
      );

      final encoded = ClinicalFeatureMapper.toPredictionRequestJson(original);
      final decoded = ClinicalFeatureMapper.fromInputDataJson(encoded);

      expect(decoded, original);
    });

    test('maps API field names to UI validation keys and human labels', () {
      expect(ClinicalFeatureMapper.apiFieldToFormKey('cp'), 'chestPainType');
      expect(ClinicalFeatureMapper.apiFieldToFormKey('trestbps'), 'restingBp');
      expect(ClinicalFeatureMapper.apiFieldToFormKey('oldpeak'), 'stDepression');
      expect(ClinicalFeatureMapper.humanizeFeatureName('thalach'), 'Max heart rate');
      expect(ClinicalFeatureMapper.humanizeFeatureName('ca'), 'Major vessels');
    });
  });

  group('DateFormatter', () {
    test('formats patient ID labels and extracts digits-only query', () {
      expect(DateFormatter.formatPatientLabel('1038'), 'Patient #1038');
      expect(DateFormatter.formatPatientLabel('Patient #1038'), 'Patient #1038');
      expect(DateFormatter.extractDigitsOnly('Patient #1042'), '1042');
      expect(DateFormatter.extractDigitsOnly('abc'), isNull);
    });

    test('formats relative timestamps', () {
      final now = DateTime(2026, 12, 7, 14, 0);
      expect(
        DateFormatter.formatRelativeTimestamp(DateTime(2026, 12, 7, 9, 5), now: now),
        'Today 09:05',
      );
      expect(
        DateFormatter.formatRelativeTimestamp(DateTime(2026, 12, 6, 10, 0), now: now),
        'Yesterday',
      );
      expect(
        DateFormatter.formatRelativeTimestamp(DateTime(2026, 12, 4, 10, 0), now: now),
        '3 days ago',
      );
    });
  });
}
