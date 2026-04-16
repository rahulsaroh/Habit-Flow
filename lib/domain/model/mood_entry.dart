import 'package:equatable/equatable.dart';

enum MoodType {
  awful,
  bad,
  okay,
  good,
  amazing;

  String get emoji {
    switch (this) {
      case MoodType.awful:
        return '😞';
      case MoodType.bad:
        return '😕';
      case MoodType.okay:
        return '😐';
      case MoodType.good:
        return '😊';
      case MoodType.amazing:
        return '🤩';
    }
  }

  String get label {
    switch (this) {
      case MoodType.awful:
        return 'Awful';
      case MoodType.bad:
        return 'Bad';
      case MoodType.okay:
        return 'Okay';
      case MoodType.good:
        return 'Good';
      case MoodType.amazing:
        return 'Amazing';
    }
  }

  String get color {
    switch (this) {
      case MoodType.awful:
        return '#F44336';
      case MoodType.bad:
        return '#FF7043';
      case MoodType.okay:
        return '#FFB300';
      case MoodType.good:
        return '#4CAF82';
      case MoodType.amazing:
        return '#7C6FCD';
    }
  }

  int get score => index + 1;
}

class MoodEntry extends Equatable {
  final String id;
  final String date;
  final MoodType mood;
  final String note;
  final List<String> activityTags;
  final DateTime createdAt;

  const MoodEntry({
    required this.id,
    required this.date,
    required this.mood,
    this.note = '',
    this.activityTags = const [],
    required this.createdAt,
  });

  MoodEntry copyWith({
    String? id,
    String? date,
    MoodType? mood,
    String? note,
    List<String>? activityTags,
    DateTime? createdAt,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      mood: mood ?? this.mood,
      note: note ?? this.note,
      activityTags: activityTags ?? this.activityTags,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date,
      'mood': mood.index,
      'note': note,
      'activityTags': activityTags.join(','),
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory MoodEntry.fromJson(Map<String, dynamic> json) {
    return MoodEntry(
      id: json['id'] as String,
      date: json['date'] as String,
      mood: MoodType.values[json['mood'] as int],
      note: json['note'] as String? ?? '',
      activityTags: (json['activityTags'] as String?)
              ?.split(',')
              .where((s) => s.isNotEmpty)
              .toList() ??
          [],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
    );
  }

  @override
  List<Object?> get props => [id, date, mood, note, activityTags, createdAt];
}