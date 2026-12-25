import '../services/skin_classifier.dart';

/// One saved scan: when it was taken, what the model said, and where the
/// photo is stored on the phone.
class ScanRecord {
  ScanRecord({
    required this.id,
    required this.createdAt,
    required this.labels,
    required this.scores,
    required this.imagePath,
    this.synced = false,
  });

  final String id;
  final DateTime createdAt;
  final List<String> labels; // always ['BCC', 'MEL', 'NEV']
  final List<double> scores; // softmax probabilities, same order
  final String imagePath; // '' when no photo is stored (e.g. restored scan)
  bool synced; // true once uploaded to Firebase

  Prediction toPrediction() => Prediction(labels, scores);

  int get topIndex => toPrediction().topIndex;
  String get topLabel => labels[topIndex];
  double get topScore => scores[topIndex];

  double scoreOf(String label) {
    final i = labels.indexOf(label);
    return i < 0 ? 0 : scores[i];
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'labels': labels,
        'scores': scores,
        'imagePath': imagePath,
        'synced': synced,
      };

  factory ScanRecord.fromJson(Map<String, dynamic> json) {
    return ScanRecord(
      id: json['id'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      labels: (json['labels'] as List).map((e) => e.toString()).toList(),
      scores: (json['scores'] as List).map((e) => (e as num).toDouble()).toList(),
      imagePath: (json['imagePath'] as String?) ?? '',
      synced: (json['synced'] as bool?) ?? false,
    );
  }
}
