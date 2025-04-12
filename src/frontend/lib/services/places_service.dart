import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/place_result.dart';
import '../utils/constants.dart';
import 'dart:math' as math;

/// Google Places API를 사용하여 장소를 검색하는 서비스
class PlacesService {
  /// Google Places API 키
  final String _apiKey;
  
  /// 생성자
  PlacesService({String? apiKey}) : _apiKey = apiKey ?? MapConstants.googlePlacesApiKey;
  
  /// API 기본 URL
  final String baseUrl = 'https://maps.googleapis.com/maps/api';
  
  /// API 키 접근자
  String get apiKey => _apiKey;
  
  /// 장소 검색
  Future<List<PlaceResult>> searchPlaces(String query) async {
    try {
      if (kDebugMode) {
        print('장소 검색 시작: "$query"');
      }
      
      // 검색어가 너무 짧으면 자동완성으로 처리
      if (query.length < 2) {
        return [];
      }

      // API 키 유효성 확인 (fallback 검색을 위해)
      bool isApiKeyValid = true;
      
      try {
        // 1. 첫 번째로 Autocomplete API 사용 (더 정확한 결과를 위해)
        final results = await getSuggestions(query);
        
        // 자동완성에서 결과를 찾았고, 좌표 정보가 있는 경우 바로 반환
        if (results.isNotEmpty && results.any((place) => place.lat != 0 && place.lng != 0)) {
          return results;
        }
      } catch (e) {
        if (e.toString().contains('REQUEST_DENIED')) {
          isApiKeyValid = false;
          if (kDebugMode) {
            print('Google Places API 키가 유효하지 않거나 권한이 없습니다: $e');
          }
        } else {
          // 다른 에러는 무시하고 텍스트 검색으로 진행
          if (kDebugMode) {
            print('자동완성 검색 중 오류 발생, 텍스트 검색으로 전환: $e');
          }
        }
      }

      if (kDebugMode) {
        print('자동완성에서 결과를 찾지 못해 텍스트 검색으로 전환');
      }
      
      // API 키가 유효하지 않으면 로컬 검색으로 대체
      if (!isApiKeyValid) {
        return _getFallbackSearchResults(query);
      }
      
      // 2. 자동완성 결과가 없거나 좌표 정보가 없는 경우 텍스트 검색 API 사용
      final url = 'https://maps.googleapis.com/maps/api/place/textsearch/json';
      
      // 세션 토큰 추가 (요금 최적화)
      final sessiontoken = DateTime.now().millisecondsSinceEpoch.toString();
      
      final response = await http.get(
        Uri.parse('$url?query=$query&key=$_apiKey&language=ko&region=kr&sessiontoken=$sessiontoken'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (kDebugMode) {
          print('텍스트 검색 API 응답: ${response.body}');
        }
        
        // API 인증 오류 처리
        if (data['status'] == 'REQUEST_DENIED') {
          if (kDebugMode) {
            print('Google Places API 키가 유효하지 않거나 권한이 없습니다.');
            if (data.containsKey('error_message')) {
              print('오류 메시지: ${data['error_message']}');
            }
          }
          return _getFallbackSearchResults(query);
        }
        
        if (data['status'] == 'OK') {
          final places = data['results'] as List;
          return places.map((place) => PlaceResult.fromJson(place)).toList();
        } else {
          if (kDebugMode) {
            print('텍스트 검색 API 오류: ${data['status']}');
          }
          
          // 결과가 없는 경우 추가 검색 시도 (한글 검색 이슈 해결)
          if (data['status'] == 'ZERO_RESULTS') {
            // 추가 지역 정보를 붙여서 재검색
            return _searchWithAdditionalContext(query);
          }
          
          return _getFallbackSearchResults(query);
        }
      } else {
        if (kDebugMode) {
          print('HTTP 오류: ${response.statusCode}');
        }
        return _getFallbackSearchResults(query);
      }
    } catch (e) {
      if (kDebugMode) {
        print('장소 검색 오류: $e');
      }
      return _getFallbackSearchResults(query);
    }
  }
  
  /// 장소 검색 기능에 사용할 수 있는 제안(자동완성) 결과를 가져옵니다.
  /// 
  /// [query] - 검색할 텍스트
  /// 
  /// 반환: [PlaceResult] 객체 리스트
  /// 
  /// 발생할 수 있는 오류:
  /// - API 키 오류: Google API 키가 유효하지 않거나 권한이 없음
  /// - 네트워크 오류: 인터넷 연결 문제
  /// - 검색 결과 없음: 검색어에 해당하는 결과가 없음
  Future<List<PlaceResult>> getSuggestions(String query) async {
    // 검색어가 비어있는 경우 빈 리스트 반환
    if (query.isEmpty) {
      return [];
    }

    // 검색어 로깅
    print('💬 장소 검색: "$query"');

    try {
      // API 요청 URL 구성
      final uri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/place/autocomplete/json',
        {
          'input': query,
          'key': _apiKey,
          'language': 'ko',
          'types': 'establishment|geocode|locality|sublocality|point_of_interest',
          'components': 'country:kr', // 대한민국으로 제한
        },
      );

      // URL 로깅 (보안을 위해 키 부분 숨김)
      print('🔍 API 요청: ${uri.toString().replaceAll(_apiKey, 'API_KEY_HIDDEN')}');

      // API 요청 전송
      final response = await http.get(uri).timeout(
        Duration(seconds: 10),
        onTimeout: () {
          throw Exception('네트워크 오류: 요청 시간이 초과되었습니다.');
        },
      );

      // 응답 상태 코드 확인
      if (response.statusCode != 200) {
        throw Exception('네트워크 오류: 서버 응답 코드 ${response.statusCode}');
      }

      // JSON 응답 파싱
      final data = json.decode(response.body);
      
      // 응답 상태 확인
      final status = data['status'] as String;
      print('📊 API 응답 상태: $status');

      // 상태별 처리
      switch (status) {
        case 'OK':
          // 정상 응답
          final predictions = data['predictions'] as List<dynamic>;
          print('✅ 검색 결과: ${predictions.length}개 찾음');
          
          // 검색 결과가 없을 경우 대체 결과 사용
          if (predictions.isEmpty) {
            print('⚠️ API 응답은 OK이지만 결과가 없어 대체 결과 사용');
            return _getFallbackSearchResults(query);
          }
          
          // 예측 결과 매핑
          return _parseGoogleApiPredictions(predictions);
        
        case 'ZERO_RESULTS':
          print('⚠️ 검색 결과 없음: "$query"');
          // 대체 검색 결과 사용
          return _getFallbackSearchResults(query);
        
        case 'REQUEST_DENIED':
          // API 요청 거부 (일반적으로 API 키 문제)
          final errorMessage = data['error_message'] ?? '알 수 없는 이유로 요청이 거부되었습니다.';
          print('❌ API 요청 거부: $errorMessage');
          throw Exception('API 키 오류: Google Places API 요청이 거부되었습니다. 관리자에게 문의하세요.');
        
        case 'INVALID_REQUEST':
          // 잘못된 요청 (파라미터 오류)
          print('❌ 잘못된 요청 파라미터');
          throw Exception('API 요청 오류: 잘못된 요청 파라미터');
        
        case 'OVER_QUERY_LIMIT':
          // 쿼리 한도 초과
          print('❌ API 쿼리 한도 초과');
          throw Exception('API 키 오류: Google Places API 쿼리 한도를 초과했습니다.');
        
        default:
          // 기타 오류
          print('❌ 알 수 없는 API 응답 상태: $status');
          final errorMessage = data['error_message'] ?? '알 수 없는 오류';
          throw Exception('API 오류: $errorMessage');
      }
    } catch (e) {
      // 소켓 예외 처리 (인터넷 연결 문제)
      if (e.toString().contains('SocketException') || 
          e.toString().contains('Connection refused') ||
          e.toString().contains('Network is unreachable')) {
        print('❌ 네트워크 연결 오류: $e');
        throw Exception('네트워크 오류: 인터넷 연결을 확인해주세요.');
      }
      
      // 타임아웃 예외 처리
      if (e.toString().contains('TimeoutException')) {
        print('❌ 요청 타임아웃: $e');
        throw Exception('네트워크 오류: 서버 응답 시간이 초과되었습니다.');
      }
      
      // API 키 관련 오류
      if (e.toString().contains('API') && 
          (e.toString().contains('key') || 
           e.toString().contains('denied') || 
           e.toString().contains('REQUEST_DENIED'))) {
        print('❌ API 키 오류: $e');
        // 이미 API 키 오류 메시지인 경우 그대로 전달
        if (e.toString().contains('API 키 오류:')) {
          rethrow;
        }
        throw Exception('API 키 오류: Google Places API 키가 올바르지 않거나 활성화되지 않았습니다.');
      }
      
      // 기타 오류
      print('❌ 장소 검색 오류: $e');
      
      // 대체 검색 결과 사용 (로컬 데이터 기반)
      print('⚠️ 오류 발생으로 대체 검색 결과 사용');
      return _getFallbackSearchResults(query);
    }
  }
  
