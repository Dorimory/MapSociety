import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:location/location.dart' as location_pkg;
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'dart:io' show Platform;

import '../models/location_model.dart';
import '../models/place_result.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/comment_service.dart';
import '../services/places_service.dart';
import '../utils/constants.dart';
import '../utils/http_exception.dart';
import '../widgets/comment_list.dart';
import '../widgets/location_detail_card.dart';
import '../widgets/loading_indicator.dart';

/// Position 클래스 정의 (임시)
class Position {
  final double? latitude;
  final double? longitude;
  
  Position({this.latitude, this.longitude});
}

/// 홈 화면 위젯
/// 
/// 메인 지도 화면과 위치 기반 댓글 표시
class HomeScreen extends StatefulWidget {
  static const routeName = '/home';
  
  const HomeScreen({Key? key}) : super(key: key);
  
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  /// 지도 컨트롤러
  late Completer<GoogleMapController> _controller;
  
  /// 현재 카메라 위치
  CameraPosition _cameraPosition = CameraPosition(
    target: LatLng(
      MapConstants.seoulCityHallLatitude,
      MapConstants.seoulCityHallLongitude,
    ),
    zoom: MapConstants.defaultZoom,
  );
  
  /// 마커 목록
  final Set<Marker> _markers = {};
  
  /// 현재 위치 마커
  Marker? _userMarker;
  
  /// 검색 결과 마커
  Marker? _searchResultMarker;
  
  /// 맵 스타일 (다크/라이트 모드)
  String _mapStyle = '';
  
  /// 검색어 컨트롤러
  final TextEditingController _searchController = TextEditingController();
  
  /// 장소 서비스
  final PlacesService _placesService = PlacesService();
  
  /// 로딩 상태
  bool _isLoading = true;
  
  /// 지도 로드 오류 상태
  bool _isMapError = false;
  
  /// 지도 로드 완료 상태
  bool _isMapLoaded = false;
  
  /// 검색 결과 표시 상태
  bool _showSearchResults = false;
  
  /// 검색 중 상태
  bool _isSearching = false;
  
  /// 검색 결과 목록
  List<PlaceResult> _searchResults = [];
  
  /// 카메라 이동 재시도 카운트
  int _moveRetryCount = 0;
  
  // 카메라 이동 애니메이션 컨트롤러
  late AnimationController _mapAnimationController;
  
  // 상세정보 패널 애니메이션 컨트롤러
  late AnimationController _detailPanelController;
  
  // 위치 서비스 권한 획득 상태
  bool _locationPermissionGranted = false;
  
  // 화면 초기화 완료 여부
  bool _isInitialized = false;
  
  // 디바운스 타이머
  Timer? _debounceTimer;
  
  // 흑백 테마 사용 여부
  bool _isBlackAndWhiteTheme = false;
  
  // 위치 서비스
  final LocationService _locationService = LocationService();
  
  @override
  void initState() {
    super.initState();
    
    // 초기화
    _controller = Completer<GoogleMapController>();
    
    // 흑백 테마 맵 스타일 지정
    _mapStyle = '''
    [
      {
        "elementType": "geometry",
        "stylers": [
          {
            "color": "#f5f5f5"
          }
        ]
      },
      {
        "elementType": "labels.icon",
        "stylers": [
          {
            "visibility": "off"
          }
        ]
      },
      {
        "elementType": "labels.text.fill",
        "stylers": [
          {
            "color": "#616161"
          }
        ]
      },
      {
        "elementType": "labels.text.stroke",
        "stylers": [
          {
            "color": "#f5f5f5"
          }
        ]
      },
      {
        "featureType": "administrative.land_parcel",
        "elementType": "labels.text.fill",
        "stylers": [
          {
            "color": "#bdbdbd"
          }
        ]
      },
      {
        "featureType": "administrative.locality",
        "elementType": "labels",
        "stylers": [
          {
            "visibility": "on"
          }
        ]
      },
      {
        "featureType": "administrative.neighborhood",
        "stylers": [
          {
            "visibility": "off"
          }
        ]
      },
      {
        "featureType": "poi",
        "stylers": [
          {
            "visibility": "off"
          }
        ]
      },
      {
        "featureType": "poi",
        "elementType": "geometry",
        "stylers": [
          {
            "color": "#eeeeee"
          }
        ]
      },
      {
        "featureType": "poi.business",
        "stylers": [
          {
            "visibility": "off"
          }
        ]
      },
      {
        "featureType": "poi.park",
        "elementType": "geometry",
        "stylers": [
          {
            "color": "#e5e5e5"
          }
        ]
      },
      {
        "featureType": "poi.park",
        "elementType": "labels.text",
        "stylers": [
          {
            "visibility": "on"
          }
        ]
      },
      {
        "featureType": "road",
        "elementType": "geometry",
        "stylers": [
          {
            "color": "#ffffff"
          }
        ]
      },
      {
        "featureType": "road",
        "elementType": "labels.icon",
        "stylers": [
          {
            "visibility": "off"
          }
        ]
      },
      {
        "featureType": "road.arterial",
        "elementType": "labels.text.fill",
        "stylers": [
          {
            "color": "#757575"
          }
        ]
      },
      {
        "featureType": "road.highway",
        "elementType": "geometry",
        "stylers": [
          {
            "color": "#dadada"
          }
        ]
      }
    ]
    ''';
    
    // 애니메이션 컨트롤러 초기화
    _mapAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _detailPanelController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    // 초기 데이터 로드
    _initData();
  }
  
