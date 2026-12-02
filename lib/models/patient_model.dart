class PatientModel {
  String? id;
  String name;
  String patientNumber;
  String date;
  String comments;
  double weight;
  double height;
  int age;
  String gender;
  double stressFactor;
  double activityFactor;

  PatientModel({
    this.id,
    required this.name,
    required this.patientNumber,
    required this.date,
    required this.comments,
    required this.weight,
    required this.height,
    required this.age,
    required this.gender,
    required this.stressFactor,
    required this.activityFactor,
  });
}