import 'dart:convert';
import 'dart:math' show sin, cos, sqrt, atan2, pi;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:location/location.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/location_model.dart';
import '../utils/constants.dart';
import '../utils/http_exception.dart';

/// 위치 관련 작업을 처리하는 서비스 클래스
///
/// 사용자 위치 추적, 지도 위치 블록 조회, 주변 블록 검색 기능 제공
class LocationService with ChangeNotifier {
  // 위치 서비스 접근을 위한 인스턴스
  final Location _location = Location();
  
  // 현재 사용자 위치
  LocationData? _currentLocation;
  
  // 위치 서비스 권한 상태
  PermissionStatus? _permissionStatus;
  
  // 위치 서비스 활성화 상태
  bool _serviceEnabled = false;
  
  // 위치 업데이트 구독 참조 (구독 취소용)
  Stream<LocationData>? _locationStream;
  
  // 검색된 위치 블록 목록
  List<LocationBlock> _locationBlocks = [];
  
  // 현재 선택된 위치 블록
  LocationBlock? _selectedLocationBlock;
  
  // 선택된 위치 블록 상세 정보
  LocationDetail? _selectedLocationDetail;
  
  // Getter 메서드들
  LocationData? get currentLocation => _currentLocation;
  PermissionStatus? get permissionStatus => _permissionStatus;
  bool get serviceEnabled => _serviceEnabled;
  List<LocationBlock> get locationBlocks => _locationBlocks;
  LocationBlock? get selectedLocationBlock => _selectedLocationBlock;
  LocationDetail? get selectedLocationDetail => _selectedLocationDetail;
  
  /// 위치 서비스 초기화 (앱 시작 시 호출)
  Future<bool> initialize() async {
    try {
      // 위치 서비스 권한 확인
      _permissionStatus = await _location.hasPermission();
      
      // 위치 서비스가 활성화되어 있는지 확인
      _serviceEnabled = await _location.serviceEnabled();
      
      // 위치 정보 설정
      await _location.changeSettings(
        accuracy: LocationAccuracy.high,
        interval: MapConstants.locationUpdateInterval,
        distanceFilter: MapConstants.locationDistanceFilter,
      );
      
      return _serviceEnabled && _permissionStatus == PermissionStatus.granted;
    } catch (error) {
      if (kDebugMode) {
        print('위치 서비스 초기화 오류: $error');
      }
      return false;
    }
  }
  
  /// 위치 서비스 권한 요청
  Future<bool> requestPermission() async {
    try {
      _permissionStatus = await _location.requestPermission();
      
      // 권한 획득 여부 반환
      return _permissionStatus == PermissionStatus.granted;
    } catch (error) {
      if (kDebugMode) {
        print('위치 서비스 권한 요청 오류: $error');
      }
      return false;
    }
  }
  
  /// 위치 서비스 활성화 요청
  Future<bool> requestService() async {
    try {
      _serviceEnabled = await _location.requestService();
      return _serviceEnabled;
    } catch (error) {
      if (kDebugMode) {
        print('위치 서비스 활성화 요청 오류: $error');
      }
      return false;
    }
  }
  
  /// 현재 위치 가져오기 (단일 호출)
  Future<LocationData?> getCurrentLocation() async {
    try {
      // 서비스와 권한이 있는지 확인
      if (!_serviceEnabled || _permissionStatus != PermissionStatus.granted) {
        // 서비스 또는 권한이 없는 경우 기본 위치 반환 (서울)
        return LocationData.fromMap({
          'latitude': MapConstants.defaultLatitude,
          'longitude': MapConstants.defaultLongitude,
          'accuracy': 0.0,
          'altitude': 0.0,
          'speed': 0.0,
          'time': DateTime.now().millisecondsSinceEpoch,
          'heading': 0.0,
          'isMock': true,
        });
      }
      
      // 현재 위치 가져오기
      final locationData = await _location.getLocation();
      _currentLocation = locationData;
      notifyListeners();
      return locationData;
    } catch (error) {
      if (kDebugMode) {
        print('현재 위치 가져오기 오류: $error');
      }
      return null;
    }
  }
  
  /// 위치 업데이트 구독 시작
  void startLocationUpdates() {
    // 이미 구독 중인 경우 중복 구독 방지
    if (_locationStream != null) return;
    
    try {
      // 위치 업데이트 이벤트 구독
      _locationStream = _location.onLocationChanged;
      _locationStream!.listen((LocationData locationData) {
        _currentLocation = locationData;
        notifyListeners();
      });
    } catch (error) {
      if (kDebugMode) {
        print('위치 업데이트 구독 오류: $error');
      }
    }
  }
  
  /// 위치 업데이트 구독 중지
  void stopLocationUpdates() {
    // 구독 중인 경우에만 취소 진행
    if (_locationStream == null) return;
    
    try {
      _locationStream = null;
    } catch (error) {
      if (kDebugMode) {
        print('위치 업데이트 구독 중지 오류: $error');
      }
    }
  }
  