  /// 초기 데이터 로드
  Future<void> _initData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      // 위치 권한 요청
      await _requestLocationPermission();
      
      // 현재 위치 가져오기
      if (_locationPermissionGranted) {
        await _getCurrentLocation();
      }
      
      setState(() {
        _isLoading = false;
        _isInitialized = true;
      });
    } catch (e) {
      print('초기 데이터 로드 실패: $e');
      setState(() {
        _isLoading = false;
        _isMapError = true;
      });
    }
  }
  
  /// 위치 권한 요청
  Future<void> _requestLocationPermission() async {
    try {
      final locationService = location_pkg.Location();
      bool serviceEnabled = await locationService.serviceEnabled();
      
      if (!serviceEnabled) {
        serviceEnabled = await locationService.requestService();
        if (!serviceEnabled) {
          setState(() {
            _locationPermissionGranted = false;
          });
          return;
        }
      }
      
      location_pkg.PermissionStatus permissionStatus = await locationService.hasPermission();
      
      if (permissionStatus == location_pkg.PermissionStatus.denied) {
        permissionStatus = await locationService.requestPermission();
        if (permissionStatus != location_pkg.PermissionStatus.granted) {
          setState(() {
            _locationPermissionGranted = false;
          });
          return;
        }
      }
      
      setState(() {
        _locationPermissionGranted = true;
      });
    } catch (e) {
      print('위치 권한 요청 실패: $e');
      setState(() {
        _locationPermissionGranted = false;
      });
    }
  }
  
  /// 현재 위치 가져오기
  Future<void> _getCurrentLocation() async {
    try {
      final locationData = await location_pkg.Location().getLocation();
      
      if (locationData.latitude == null || locationData.longitude == null) {
        print('위치 정보를 가져올 수 없습니다.');
        return;
      }
      
      final position = Position(
        latitude: locationData.latitude,
        longitude: locationData.longitude,
      );
      
      // 현재 위치로 카메라 이동
      await _moveCamera(position);
      
      // 현재 위치 마커 추가
      _addMyLocationMarker(position);
    } catch (e) {
      print('현재 위치 가져오기 실패: $e');
    }
  }
  
  /// 지도 스타일 설정 메서드
  Future<void> _setMapStyle(GoogleMapController controller) async {
    try {
      await controller.setMapStyle(_isBlackAndWhiteTheme ? _mapStyle : null);
    } catch (e) {
      print('지도 스타일 설정 실패: $e');
    }
  }
  
  /// 위치 정보를 이용해 카메라 이동
  Future<void> _moveCamera(Position position) async {
    try {
      final GoogleMapController controller = await _controller.future;
      
      // null 체크 후 안전하게 LatLng 생성
      if (position.latitude != null && position.longitude != null) {
        await controller.animateCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(
              target: LatLng(position.latitude!, position.longitude!),
              zoom: MapConstants.defaultZoom,
            ),
          ),
        );
      } else {
        print('위치 정보가 null입니다.');
      }
    } catch (e) {
      print('카메라 이동 실패: $e');
    }
  }
  
  /// 내 위치 마커 추가
  void _addMyLocationMarker(Position position) {
    if (position.latitude == null || position.longitude == null) {
      print('위치 정보가 null입니다.');
      return;
    }
    
    setState(() {
      _userMarker = Marker(
        markerId: const MarkerId('user_location'),
        position: LatLng(position.latitude!, position.longitude!),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: '내 위치'),
      );
      
      _markers.removeWhere((marker) => marker.markerId.value == 'user_location');
      _markers.add(_userMarker!);
    });
  }
  
  /// 맵 생성 완료 콜백
  void _onMapCreated(GoogleMapController controller) async {
    if (!_controller.isCompleted) {
      _controller.complete(controller);
    }
    
    try {
      await _setMapStyle(controller);
      setState(() {
        _isMapLoaded = true;
      });
    } catch (e) {
      print('맵 생성 완료 콜백 실패: $e');
    }
  }
  
  /// 검색 결과 처리
  Future<void> _onSearchComplete(String query) async {
    if (query.isEmpty) return;
    
    setState(() {
      _isSearching = true;
      _showSearchResults = false; // 검색 결과 컨테이너를 표시하지 않음
    });
    
    try {
      final results = await _placesService.searchPlaces(query);
      
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
      
      if (results.isNotEmpty) {
        // 첫 번째 결과로 카메라 이동 및 마커 추가
        final firstResult = results.first;
        
        if (firstResult.latitude != null && firstResult.longitude != null) {
          final position = Position(
            latitude: firstResult.latitude,
            longitude: firstResult.longitude,
          );
          
          await _moveCamera(position);
          _addSearchResultMarker(firstResult);
        }
      }
    } catch (e) {
      print('검색 오류: $e');
      setState(() {
        _isSearching = false;
      });
    }
  }
  
  /// 검색 결과 마커 추가
  void _addSearchResultMarker(PlaceResult place) {
    if (place.latitude == null || place.longitude == null) {
      print('위치 정보가 null입니다.');
      return;
    }
    
    setState(() {
      _searchResultMarker = Marker(
        markerId: MarkerId('search_${place.placeId}'),
        position: LatLng(place.latitude!, place.longitude!),
        infoWindow: InfoWindow(
          title: place.name,
          snippet: place.address,
        ),
      );
      
      _markers.removeWhere((marker) => 
        marker.markerId.value.startsWith('search_'));
      _markers.add(_searchResultMarker!);
    });
  }
  
  /// 검색 결과 선택
  void _selectSearchResult(PlaceResult place) async {
    if (place.latitude == null || place.longitude == null) {
      return;
    }
    
    try {
      final position = Position(
        latitude: place.latitude,
        longitude: place.longitude,
      );
      
      await _moveCamera(position);
      _addSearchResultMarker(place);
      
      setState(() {
        _showSearchResults = false;
      });
    } catch (e) {
      print('검색 결과 선택 오류: $e');
    }
  }
  
  /// 구글 맵 위젯 생성
  Widget _buildMap() {
    return GoogleMap(
      initialCameraPosition: _cameraPosition,
      mapType: MapType.normal,
      markers: _markers,
      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      compassEnabled: true,
      onMapCreated: (GoogleMapController controller) {
        // 지도 컨트롤러 생성 후 지연 처리하여 안정성 향상
        Future.delayed(Duration(milliseconds: 300), () {
          _onMapCreated(controller);
        });
      },
      padding: EdgeInsets.only(
        bottom: 80,
        top: MediaQuery.of(context).padding.top + 60,
      ),
    );
  }
  
  @override
  void dispose() {
    _searchController.dispose();
    _mapAnimationController.dispose();
    _detailPanelController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 지도
          _buildMap(),
          
          // 검색 바
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 15,
            right: 15,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        hintText: '장소 검색',
                        border: InputBorder.none,
                      ),
                      onSubmitted: (value) => _onSearchComplete(value),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search),
                    onPressed: () => _onSearchComplete(_searchController.text),
                  ),
                ],
              ),
            ),
          ),
          
          // 로딩 인디케이터
          if (_isLoading) const LoadingIndicator(),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // 내 위치 버튼
          FloatingActionButton(
            heroTag: 'location_button',
            mini: true,
            backgroundColor: Colors.white,
            child: const Icon(
              Icons.my_location,
              color: Colors.black87,
            ),
            onPressed: _getCurrentLocation,
          ),
          const SizedBox(height: 10),
          
          // 흑백 테마 전환 버튼
          FloatingActionButton(
            heroTag: 'theme_button',
            mini: true,
            backgroundColor: Colors.white,
            child: Icon(
              _isBlackAndWhiteTheme ? Icons.color_lens : Icons.color_lens_outlined,
              color: Colors.black87,
            ),
            onPressed: () async {
              setState(() {
                _isBlackAndWhiteTheme = !_isBlackAndWhiteTheme;
              });
              
              try {
                final controller = await _controller.future;
                await _setMapStyle(controller);
              } catch (e) {
                print('테마 변경 실패: $e');
              }
            },
          ),
        ],
      ),
    );
  }
} 