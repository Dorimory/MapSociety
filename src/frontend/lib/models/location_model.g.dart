// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'location_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

LocationBlock _$LocationBlockFromJson(Map<String, dynamic> json) =>
    LocationBlock(
      blockId: (json['blockId'] as num).toInt(),
      address: json['address'] as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      topComments: (json['topComments'] as List<dynamic>?)
          ?.map((e) => Comment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$LocationBlockToJson(LocationBlock instance) =>
    <String, dynamic>{
      'blockId': instance.blockId,
      'address': instance.address,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'topComments': instance.topComments,
    };

LocationDetail _$LocationDetailFromJson(Map<String, dynamic> json) =>
    LocationDetail(
      block: LocationBlock.fromJson(json['block'] as Map<String, dynamic>),
      roadId: (json['roadId'] as num).toInt(),
      roadName: json['roadName'] as String,
      districtId: (json['districtId'] as num).toInt(),
      districtName: json['districtName'] as String,
      cityId: (json['cityId'] as num).toInt(),
      cityName: json['cityName'] as String,
    );

Map<String, dynamic> _$LocationDetailToJson(LocationDetail instance) =>
    <String, dynamic>{
      'block': instance.block,
      'roadId': instance.roadId,
      'roadName': instance.roadName,
      'districtId': instance.districtId,
      'districtName': instance.districtName,
      'cityId': instance.cityId,
      'cityName': instance.cityName,
    };