  /// 대체 검색 결과를 제공하는 메서드
  /// API 키 오류나 인터넷 연결 오류 시 사용
  List<PlaceResult> _getFallbackSearchResults(String query) {
    if (kDebugMode) {
      print('⚠️ 오류 발생으로 대체 검색 결과 사용');
      print('🔄 대체 검색 모드 실행: "$query"');
    }
    
    // 미리 정의된 장소 목록 (앱의 핵심 기능에 필요한 장소들)
    final predefinedPlaces = {
      // 대학교
      '서울대학교': PlaceResult(
        placeId: 'local_seoul_university',
        name: '서울대학교',
        address: '서울특별시 관악구 관악로 1',
        formattedAddress: '서울특별시 관악구 관악로 1',
        lat: 37.4591,
        lng: 126.9520,
        types: ['대학교', '교육기관'],
        keywords: ['서울대', 'SNU', '서울대학'],
      ),
      
      '광운대학교': PlaceResult(
        placeId: 'local_kwangwoon_university',
        name: '광운대학교',
        address: '서울특별시 노원구 광운로 20',
        formattedAddress: '서울특별시 노원구 광운로 20',
        lat: 37.6195,
        lng: 127.0600,
        types: ['대학교', '교육기관'],
        keywords: ['광운대', '광대', 'KWU'],
      ),
      
      '광운대입구역': PlaceResult(
        placeId: 'local_kwangwoon_station',
        name: '광운대입구역',
        address: '서울특별시 노원구 광운로 21',
        formattedAddress: '서울특별시 노원구 광운로 21',
        lat: 37.6235,
        lng: 127.0618,
        types: ['지하철역', '교통'],
        keywords: ['광운대역', '광운대입구', '1호선'],
      ),
      
      // 여기에 다양한 테스트 장소 추가 가능
    };

    // 검색 결과 리스트
    List<PlaceResult> results = [];
    
    // 검색어와 유사한 장소 찾기
    for (final place in predefinedPlaces.values) {
      final score = _calculateSimilarity(query, place);
      if (score > 0) {
        // 점수 기준으로 정렬하기 위해 점수 추가
        place.relevanceScore = score;
        results.add(place);
      }
    }
    
    // 점수 기준으로 정렬
    results.sort((a, b) => b.relevanceScore.compareTo(a.relevanceScore));
    
    // 최대 5개만 반환
    final limitedResults = results.take(5).toList();
    
    if (kDebugMode) {
      print('📊 대체 검색 결과: ${limitedResults.length}개 찾음');
      for (final result in limitedResults) {
        print('  - ${result.name} (점수: ${result.relevanceScore})');
      }
    }
    
    return limitedResults;
  }

