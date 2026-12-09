/// A store (name + optional CNPJ) where the user records prices.
library;

/// A store where the user buys products (for price history).
class Store {
  /// Creates a store.
  const Store({required this.id, required this.name, this.cnpj});

  /// Creates a store from a SQLite row.
  factory Store.fromMap(Map<String, Object?> map) => Store(
    id: map['id']! as int,
    name: map['name']! as String,
    cnpj: map['cnpj'] as String?,
  );

  /// Database id.
  final int id;

  /// Display name (unique, case-insensitive).
  final String name;

  /// CNPJ when known (for example from a fiscal receipt), else null.
  final String? cnpj;

  /// Converts the store to a SQLite row (without the id on insert).
  Map<String, Object?> toMap() => {'name': name, 'cnpj': cnpj};

  /// Returns a copy of this store with the given fields replaced.
  Store copyWith({int? id, String? name, String? cnpj}) => Store(
    id: id ?? this.id,
    name: name ?? this.name,
    cnpj: cnpj ?? this.cnpj,
  );
}
