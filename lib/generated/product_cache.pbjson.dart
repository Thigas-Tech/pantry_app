// This is a generated file - do not edit.
//
// Generated from product_cache.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, unused_import

import 'dart:convert' as $convert;
import 'dart:core' as $core;
import 'dart:typed_data' as $typed_data;

@$core.Deprecated('Use cachedProductDescriptor instead')
const CachedProduct$json = {
  '1': 'CachedProduct',
  '2': [
    {'1': 'barcode', '3': 1, '4': 1, '5': 9, '10': 'barcode'},
    {'1': 'name', '3': 2, '4': 1, '5': 9, '10': 'name'},
    {'1': 'brand', '3': 3, '4': 1, '5': 9, '9': 0, '10': 'brand', '17': true},
    {
      '1': 'image_url',
      '3': 4,
      '4': 1,
      '5': 9,
      '9': 1,
      '10': 'imageUrl',
      '17': true
    },
    {
      '1': 'category',
      '3': 5,
      '4': 1,
      '5': 9,
      '9': 2,
      '10': 'category',
      '17': true
    },
    {
      '1': 'quantity',
      '3': 6,
      '4': 1,
      '5': 9,
      '9': 3,
      '10': 'quantity',
      '17': true
    },
    {
      '1': 'ingredients',
      '3': 7,
      '4': 1,
      '5': 9,
      '9': 4,
      '10': 'ingredients',
      '17': true
    },
    {
      '1': 'serving_size',
      '3': 8,
      '4': 1,
      '5': 9,
      '9': 5,
      '10': 'servingSize',
      '17': true
    },
    {
      '1': 'energy_kcal',
      '3': 9,
      '4': 1,
      '5': 1,
      '9': 6,
      '10': 'energyKcal',
      '17': true
    },
    {
      '1': 'protein_g',
      '3': 10,
      '4': 1,
      '5': 1,
      '9': 7,
      '10': 'proteinG',
      '17': true
    },
    {
      '1': 'carbs_g',
      '3': 11,
      '4': 1,
      '5': 1,
      '9': 8,
      '10': 'carbsG',
      '17': true
    },
    {'1': 'fat_g', '3': 12, '4': 1, '5': 1, '9': 9, '10': 'fatG', '17': true},
    {
      '1': 'fiber_g',
      '3': 13,
      '4': 1,
      '5': 1,
      '9': 10,
      '10': 'fiberG',
      '17': true
    },
    {
      '1': 'salt_g',
      '3': 14,
      '4': 1,
      '5': 1,
      '9': 11,
      '10': 'saltG',
      '17': true
    },
    {
      '1': 'nutriscore_grade',
      '3': 15,
      '4': 1,
      '5': 9,
      '9': 12,
      '10': 'nutriscoreGrade',
      '17': true
    },
    {
      '1': 'source',
      '3': 16,
      '4': 1,
      '5': 9,
      '9': 13,
      '10': 'source',
      '17': true
    },
    {
      '1': 'last_synced',
      '3': 17,
      '4': 1,
      '5': 3,
      '9': 14,
      '10': 'lastSynced',
      '17': true
    },
    {'1': 'etag', '3': 18, '4': 1, '5': 9, '9': 15, '10': 'etag', '17': true},
  ],
  '8': [
    {'1': '_brand'},
    {'1': '_image_url'},
    {'1': '_category'},
    {'1': '_quantity'},
    {'1': '_ingredients'},
    {'1': '_serving_size'},
    {'1': '_energy_kcal'},
    {'1': '_protein_g'},
    {'1': '_carbs_g'},
    {'1': '_fat_g'},
    {'1': '_fiber_g'},
    {'1': '_salt_g'},
    {'1': '_nutriscore_grade'},
    {'1': '_source'},
    {'1': '_last_synced'},
    {'1': '_etag'},
  ],
};

/// Descriptor for `CachedProduct`. Decode as a `google.protobuf.DescriptorProto`.
final $typed_data.Uint8List cachedProductDescriptor = $convert.base64Decode(
    'Cg1DYWNoZWRQcm9kdWN0EhgKB2JhcmNvZGUYASABKAlSB2JhcmNvZGUSEgoEbmFtZRgCIAEoCV'
    'IEbmFtZRIZCgVicmFuZBgDIAEoCUgAUgVicmFuZIgBARIgCglpbWFnZV91cmwYBCABKAlIAVII'
    'aW1hZ2VVcmyIAQESHwoIY2F0ZWdvcnkYBSABKAlIAlIIY2F0ZWdvcnmIAQESHwoIcXVhbnRpdH'
    'kYBiABKAlIA1IIcXVhbnRpdHmIAQESJQoLaW5ncmVkaWVudHMYByABKAlIBFILaW5ncmVkaWVu'
    'dHOIAQESJgoMc2VydmluZ19zaXplGAggASgJSAVSC3NlcnZpbmdTaXpliAEBEiQKC2VuZXJneV'
    '9rY2FsGAkgASgBSAZSCmVuZXJneUtjYWyIAQESIAoJcHJvdGVpbl9nGAogASgBSAdSCHByb3Rl'
    'aW5HiAEBEhwKB2NhcmJzX2cYCyABKAFICFIGY2FyYnNHiAEBEhgKBWZhdF9nGAwgASgBSAlSBG'
    'ZhdEeIAQESHAoHZmliZXJfZxgNIAEoAUgKUgZmaWJlckeIAQESGgoGc2FsdF9nGA4gASgBSAtS'
    'BXNhbHRHiAEBEi4KEG51dHJpc2NvcmVfZ3JhZGUYDyABKAlIDFIPbnV0cmlzY29yZUdyYWRliA'
    'EBEhsKBnNvdXJjZRgQIAEoCUgNUgZzb3VyY2WIAQESJAoLbGFzdF9zeW5jZWQYESABKANIDlIK'
    'bGFzdFN5bmNlZIgBARIXCgRldGFnGBIgASgJSA9SBGV0YWeIAQFCCAoGX2JyYW5kQgwKCl9pbW'
    'FnZV91cmxCCwoJX2NhdGVnb3J5QgsKCV9xdWFudGl0eUIOCgxfaW5ncmVkaWVudHNCDwoNX3Nl'
    'cnZpbmdfc2l6ZUIOCgxfZW5lcmd5X2tjYWxCDAoKX3Byb3RlaW5fZ0IKCghfY2FyYnNfZ0IICg'
    'ZfZmF0X2dCCgoIX2ZpYmVyX2dCCQoHX3NhbHRfZ0ITChFfbnV0cmlzY29yZV9ncmFkZUIJCgdf'
    'c291cmNlQg4KDF9sYXN0X3N5bmNlZEIHCgVfZXRhZw==');