  /// 검색어와 PlaceResult의 유사도를 계산하는 메서드
  int _calculateSimilarity(String query, PlaceResult place) {
    if (query.isEmpty) return 0;
    
    // 검색어 정규화 (소문자 변환, 공백 제거)
    final normalizedQuery = query.toLowerCase().trim();
    
    // 장소명 유사도 (가장 높은 가중치)
    int nameScore = _calculateTextSimilarity(normalizedQuery, place.name.toLowerCase());
    
    // 키워드 유사도
    int keywordScore = 0;
    for (final keyword in place.keywords) {
      keywordScore = math.max(keywordScore, _calculateTextSimilarity(normalizedQuery, keyword.toLowerCase()));
    }
    
    // 주소 유사도
    int addressScore = 0;
    if (place.address != null) {
      addressScore = _calculateTextSimilarity(normalizedQuery, place.address!.toLowerCase());
    }
    
    // 장소 유형 유사도
    int typeScore = 0;
    for (final type in place.types) {
      typeScore = math.max(typeScore, _calculateTextSimilarity(normalizedQuery, type.toLowerCase()));
    }
    
    // 총 유사도 점수 계산 (가중치 적용)
    // 이름이 가장 중요하고, 그 다음 키워드, 주소, 유형 순
    int totalScore = (nameScore * 3) + (keywordScore * 2) + addressScore + typeScore;
    
    // 정확히 일치하는 경우 추가 점수
    if (place.name.toLowerCase() == normalizedQuery) {
      totalScore += 100;
    }
    
    // 시작 부분이 일치하는 경우 추가 점수
    if (place.name.toLowerCase().startsWith(normalizedQuery)) {
      totalScore += 50;
    }
    
    // 최소 유사도 점수 이상인 경우만 반환
    return totalScore > 20 ? totalScore : 0;
  }
  
