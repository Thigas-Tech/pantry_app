// This is a generated file - do not edit.
//
// Generated from product_cache.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names

import 'dart:core' as $core;

import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// CachedProduct is the protobuf payload stored in the `payload` BLOB column
/// of the `products` SQLite table. It mirrors the columnar fields so the cache
/// can be served even when the row was written before the protobuf migration,
/// and it carries the HTTP `etag` so the future gRPC backend / OFF proxy can
/// revalidate without refetching unchanged data.
///
/// Regenerate the Dart classes after editing this file with:
///   nix develop .#ci --command ./tool/gen_protos.sh
class CachedProduct extends $pb.GeneratedMessage {
  factory CachedProduct({
    $core.String? barcode,
    $core.String? name,
    $core.String? brand,
    $core.String? imageUrl,
    $core.String? category,
    $core.String? quantity,
    $core.String? ingredients,
    $core.String? servingSize,
    $core.double? energyKcal,
    $core.double? proteinG,
    $core.double? carbsG,
    $core.double? fatG,
    $core.double? fiberG,
    $core.double? saltG,
    $core.String? nutriscoreGrade,
    $core.String? source,
    $fixnum.Int64? lastSynced,
    $core.String? etag,
  }) {
    final result = create();
    if (barcode != null) result.barcode = barcode;
    if (name != null) result.name = name;
    if (brand != null) result.brand = brand;
    if (imageUrl != null) result.imageUrl = imageUrl;
    if (category != null) result.category = category;
    if (quantity != null) result.quantity = quantity;
    if (ingredients != null) result.ingredients = ingredients;
    if (servingSize != null) result.servingSize = servingSize;
    if (energyKcal != null) result.energyKcal = energyKcal;
    if (proteinG != null) result.proteinG = proteinG;
    if (carbsG != null) result.carbsG = carbsG;
    if (fatG != null) result.fatG = fatG;
    if (fiberG != null) result.fiberG = fiberG;
    if (saltG != null) result.saltG = saltG;
    if (nutriscoreGrade != null) result.nutriscoreGrade = nutriscoreGrade;
    if (source != null) result.source = source;
    if (lastSynced != null) result.lastSynced = lastSynced;
    if (etag != null) result.etag = etag;
    return result;
  }

  CachedProduct._();