  /// 주변 위치 블록 검색
  Future<List<LocationBlock>> searchNearbyBlocks({
    required double latitude,
    required double longitude,
    required double radius,
    required String authToken,
    int limit = 20,
  }) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.locations}?lat=$latitude&lng=$longitude&radius=$radius&limit=$limit'
    );
    
    try {
      // API 요청 전송
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '주변 위치 블록 검색에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 위치 블록 목록 파싱
      final List<LocationBlock> blocks = [];
      for (final blockData in responseData) {
        blocks.add(LocationBlock.fromJson(blockData));
      }
      
      // 위치 블록 목록 저장
      _locationBlocks = blocks;
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
      
      return blocks;
    } catch (error) {
      if (kDebugMode) {
        print('주변 위치 블록 검색 오류: $error');
      }
      rethrow;
    }
  }
  
  /// 특정 위치 블록 상세 정보 가져오기
  Future<LocationDetail> getLocationDetail(int blockId, String authToken) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.getLocationDetail(blockId)}'
    );
    
    try {
      // API 요청 전송
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '위치 블록 상세 정보 가져오기에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 위치 블록 상세 정보 파싱
      final locationDetail = LocationDetail.fromJson(responseData);
      
      // 위치 블록 상세 정보 저장
      _selectedLocationDetail = locationDetail;
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
      
      return locationDetail;
    } catch (error) {
      if (kDebugMode) {
        print('위치 블록 상세 정보 가져오기 오류: $error');
      }
      rethrow;
    }
  }
  
  /// 위치 블록 선택
  void selectLocationBlock(LocationBlock block) {
    _selectedLocationBlock = block;
    notifyListeners();
  }
  
  /// 선택된 위치 블록 초기화
  void clearSelectedLocationBlock() {
    _selectedLocationBlock = null;
    _selectedLocationDetail = null;
    notifyListeners();
  }
  
  /// 두 위치 사이의 거리 계산 (km 단위)
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const int earthRadiusKm = 6371; // 지구 반지름 (km)
    
    // 위도/경도를 라디안으로 변환
    final double lat1Rad = lat1 * (pi / 180);
    final double lon1Rad = lon1 * (pi / 180);
    final double lat2Rad = lat2 * (pi / 180);
    final double lon2Rad = lon2 * (pi / 180);
    
    // Haversine 공식 계산
    final double dLat = lat2Rad - lat1Rad;
    final double dLon = lon2Rad - lon1Rad;
    final double a = sin(dLat / 2) * sin(dLat / 2) +
                     cos(lat1Rad) * cos(lat2Rad) * 
                     sin(dLon / 2) * sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));
    final double distance = earthRadiusKm * c;
    
    return distance;
  }
  
  /// 특정 좌표에 가장 가까운 위치 블록 찾기
  LocationBlock? findNearestBlock(double latitude, double longitude) {
    if (_locationBlocks.isEmpty) return null;
    
    LocationBlock? nearestBlock;
    double minDistance = double.infinity;
    
    for (final block in _locationBlocks) {
      // latitude나 longitude가 null이면 스킵
      if (block.latitude == null || block.longitude == null) continue;
      
      final distance = calculateDistance(
        latitude, 
        longitude, 
        block.latitude!, 
        block.longitude!,
      );
      
      if (distance < minDistance) {
        minDistance = distance;
        nearestBlock = block;
      }
    }
    
    return nearestBlock;
  }
  
  /// 위치 범위 내에 있는지 확인
  bool isWithinRange(double lat1, double lon1, double? lat2, double? lon2, double radiusKm) {
    if (lat2 == null || lon2 == null) return false;
    
    final distance = calculateDistance(lat1, lon1, lat2, lon2);
    return distance <= radiusKm;
  }
  
  /// 특정 좌표를 중심으로 한 지역에 있는 위치 블록 필터링
  List<LocationBlock> filterBlocksInRange(double latitude, double longitude, double radiusKm) {
    return _locationBlocks.where((block) {
      return isWithinRange(
        latitude, 
        longitude, 
        block.latitude, 
        block.longitude, 
        radiusKm,
      );
    }).toList();
  }

  /// 현재 위치에서 특정 블록까지의 거리 계산
  double? distanceToBlock(LocationBlock block) {
    if (_currentLocation == null) return null;
    if (block.latitude == null || block.longitude == null) return null;
    
    final lat1 = _currentLocation!.latitude;
    final lon1 = _currentLocation!.longitude;
    
    if (lat1 == null || lon1 == null) return null;
    
    // null이 아님이 확인되었으므로 안전하게 double로 사용
    return calculateDistance(
      lat1,
      lon1,
      block.latitude!,
      block.longitude!,
    );
  }

  /// 위치 추적 정보 업데이트
  Future<Map<String, dynamic>> updateLocationTracking({
    required int blockId,
    required double latitude,
    required double longitude,
    required String authToken,
  }) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.locations}/$blockId/tracking'
    );
    
    try {
      // API 요청 전송
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: json.encode({
          'latitude': latitude,
          'longitude': longitude,
          'timestamp': DateTime.now().millisecondsSinceEpoch,
        }),
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '위치 추적 정보 업데이트에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      return responseData;
    } catch (error) {
      if (kDebugMode) {
        print('위치 추적 정보 업데이트 오류: $error');
      }
      rethrow;
    }
  }
} 