  /// 두 문자열 간의 텍스트 유사도 계산 (단순 포함 여부 & 길이 기반)
  int _calculateTextSimilarity(String query, String target) {
    if (query.isEmpty || target.isEmpty) return 0;
    
    // 정확히 일치
    if (query == target) return 100;
    
    // 대상 문자열이 검색어를 포함
    if (target.contains(query)) {
      // 검색어가 대상 문자열의 상당 부분을 차지할수록 높은 점수
      return (query.length * 100) ~/ target.length;
    }
    
    // 검색어가 대상 문자열을 포함
    if (query.contains(target)) {
      // 대상 문자열이 검색어의 상당 부분을 차지할수록 높은 점수
      return (target.length * 80) ~/ query.length;
    }
    
    // 검색어와 대상 문자열의 부분 일치 검사
    int maxSubstringLength = 0;
    
    for (int i = 0; i < query.length; i++) {
      for (int j = 0; j < target.length; j++) {
        int k = 0;
        while (i + k < query.length && 
               j + k < target.length && 
               query[i + k] == target[j + k]) {
          k++;
        }
        maxSubstringLength = math.max(maxSubstringLength, k);
      }
    }
    
    // 최대 공통 부분 문자열 길이에 따른 점수 계산
    if (maxSubstringLength > 1) {
      return (maxSubstringLength * 50) ~/ math.max(query.length, target.length);
    }
    
    return 0;
  }

  /// Google Places API의 예측 결과를 파싱합니다.
  List<PlaceResult> _parseGoogleApiPredictions(List<dynamic> predictions) {
    return predictions.map((prediction) {
      // 장소 ID
      final placeId = prediction['place_id'] as String;
      
      // 장소명
      final name = prediction['structured_formatting']?['main_text'] as String? ?? 
                   prediction['description'] as String;
      
      // 주소
      final address = prediction['structured_formatting']?['secondary_text'] as String? ?? 
                     prediction['description'] as String;
      
      // API 응답에는 좌표가 없으므로 필요할 때 getPlaceDetails로 가져와야 함
      return PlaceResult(
        placeId: placeId,
        name: name,
        formattedAddress: address,
        lat: 0.0, // 초기값
        lng: 0.0, // 초기값
      );
    }).toList();
  }
  