  factory CachedProduct.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromBuffer(data, registry);
  factory CachedProduct.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      create()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'CachedProduct',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'pantry'),
      createEmptyInstance: create)
    ..aOS(1, _omitFieldNames ? '' : 'barcode')
    ..aOS(2, _omitFieldNames ? '' : 'name')
    ..aOS(3, _omitFieldNames ? '' : 'brand')
    ..aOS(4, _omitFieldNames ? '' : 'imageUrl')
    ..aOS(5, _omitFieldNames ? '' : 'category')
    ..aOS(6, _omitFieldNames ? '' : 'quantity')
    ..aOS(7, _omitFieldNames ? '' : 'ingredients')
    ..aOS(8, _omitFieldNames ? '' : 'servingSize')
    ..a<$core.double>(
        9, _omitFieldNames ? '' : 'energyKcal', $pb.PbFieldType.OD)
    ..a<$core.double>(10, _omitFieldNames ? '' : 'proteinG', $pb.PbFieldType.OD)
    ..a<$core.double>(11, _omitFieldNames ? '' : 'carbsG', $pb.PbFieldType.OD)
    ..a<$core.double>(12, _omitFieldNames ? '' : 'fatG', $pb.PbFieldType.OD)
    ..a<$core.double>(13, _omitFieldNames ? '' : 'fiberG', $pb.PbFieldType.OD)
    ..a<$core.double>(14, _omitFieldNames ? '' : 'saltG', $pb.PbFieldType.OD)
    ..aOS(15, _omitFieldNames ? '' : 'nutriscoreGrade')
    ..aOS(16, _omitFieldNames ? '' : 'source')
    ..aInt64(17, _omitFieldNames ? '' : 'lastSynced')
    ..aOS(18, _omitFieldNames ? '' : 'etag')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CachedProduct clone() => CachedProduct()..mergeFromMessage(this);
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  CachedProduct copyWith(void Function(CachedProduct) updates) =>
      super.copyWith((message) => updates(message as CachedProduct))
          as CachedProduct;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  static CachedProduct create() => CachedProduct._();
  @$core.override
  CachedProduct createEmptyInstance() => create();
  static $pb.PbList<CachedProduct> createRepeated() =>
      $pb.PbList<CachedProduct>();
  @$core.pragma('dart2js:noInline')
  static CachedProduct getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<CachedProduct>(create);
  static CachedProduct? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get barcode => $_getSZ(0);
  @$pb.TagNumber(1)
  set barcode($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasBarcode() => $_has(0);
  @$pb.TagNumber(1)
  void clearBarcode() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.String get name => $_getSZ(1);
  @$pb.TagNumber(2)
  set name($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasName() => $_has(1);
  @$pb.TagNumber(2)
  void clearName() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.String get brand => $_getSZ(2);
  @$pb.TagNumber(3)
  set brand($core.String value) => $_setString(2, value);
  @$pb.TagNumber(3)
  $core.bool hasBrand() => $_has(2);
  @$pb.TagNumber(3)
  void clearBrand() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.String get imageUrl => $_getSZ(3);
  @$pb.TagNumber(4)
  set imageUrl($core.String value) => $_setString(3, value);
  @$pb.TagNumber(4)
  $core.bool hasImageUrl() => $_has(3);
  @$pb.TagNumber(4)
  void clearImageUrl() => $_clearField(4);

  @$pb.TagNumber(5)
  $core.String get category => $_getSZ(4);
  @$pb.TagNumber(5)
  set category($core.String value) => $_setString(4, value);
  @$pb.TagNumber(5)
  $core.bool hasCategory() => $_has(4);
  @$pb.TagNumber(5)
  void clearCategory() => $_clearField(5);

  @$pb.TagNumber(6)
  $core.String get quantity => $_getSZ(5);
  @$pb.TagNumber(6)
  set quantity($core.String value) => $_setString(5, value);
  @$pb.TagNumber(6)
  $core.bool hasQuantity() => $_has(5);
  @$pb.TagNumber(6)
  void clearQuantity() => $_clearField(6);

  @$pb.TagNumber(7)
  $core.String get ingredients => $_getSZ(6);
  @$pb.TagNumber(7)
  set ingredients($core.String value) => $_setString(6, value);
  @$pb.TagNumber(7)
  $core.bool hasIngredients() => $_has(6);
  @$pb.TagNumber(7)
  void clearIngredients() => $_clearField(7);

  @$pb.TagNumber(8)
  $core.String get servingSize => $_getSZ(7);
  @$pb.TagNumber(8)
  set servingSize($core.String value) => $_setString(7, value);
  @$pb.TagNumber(8)
  $core.bool hasServingSize() => $_has(7);
  @$pb.TagNumber(8)
  void clearServingSize() => $_clearField(8);

  @$pb.TagNumber(9)
  $core.double get energyKcal => $_getN(8);
  @$pb.TagNumber(9)
  set energyKcal($core.double value) => $_setDouble(8, value);
  @$pb.TagNumber(9)
  $core.bool hasEnergyKcal() => $_has(8);
  @$pb.TagNumber(9)
  void clearEnergyKcal() => $_clearField(9);

  @$pb.TagNumber(10)
  $core.double get proteinG => $_getN(9);
  @$pb.TagNumber(10)
  set proteinG($core.double value) => $_setDouble(9, value);
  @$pb.TagNumber(10)
  $core.bool hasProteinG() => $_has(9);
  @$pb.TagNumber(10)
  void clearProteinG() => $_clearField(10);

  @$pb.TagNumber(11)
  $core.double get carbsG => $_getN(10);
  @$pb.TagNumber(11)
  set carbsG($core.double value) => $_setDouble(10, value);
  @$pb.TagNumber(11)
  $core.bool hasCarbsG() => $_has(10);
  @$pb.TagNumber(11)
  void clearCarbsG() => $_clearField(11);

  @$pb.TagNumber(12)
  $core.double get fatG => $_getN(11);
  @$pb.TagNumber(12)
  set fatG($core.double value) => $_setDouble(11, value);
  @$pb.TagNumber(12)
  $core.bool hasFatG() => $_has(11);
  @$pb.TagNumber(12)
  void clearFatG() => $_clearField(12);

  @$pb.TagNumber(13)
  $core.double get fiberG => $_getN(12);
  @$pb.TagNumber(13)
  set fiberG($core.double value) => $_setDouble(12, value);
  @$pb.TagNumber(13)
  $core.bool hasFiberG() => $_has(12);
  @$pb.TagNumber(13)
  void clearFiberG() => $_clearField(13);

  @$pb.TagNumber(14)
  $core.double get saltG => $_getN(13);
  @$pb.TagNumber(14)
  set saltG($core.double value) => $_setDouble(13, value);
  @$pb.TagNumber(14)
  $core.bool hasSaltG() => $_has(13);
  @$pb.TagNumber(14)
  void clearSaltG() => $_clearField(14);

  @$pb.TagNumber(15)
  $core.String get nutriscoreGrade => $_getSZ(14);
  @$pb.TagNumber(15)
  set nutriscoreGrade($core.String value) => $_setString(14, value);
  @$pb.TagNumber(15)
  $core.bool hasNutriscoreGrade() => $_has(14);
  @$pb.TagNumber(15)
  void clearNutriscoreGrade() => $_clearField(15);

  /// 'api' for OFF-fetched products, 'manual' for user-created ones.
  @$pb.TagNumber(16)
  $core.String get source => $_getSZ(15);
  @$pb.TagNumber(16)
  set source($core.String value) => $_setString(15, value);
  @$pb.TagNumber(16)
  $core.bool hasSource() => $_has(15);
  @$pb.TagNumber(16)
  void clearSource() => $_clearField(16);

  /// Unix epoch millis of the last successful sync with the remote source.
  @$pb.TagNumber(17)
  $fixnum.Int64 get lastSynced => $_getI64(16);
  @$pb.TagNumber(17)
  set lastSynced($fixnum.Int64 value) => $_setInt64(16, value);
  @$pb.TagNumber(17)
  $core.bool hasLastSynced() => $_has(16);
  @$pb.TagNumber(17)
  void clearLastSynced() => $_clearField(17);

  /// HTTP ETag of the last OFF response for this product (may be empty).
  @$pb.TagNumber(18)
  $core.String get etag => $_getSZ(17);
  @$pb.TagNumber(18)
  set etag($core.String value) => $_setString(17, value);
  @$pb.TagNumber(18)
  $core.bool hasEtag() => $_has(17);
  @$pb.TagNumber(18)
  void clearEtag() => $_clearField(18);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
