import 'package:equatable/equatable.dart';

/// All 13 clinical parameters from the CardioLens New Assessment Form.
/// Pure Dart immutable model safe to pass across Dart Isolates.
class AssessmentInput extends Equatable {
  const AssessmentInput({
    this.ageText = '',
    this.sex,
    this.chestPainType,
    this.restingBpText = '',
    this.cholesterolText = '',
    this.fastingSugarOver120,
    this.restingEcg,
    this.maxHeartRateText = '',
    this.exerciseAngina,
    this.stDepressionText = '',
    this.stSlope,
    this.majorVessels,
    this.thalassemia,
  });

  final String ageText;
  final String? sex;
  final String? chestPainType;
  final String restingBpText;
  final String cholesterolText;
  final String? fastingSugarOver120;
  final String? restingEcg;
  final String maxHeartRateText;
  final String? exerciseAngina;
  final String stDepressionText;
  final String? stSlope;
  final String? majorVessels;
  final String? thalassemia;

  static const List<String> sexOptions = ['Man', 'Woman'];
  static const List<String> chestPainOptions = [
    'Typical Angina',
    'Atypical Angina',
    'Non-anginal Pain',
    'Asymptomatic',
  ];
  static const List<String> yesNoOptions = ['No', 'Yes'];
  static const List<String> restingEcgOptions = [
    'Normal',
    'ST-T Wave Abnormality',
    'Left Ventricular Hypertrophy',
  ];
  static const List<String> stSlopeOptions = [
    'Upsloping',
    'Flat',
    'Downsloping',
  ];
  static const List<String> majorVesselsOptions = ['0', '1', '2', '3'];
  static const List<String> thalassemiaOptions = [
    'Normal',
    'Fixed Defect',
    'Reversible Defect',
  ];

  int? get age => int.tryParse(ageText.trim());
  int? get restingBp => int.tryParse(restingBpText.trim());
  int? get cholesterol => int.tryParse(cholesterolText.trim());
  int? get maxHeartRate => int.tryParse(maxHeartRateText.trim());
  double? get stDepression =>
      double.tryParse(stDepressionText.trim().replaceAll(' ', ''));

  /// Validates all 13 clinical fields using the exact clinical bounds in Figma.
  Map<String, String> validate() {
    final errors = <String, String>{};

    final parsedAge = age;
    if (parsedAge == null || parsedAge < 0 || parsedAge > 120) {
      errors['age'] = 'Enter an age from 0 to 120';
    }
    if (sex == null || sex!.isEmpty) {
      errors['sex'] = 'Select sex';
    }
    if (chestPainType == null || chestPainType!.isEmpty) {
      errors['chestPainType'] = 'Select a chest pain type';
    }
    final parsedBp = restingBp;
    if (parsedBp == null || parsedBp < 80 || parsedBp > 220) {
      errors['restingBp'] = 'Use 80 to 220 mm Hg';
    }
    final parsedChol = cholesterol;
    if (parsedChol == null || parsedChol < 100 || parsedChol > 600) {
      errors['cholesterol'] = 'Use 100 to 600 mg/dl';
    }
    if (fastingSugarOver120 == null || fastingSugarOver120!.isEmpty) {
      errors['fastingSugar'] = 'Select Yes or No';
    }
    if (restingEcg == null || restingEcg!.isEmpty) {
      errors['restingEcg'] = 'Select resting ECG';
    }
    final parsedHr = maxHeartRate;
    if (parsedHr == null || parsedHr < 60 || parsedHr > 220) {
      errors['maxHeartRate'] = 'Use 60 to 220 bpm';
    }
    if (exerciseAngina == null || exerciseAngina!.isEmpty) {
      errors['exerciseAngina'] = 'Select Yes or No';
    }
    final parsedSt = stDepression;
    if (parsedSt == null || parsedSt < 0.0 || parsedSt > 6.5) {
      errors['stDepression'] = 'Use 0.0 to 6.5';
    }
    if (stSlope == null || stSlope!.isEmpty) {
      errors['stSlope'] = 'Select ST slope';
    }
    if (majorVessels == null || majorVessels!.isEmpty) {
      errors['majorVessels'] = 'Select 0 to 3';
    }
    if (thalassemia == null || thalassemia!.isEmpty) {
      errors['thalassemia'] = 'Select thalassemia';
    }

    return errors;
  }

  /// Realistic sample high-risk patient for quick demo/clinical testing.
  static const AssessmentInput sampleHighRisk = AssessmentInput(
    ageText: '58',
    sex: 'Man',
    chestPainType: 'Asymptomatic',
    restingBpText: '148',
    cholesterolText: '190',
    fastingSugarOver120: 'No',
    restingEcg: 'Normal',
    maxHeartRateText: '112',
    exerciseAngina: 'Yes',
    stDepressionText: '2.3',
    stSlope: 'Flat',
    majorVessels: '2',
    thalassemia: 'Reversible Defect',
  );

  AssessmentInput copyWith({
    String? ageText,
    String? sex,
    String? chestPainType,
    String? restingBpText,
    String? cholesterolText,
    String? fastingSugarOver120,
    String? restingEcg,
    String? maxHeartRateText,
    String? exerciseAngina,
    String? stDepressionText,
    String? stSlope,
    String? majorVessels,
    String? thalassemia,
  }) {
    return AssessmentInput(
      ageText: ageText ?? this.ageText,
      sex: sex ?? this.sex,
      chestPainType: chestPainType ?? this.chestPainType,
      restingBpText: restingBpText ?? this.restingBpText,
      cholesterolText: cholesterolText ?? this.cholesterolText,
      fastingSugarOver120: fastingSugarOver120 ?? this.fastingSugarOver120,
      restingEcg: restingEcg ?? this.restingEcg,
      maxHeartRateText: maxHeartRateText ?? this.maxHeartRateText,
      exerciseAngina: exerciseAngina ?? this.exerciseAngina,
      stDepressionText: stDepressionText ?? this.stDepressionText,
      stSlope: stSlope ?? this.stSlope,
      majorVessels: majorVessels ?? this.majorVessels,
      thalassemia: thalassemia ?? this.thalassemia,
    );
  }

  @override
  List<Object?> get props => [
        ageText,
        sex,
        chestPainType,
        restingBpText,
        cholesterolText,
        fastingSugarOver120,
        restingEcg,
        maxHeartRateText,
        exerciseAngina,
        stDepressionText,
        stSlope,
        majorVessels,
        thalassemia,
      ];
}
