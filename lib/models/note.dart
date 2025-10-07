import 'dart:convert';  // Cho json

class Note {
  final String id;
  final String title;
  final String description;
  final DateTime dateTime;
  final String category; // 'Office' hoặc 'Home'
  bool isFavorite;

  Note({
    required this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    required this.category,
    this.isFavorite = false,
  });

  Note copyWith({
    String? title,
    String? description,
    DateTime? dateTime,
    bool? isFavorite,
  }) {
    return Note(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      dateTime: dateTime ?? this.dateTime,
      category: category,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }

  // Serialize thành JSON Map
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'dateTime': dateTime.toIso8601String(),
    'category': category,
    'isFavorite': isFavorite,
  };

  // Deserialize từ JSON Map - Fix: Handle null an toàn
  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] ?? '',  // Null → empty string
    title: json['title'] ?? '',  // Fix: Null → empty string
    description: json['description'] ?? '',  // Fix: Null → empty string
    dateTime: DateTime.tryParse(json['dateTime'] ?? '') ?? DateTime.now(),  // Fix: Null → now
    category: json['category'] ?? 'Home',  // Fix: Null → default 'Home'
    isFavorite: json['isFavorite'] ?? false,
  );
}

// Helper để convert list Note <-> JSON string
List<Note> notesFromJson(String str) =>
    List<Note>.from(json.decode(str).map((x) => Note.fromJson(x)));

String notesToJson(List<Note> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));