  /// 주어진 쿼리에 대한 위치 추천 목록을 가져옵니다
  Future<List<PlaceResult>> _searchWithAdditionalContext(String query) async {
    if (kDebugMode) {
      print('대체 검색 시작: "$query"');
    }
    
    try {
      // 1. 먼저 한국 지역으로 제한된 텍스트 검색 시도
      final url = Uri.parse(
        '$baseUrl/place/textsearch/json?query=$query'
        '&language=ko&region=kr&key=$apiKey'
      );
      
      final response = await http.get(url);
      
      if (kDebugMode) {
        print('대체 검색 URL: $url');
        print('대체 검색 응답 코드: ${response.statusCode}');
      }
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (kDebugMode) {
          print('대체 검색 API 응답: ${data['status']}');
        }
        
        if (data['status'] == 'OK' && data['results'] is List && (data['results'] as List).isNotEmpty) {
          final results = data['results'] as List;
          List<PlaceResult> places = [];
          
          // 최대 3개의 결과만 처리
          final resultsToProcess = results.length > 3 ? results.sublist(0, 3) : results;
          
          for (final result in resultsToProcess) {
            final name = result['name'] as String? ?? '';
            final address = result['formatted_address'] as String? ?? '';
            final List<String> types = result['types'] != null 
                ? List<String>.from(result['types']) 
                : [];
                
            // 위도, 경도 가져오기
            final location = result['geometry']['location'];
            final lat = location['lat'] as double;
            final lng = location['lng'] as double;
            
            places.add(
              PlaceResult(
                placeId: result['place_id'] as String?,
                name: name,
                formattedAddress: address,
                types: types,
                lat: lat,
                lng: lng,
              ),
            );
          }
          
          if (kDebugMode) {
            print('대체 검색 결과 수: ${places.length}');
            for (var place in places) {
              print('- ${place.name} (${place.formattedAddress}) [${place.lat}, ${place.lng}]');
            }
          }
          
          return places;
        }
      }
      
      // 2. 지역구/동 검색을 위한 행정구역 검색어 변형 시도
      if (query.contains('구') || query.contains('동') || query.contains('읍') || query.contains('면') || query.contains('시')) {
        // 행정구역 검색어인 경우 "서울 + 검색어" 시도
        final modifiedQuery = '서울 $query';
        final url = Uri.parse(
          '$baseUrl/place/textsearch/json?query=$modifiedQuery'
          '&language=ko&region=kr&key=$apiKey'
        );
        
        final response = await http.get(url);
        
        if (kDebugMode) {
          print('행정구역 검색 URL: $url');
        }
        
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          
          if (data['status'] == 'OK' && data['results'] is List && (data['results'] as List).isNotEmpty) {
            final results = data['results'] as List;
            List<PlaceResult> places = [];
            
            // 최대 3개의 결과만 처리
            final resultsToProcess = results.length > 3 ? results.sublist(0, 3) : results;
            
            for (final result in resultsToProcess) {
              final name = result['name'] as String? ?? '';
              final address = result['formatted_address'] as String? ?? '';
              final List<String> types = result['types'] != null 
                  ? List<String>.from(result['types']) 
                  : [];
                  
              // 위도, 경도 가져오기
              final location = result['geometry']['location'];
              final lat = location['lat'] as double;
              final lng = location['lng'] as double;
              
              places.add(
                PlaceResult(
                  placeId: result['place_id'] as String?,
                  name: name,
                  formattedAddress: address,
                  types: types,
                  lat: lat,
                  lng: lng,
                ),
              );
            }
            
            if (kDebugMode) {
              print('행정구역 검색 결과 수: ${places.length}');
            }
            
            return places;
          }
        }
      }
      
      // 3. 모든 검색에서 결과가 없는 경우 fallback 데이터 사용
      return _getFallbackSearchResults(query);
    } catch (e) {
      if (kDebugMode) {
        print('대체 검색 중 오류: $e');
      }
      
      // 예외 발생 시 fallback 데이터 반환
      return _getFallbackSearchResults(query);
    }
  }
  
  /// 장소 상세 정보 조회
  Future<PlaceResult?> getPlaceDetails(String placeId) async {
    try {
      final url = 'https://maps.googleapis.com/maps/api/place/details/json';
      final response = await http.get(
        Uri.parse('$url?place_id=$placeId&key=$_apiKey&language=ko&fields=name,geometry,formatted_address,types'),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (kDebugMode) {
          print('장소 상세 정보 API 응답: ${response.body}');
        }
        
        // API 인증 오류 확인
        if (data['status'] == 'REQUEST_DENIED') {
          if (kDebugMode) {
            print('Google Places API 키가 유효하지 않거나 권한이 없습니다.');
            if (data.containsKey('error_message')) {
              print('오류 메시지: ${data['error_message']}');
            }
          }
          return null;
        }
        
        if (data['status'] == 'OK') {
          final result = data['result'] as Map<String, dynamic>;
          
          // 안전하게 좌표 정보 추출
          double lat = 0.0, lng = 0.0;
          
          try {
            final geometry = result['geometry'] as Map<String, dynamic>?;
            if (geometry != null && geometry.containsKey('location')) {
              final location = geometry['location'] as Map<String, dynamic>?;
              if (location != null) {
                lat = (location['lat'] as num).toDouble();
                lng = (location['lng'] as num).toDouble();
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('좌표 정보 파싱 오류: $e');
            }
          }
          
          return PlaceResult(
            placeId: placeId,
            name: result['name'] as String? ?? '알 수 없는 장소',
            latitude: lat,
            longitude: lng,
            address: result['formatted_address'] as String? ?? '',
            types: result.containsKey('types') && result['types'] is List 
                ? List<String>.from(result['types']) 
                : [],
          );
        } else {
          if (kDebugMode) {
            print('Places API 오류: ${data['status']}');
            if (data.containsKey('error_message')) {
              print('오류 메시지: ${data['error_message']}');
            }
          }
          return null;
        }
      } else {
        if (kDebugMode) {
          print('HTTP 오류: ${response.statusCode}');
        }
        return null;
      }
    } catch (e) {
      if (kDebugMode) {
        print('장소 상세 정보 조회 오류: $e');
      }
      return null;
    }
  }
} 