import 'package:json_annotation/json_annotation.dart';
import 'comment_model.dart';

part 'location_model.g.dart';

/// 위치 블록 정보를 담는 모델 클래스
/// 
/// JSON 직렬화/역직렬화를 위해 json_serializable 사용
/// 코드 생성을 위해 `flutter pub run build_runner build` 실행 필요
@JsonSerializable()
class LocationBlock {
  /// 블록 고유 ID
  final int blockId;
  
  /// 도로명 주소
  final String address;
  
  /// 위도
  final double? latitude;
  
  /// 경도
  final double? longitude;
  
  /// 상위 댓글 목록 (좋아요 순으로 정렬된 상위 댓글들)
  final List<Comment>? topComments;
  
  /// 생성자
  LocationBlock({
    required this.blockId,
    required this.address,
    this.latitude,
    this.longitude,
    this.topComments,
  });
  
  /// JSON에서 LocationBlock 객체로 변환하는 팩토리 생성자
  factory LocationBlock.fromJson(Map<String, dynamic> json) => _$LocationBlockFromJson(json);
  
  /// LocationBlock 객체를 JSON으로 변환하는 메서드
  Map<String, dynamic> toJson() => _$LocationBlockToJson(this);
  
  /// 맵 마커 제목 - 도로명 주소를 사용
  String get title => address;
  
  /// 맵 마커 설명 - 인기 댓글이 있으면 표시, 없으면 기본 메시지 표시
  String get snippet {
    if (topComments != null && topComments!.isNotEmpty) {
      return topComments!.first.content;
    }
    return '이 위치에 대한 정보를 공유해보세요';
  }
  
  /// 인기 댓글 수
  int get commentCount => topComments?.length ?? 0;
  
  /// 블록에 댓글이 있는지 여부
  bool get hasComments => topComments != null && topComments!.isNotEmpty;
}

/// 위치 세부 정보를 담는 모델 클래스
/// 도로, 구, 시 정보를 포함
@JsonSerializable()
class LocationDetail {
  /// 블록 정보
  final LocationBlock block;
  
  /// 도로 ID
  final int roadId;
  
  /// 도로명
  final String roadName;
  
  /// 구/군 ID
  final int districtId;
  
  /// 구/군 이름
  final String districtName;
  
  /// 시/도 ID
  final int cityId;
  
  /// 시/도 이름
  final String cityName;
  
  /// 생성자
  LocationDetail({
    required this.block,
    required this.roadId,
    required this.roadName,
    required this.districtId,
    required this.districtName,
    required this.cityId,
    required this.cityName,
  });
  
  /// JSON에서 LocationDetail 객체로 변환하는 팩토리 생성자
  factory LocationDetail.fromJson(Map<String, dynamic> json) => _$LocationDetailFromJson(json);
  
  /// LocationDetail 객체를 JSON으로 변환하는 메서드
  Map<String, dynamic> toJson() => _$LocationDetailToJson(this);
  
  /// 전체 주소를 문자열로 반환 (시도 + 구군 + 도로명 + 번호)
  String get fullAddress => '$cityName $districtName $roadName';
} 