/// A stored NFC-e receipt (model 65); only the 44-digit access key is kept,
/// never the full QR URL (LGPD).
library;

/// A fiscal receipt (NFC-e, model 65) fetched from the state SEFAZ portal.
///
/// Only the 44-digit access key is stored — never the full QR URL, which can
/// carry the consumer's CPF in `cDest`/`idDest` (LGPD).
class Receipt {
  /// Creates a receipt row.
  const Receipt({
    required this.chaveAcesso,
    required this.uf,
    this.storeCnpj,
    this.storeName,
    this.emittedAt,
    this.total,
    this.status = 'pending_fetch',
    this.rawSource,
    this.errorMessage,
    this.fetchedAt,
    this.inventoryId,
  });

  /// Creates a receipt from a SQLite row.
  factory Receipt.fromMap(Map<String, Object?> map) => Receipt(
    chaveAcesso: map['chave_acesso']! as String,
    uf: map['uf']! as String,
    storeCnpj: map['store_cnpj'] as String?,
    storeName: map['store_name'] as String?,
    emittedAt: map['emitted_at'] as int?,
    total: (map['total'] as num?)?.toDouble(),
    status: map['status'] as String? ?? 'pending_fetch',
    rawSource: map['raw_source'] as String?,
    errorMessage: map['error_message'] as String?,
    fetchedAt: map['fetched_at'] as int?,
    inventoryId: map['inventory_id'] as int?,
  );

  /// The 44-digit NFC-e access key (primary key).
  final String chaveAcesso;

  /// Issuing state (UF) derived from the first two key digits, e.g. 'SP'.
  final String uf;

  /// Store CNPJ from `emit/CNPJ`.
  final String? storeCnpj;

  /// Store name from `emit/xFant` or `emit/xNome`.
  final String? storeName;

  /// Emission timestamp (epoch ms) from `dhEmi`.
  final int? emittedAt;

  /// Invoice total (`vNF`).
  final double? total;

  /// Lifecycle: `pending_fetch` | `fetched` | `imported` | `error`.
  final String status;

  /// Where the data came from: `qr` | `xml`.
  final String? rawSource;

  /// Last fetch/parse error (a short reason code, never the key or URL).
  final String? errorMessage;

  /// When the receipt was successfully fetched (epoch ms).
  final int? fetchedAt;

  /// Pantry the receipt was imported into, if any.
  final int? inventoryId;

  /// Converts to a SQLite row.
  Map<String, Object?> toMap() => {
    'chave_acesso': chaveAcesso,
    'uf': uf,
    'store_cnpj': storeCnpj,
    'store_name': storeName,
    'emitted_at': emittedAt,
    'total': total,
    'status': status,
    'raw_source': rawSource,
    'error_message': errorMessage,
    'fetched_at': fetchedAt,
    'inventory_id': inventoryId,
  };

  /// A copy with selected fields replaced.
  Receipt copyWith({
    String? storeCnpj,
    String? storeName,
    int? emittedAt,
    double? total,
    String? status,
    String? rawSource,
    String? errorMessage,
    int? fetchedAt,
    int? inventoryId,
  }) => Receipt(
    chaveAcesso: chaveAcesso,
    uf: uf,
    storeCnpj: storeCnpj ?? this.storeCnpj,
    storeName: storeName ?? this.storeName,
    emittedAt: emittedAt ?? this.emittedAt,
    total: total ?? this.total,
    status: status ?? this.status,
    rawSource: rawSource ?? this.rawSource,
    errorMessage: errorMessage ?? this.errorMessage,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    inventoryId: inventoryId ?? this.inventoryId,
  );
}
