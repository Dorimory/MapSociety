/// Google Places API 검색 결과를 나타내는 모델 클래스
class PlaceResult {
  /// 장소 ID
  final String? placeId;
  
  /// 장소 이름
  final String name;
  
  /// 위도
  final double lat;
  
  /// 경도
  final double lng;
  
  /// 포맷된 주소
  final String formattedAddress;
  
  /// 장소 유형 목록 (restaurant, school, business 등)
  final List<String> types;
  
  /// 장소 키워드 목록
  final List<String> keywords;
  
  /// 검색 관련성 점수 (로컬 검색용)
  int relevanceScore = 0;
  
  /// latitude getter (for compatibility)
  double get latitude => lat;
  
  /// longitude getter (for compatibility)
  double get longitude => lng;
  
  /// address getter (for compatibility)
  String get address => formattedAddress;
  
  /// 생성자
  PlaceResult({
    this.placeId,
    required this.name,
    double? latitude,
    double? longitude,
    double? lat,
    double? lng,
    String? address,
    String? formattedAddress,
    List<String>? types,
    this.keywords = const [],
  }) : 
    lat = lat ?? latitude ?? 0.0,
    lng = lng ?? longitude ?? 0.0,
    formattedAddress = formattedAddress ?? address ?? '',
    types = types ?? [];
  
  /// JSON에서 PlaceResult 객체 생성
  factory PlaceResult.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'] as Map<String, dynamic>;
    final location = geometry['location'] as Map<String, dynamic>;
    
    // types 필드가 있는 경우 파싱
    List<String> typesList = [];
    if (json.containsKey('types') && json['types'] is List) {
      typesList = List<String>.from(json['types'].map((type) => type.toString()));
    }
    
    return PlaceResult(
      placeId: json['place_id'] as String?,
      name: json['name'] as String,
      lat: location['lat'] as double,
      lng: location['lng'] as double,
      formattedAddress: json['formatted_address'] as String?,
      types: typesList,
    );
  }
  
  /// PlaceResult 객체를 JSON으로 변환
  Map<String, dynamic> toJson() {
    return {
      'place_id': placeId,
      'name': name,
      'geometry': {
        'location': {
          'lat': lat,
          'lng': lng,
        },
      },
      'formatted_address': formattedAddress,
      'types': types,
    };
  }
} 