/// A named pantry (inventory), e.g.
/// 'Home' or 'Work'.
library;

/// A named pantry (inventory), for example 'Home' or 'Work'.
class Pantry {
  /// Creates a pantry.
  const Pantry({required this.id, required this.name, required this.createdAt});

  /// Creates a pantry from a SQLite row.
  factory Pantry.fromMap(Map<String, Object?> map) => Pantry(
    id: map['id']! as int,
    name: map['name']! as String,
    createdAt: map['created_at']! as int,
  );

  /// Database id of the pantry.
  final int id;

  /// Display name of the pantry.
  final String name;

  /// Unix epoch milliseconds of when the pantry was created.
  final int createdAt;

  /// Converts the pantry to a SQLite row (without the id when inserting).
  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'created_at': createdAt,
  };
}
