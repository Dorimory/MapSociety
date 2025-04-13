import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import 'package:location/location.dart' as location_pkg;
import 'package:flutter/foundation.dart' show kIsWeb, kDebugMode;
import 'dart:io' show Platform;

import '../models/location_model.dart';
import '../models/place_result.dart';
import '../models/comment_model.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/comment_service.dart';
import '../services/places_service.dart';
import '../utils/constants.dart';
import '../utils/comment_cluster_manager.dart';
import '../utils/http_exception.dart';
import '../widgets/comment_list.dart';
import '../widgets/comment_overlay.dart';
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
  
  /// 댓글 클러스터 관리자
  late CommentClusterManager _commentClusterManager;
  
  /// 블록 ID별 위치 정보 맵
  final Map<int, LatLng> _blockLocations = {};
  
  /// 블록 ID별 도로명 주소 맵
  final Map<int, String> _blockAddresses = {};
  
  /// 블록 ID별 행정구역(동) ID 맵
  final Map<int, int> _blockToDistrictMap = {};
  
  /// 행정구역(동) ID별 위치 정보 맵
  final Map<int, LatLng> _districtLocations = {};
  
  /// 행정구역(동) ID별 이름 맵
  final Map<int, String> _districtNames = {};
  
  /// 댓글 오버레이 표시 여부
  bool _showCommentOverlay = true;
  
  /// 현재 선택된 블록 ID
  int? _selectedBlockId;
  
  @override
  void initState() {
    super.initState();
    
    // 초기화
    _controller = Completer<GoogleMapController>();
    _commentClusterManager = CommentClusterManager();
    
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
    
    // 초기 위치 설정 (서울시청)
    _cameraPosition = const CameraPosition(
      target: LatLng(
        MapConstants.defaultLatitude,
        MapConstants.defaultLongitude,
      ),
      zoom: 7.0, // 한반도 전체가 보이는 낮은 줌 레벨
    );
    
    // 초기화
    _initializeMap();
    
    // 더미 블록 데이터 생성
    _createDummyBlockData();
    
    // 더미 댓글 데이터 생성 (서울 및 전국 지역 모두)
    _createAllDummyComments(includeNational: true, includeSeoul: true);
    
    // 사용자 정보 확인 후 댓글 데이터 로드
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authService = Provider.of<AuthService>(context, listen: false);
      
      // 사용자 인증 상태 확인
      if (authService.isAuth) {
        _loadCommentData();
      }
    });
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
          // 구글 맵
          GoogleMap(
            mapType: MapType.normal,
            initialCameraPosition: _cameraPosition,
            onMapCreated: (GoogleMapController controller) {
              controller.setMapStyle(_mapStyle);
              _controller.complete(controller);
              _isMapLoaded = true;
              
              // 지도 로드 후 클러스터 업데이트
              _updateClusters();
              
              // 디버깅용 로그 추가
              if (kDebugMode) {
                print("지도 로드 완료 - 클러스터 마커 수: ${_commentClusterManager.clusterMarkers.length}");
                print("클러스터 목록: ${_commentClusterManager.clusters.keys.toList()}");
                
                // 전국 지역 블록 ID 출력
                final nationalBlockIds = _blockLocations.keys.where((id) => id >= 100).toList();
                print("전국 지역 블록 ID: $nationalBlockIds");
                
                // 전국 지역 블록별 댓글 개수 출력
                final commentService = Provider.of<CommentService>(context, listen: false);
                for (final blockId in nationalBlockIds) {
                  final comments = commentService.comments[blockId] ?? [];
                  print("블록 $blockId의 댓글 수: ${comments.length}");
                }
              }
            },
            markers: {
              // 사용자 위치 마커
              if (_userMarker != null) _userMarker!,
              
              // 검색 결과 마커
              if (_searchResultMarker != null) _searchResultMarker!,
              
              // 클러스터 마커 (줌 레벨이 임계값보다 작을 때만 표시)
              if (_cameraPosition.zoom < MapConstants.commentContainerZoomThreshold)
                ..._commentClusterManager.clusterMarkers.values,
            },
            myLocationEnabled: _locationPermissionGranted,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            onCameraMove: (CameraPosition position) {
              // 이전 줌 레벨과 현재 줌 레벨이 임계값을 기준으로 변경되었는지 확인
              bool zoomCrossedThreshold = (_cameraPosition.zoom < MapConstants.commentContainerZoomThreshold && position.zoom >= MapConstants.commentContainerZoomThreshold) ||
                                         (_cameraPosition.zoom >= MapConstants.commentContainerZoomThreshold && position.zoom < MapConstants.commentContainerZoomThreshold);
              
              // 줌 레벨이 임계값을 기준으로 변경되었다면 즉시 오버레이 업데이트
              if (zoomCrossedThreshold && _controller.isCompleted) {
                // 상태 업데이트를 예약하여 빌드 주기 충돌 방지
                Future.microtask(() {
                  setState(() {
                    _cameraPosition = position;
                  });
                });
              } else {
                // 일반적인 카메라 이동 처리
                _cameraPosition = position;
              }
            },
            onCameraIdle: () {
              // 카메라 이동 종료 시 클러스터 및 오버레이 업데이트
              _updateClusters();
              
              // 디버깅용 로그 (카메라 이동 후)
              if (kDebugMode) {
                print("카메라 이동 완료 - 현재 위치: ${_cameraPosition.target}, 줌: ${_cameraPosition.zoom}");
                print("클러스터 마커 수: ${_commentClusterManager.clusterMarkers.length}");
              }
              
              // UI 명시적 갱신
              setState(() {}); // 마커 표시 상태 갱신
            },
          ),
          
          // 댓글 오버레이
          if (_controller.isCompleted && _showCommentOverlay)
            FutureBuilder<GoogleMapController>(
              future: _controller.future,
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const SizedBox.shrink();
                
                return CommentOverlay(
                  mapController: snapshot.data!,
                  clusterManager: _commentClusterManager,
                  blockLocations: _blockLocations,
                  blockAddresses: _blockAddresses,
                  districtLocations: _districtLocations,
                  districtNames: _districtNames,
                  blockToDistrictMap: _blockToDistrictMap,
                  cameraPosition: _cameraPosition,
                  visible: _showCommentOverlay,
                  onRefreshClusters: _updateClusters,
                  onShowBlockComments: _showBlockCommentsModal,
                  onShowDistrictComments: _showDistrictCommentsModal,
                  commentContainerZoomThreshold: MapConstants.commentContainerZoomThreshold,
                );
              },
            ),
          
          // 검색 바
          Positioned(
            top: MediaQuery.of(context).padding.top + SizeConstants.paddingMedium,
            left: SizeConstants.paddingMedium,
            right: SizeConstants.paddingMedium,
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(SizeConstants.borderRadiusMedium),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
                    child: TextField(
                      controller: _searchController,
                decoration: InputDecoration(
                  hintText: '위치 검색...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _showSearchResults = false;
                              _searchResults = [];
                              _searchResultMarker = null;
                            });
                          },
                        )
                      : null,
                        border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: SizeConstants.paddingMedium,
                    vertical: SizeConstants.paddingMedium,
                  ),
                ),
                onChanged: (value) {
                  // 검색어가 변경될 때마다 디바운스 타이머로 검색 실행
                  if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
                  _debounceTimer = Timer(
                    const Duration(milliseconds: 500),
                    () {
                      if (value.trim().length >= 2) {
                        _searchPlaces(value);
                      } else {
                        setState(() {
                          _showSearchResults = false;
                          _searchResults = [];
                        });
                      }
                    },
                  );
                },
              ),
            ),
          ),
          
          // 검색 결과 목록
          if (_showSearchResults)
            Positioned(
              top: MediaQuery.of(context).padding.top + 70,
              left: SizeConstants.paddingMedium,
              right: SizeConstants.paddingMedium,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(SizeConstants.borderRadiusMedium),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: _isSearching
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(SizeConstants.paddingMedium),
                          child: LoadingIndicator(size: 24),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: _searchResults.length,
                        itemBuilder: (context, index) {
                          final place = _searchResults[index];
                          return ListTile(
                            title: Text(place.name),
                            subtitle: Text(
                              place.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              _selectSearchResult(place);
                            },
                          );
                        },
                      ),
              ),
            ),
          
          // 액션 버튼들 (우측 하단)
          Positioned(
            bottom: SizeConstants.paddingLarge,
            right: SizeConstants.paddingMedium,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
        children: [
                // 현재 위치 버튼
          FloatingActionButton(
                  heroTag: 'location',
            mini: true,
                  backgroundColor: Theme.of(context).cardColor,
                  onPressed: _moveToCurrentLocation,
                  child: Icon(
              Icons.my_location,
                    color: Theme.of(context).primaryColor,
            ),
          ),
          
                const SizedBox(height: SizeConstants.spacingMedium),
                
                // 댓글 오버레이 토글 버튼
          FloatingActionButton(
                  heroTag: 'comments',
            mini: true,
                  backgroundColor: _showCommentOverlay
                      ? Theme.of(context).primaryColor
                      : Theme.of(context).cardColor,
                  onPressed: () {
                    setState(() {
                      _showCommentOverlay = !_showCommentOverlay;
                    });
                  },
            child: Icon(
                    _showCommentOverlay ? Icons.comment : Icons.comment_outlined,
                    color: _showCommentOverlay
                        ? Colors.white
                        : Theme.of(context).primaryColor,
                  ),
                ),
                
                const SizedBox(height: SizeConstants.spacingMedium),
                
                // 댓글 작성 버튼
                FloatingActionButton(
                  heroTag: 'add',
                  backgroundColor: Theme.of(context).primaryColor,
                  onPressed: _showAddCommentDialog,
                  child: const Icon(Icons.add_comment),
                ),
              ],
            ),
          ),
          
          // 로딩 인디케이터
          if (_isLoading)
            const Positioned.fill(
              child: LoadingIndicator(),
            ),
          
          // 지도 오류 표시
          if (_isMapError)
            Positioned.fill(
              child: Container(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 48,
                        color: Colors.red,
                      ),
                      const SizedBox(height: SizeConstants.spacingMedium),
                      Text(
                        '지도를 로드하는 중 오류가 발생했습니다.',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: SizeConstants.spacingLarge),
                      ElevatedButton(
                        onPressed: _initializeMap,
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
  
  /// 댓글 작성 다이얼로그 표시
  void _showAddCommentDialog() {
    final authService = Provider.of<AuthService>(context, listen: false);
    
    // 로그인 확인
    if (!authService.isAuth) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('댓글을 작성하려면 로그인이 필요합니다.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    // 댓글 작성 컨트롤러
    final commentController = TextEditingController();
    
    // 선택된 블록 ID
    int? selectedBlockId;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('댓글 작성'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 위치 선택 드롭다운
              DropdownButtonFormField<int>(
                decoration: const InputDecoration(
                  labelText: '위치 선택',
                  border: OutlineInputBorder(),
                ),
                items: _blockAddresses.entries.map((entry) {
                  return DropdownMenuItem<int>(
                    value: entry.key,
                    child: Text(
                      entry.value,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  selectedBlockId = value;
                },
                hint: const Text('댓글을 작성할 위치를 선택하세요'),
              ),
              
              const SizedBox(height: SizeConstants.spacingMedium),
              
              // 댓글 입력 필드
              TextField(
                controller: commentController,
                decoration: const InputDecoration(
                  labelText: '댓글 내용',
                  border: OutlineInputBorder(),
                  hintText: '댓글을 입력하세요...',
                ),
                maxLines: 3,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('취소'),
            ),
            ElevatedButton(
            onPressed: () async {
                // 입력 검증
                if (selectedBlockId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('위치를 선택해주세요.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                
                final content = commentController.text.trim();
                if (content.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('댓글 내용을 입력해주세요.'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
                
                try {
                  // 댓글 작성 처리
                  final commentService = Provider.of<CommentService>(context, listen: false);
                  final random = Random();
                  
                  // 테스트 용 더미 댓글 생성
                  final comment = Comment(
                    commentId: 50000 + random.nextInt(10000),
                    userId: 9999,
                    username: '현재 사용자',
                    blockId: selectedBlockId!,
                    content: content,
                    likes: 0,
                    dislikes: 0,
                    createdAt: DateTime.now(),
                  );
                  
                  // 댓글 서비스에 댓글 추가
                  commentService.addDummyComment(selectedBlockId!, comment);
                  
                  // 클러스터 관리자에 댓글 추가
                  _commentClusterManager.addComment(selectedBlockId!, comment);
                  
                  // 클러스터 업데이트
                  _updateClusters();
                  
                  Navigator.of(context).pop();
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('댓글이 작성되었습니다.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (error) {
                  Navigator.of(context).pop();
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        error is HttpException 
                          ? error.getFriendlyMessage()
                          : '댓글 작성 중 오류가 발생했습니다.'
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('작성'),
            ),
          ],
        );
      },
    );
  }
  
  /// 댓글 데이터 로드
  Future<void> _loadCommentData() async {
    final commentService = Provider.of<CommentService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    if (!authService.isAuth) return;
    
              setState(() {
      _isLoading = true;
              });
              
              try {
      // 각 블록의 댓글 로드
      for (final blockId in _blockLocations.keys) {
        try {
          final comments = await commentService.fetchComments(
            blockId,
            authService.token!,
            sort: 'likes',
          );
          
          // 클러스터 관리자에 댓글 데이터 추가
          _commentClusterManager.updateComments(blockId, comments);
        } catch (error) {
          if (kDebugMode) {
            print('블록 $blockId 댓글 로드 오류: $error');
          }
        }
      }
      
      // 전국 지역 댓글 데이터 추가 (블록 ID 100-149)
      for (int blockId = 100; blockId < 150; blockId++) {
        // 해당 블록 위치 정보가 있는 경우에만 댓글 로드
        if (_blockLocations.containsKey(blockId)) {
          try {
            final comments = await commentService.fetchComments(
              blockId, 
              authService.token!,
              sort: 'likes',
            );
            
            // 클러스터 관리자에 댓글 데이터 추가
            _commentClusterManager.updateComments(blockId, comments);
          } catch (error) {
            if (kDebugMode) {
              print('전국 지역 블록 $blockId 댓글 로드 오류: $error');
            }
          }
        }
      }
      
      // 클러스터 업데이트
      _updateClusters();
      
    } catch (error) {
      if (kDebugMode) {
        print('댓글 데이터 로드 오류: $error');
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is HttpException 
                ? error.getFriendlyMessage()
                : '댓글 데이터를 불러오는 중 오류가 발생했습니다.'
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  /// 모든 더미 댓글 데이터 생성 (서울 및 전국 지역)
  void _createAllDummyComments({bool includeNational = true, bool includeSeoul = true}) {
    final commentService = Provider.of<CommentService>(context, listen: false);
    final random = Random();
    
    // 모든 블록에 대해 댓글 생성
    for (final blockId in _blockLocations.keys) {
      // 서울 지역 블록 (1-50)만 처리할지 결정
      if (!includeSeoul && blockId <= 50) continue;
      
      // 전국 지역 블록 (51 이상)만 처리할지 결정
      if (!includeNational && blockId > 50) continue;
      
      // 각 블록별로 임의의 댓글 5-10개 생성
      final commentCount = random.nextInt(6) + 5; // 5~10개
      
      for (int i = 0; i < commentCount; i++) {
        // 임의의 댓글 내용 생성
        final userId = random.nextInt(100) + 1;
        final username = '사용자${userId}';
        
        // 해당 지역에 맞는 댓글 내용 생성
        String content;
        
        // 블록 ID가 50보다 크면 전국 지역, 아니면 서울 지역
        if (blockId > 50) {
          // 해당 블록의 지역(district) 정보 가져오기
          final districtId = _blockToDistrictMap[blockId];
          final districtName = _districtNames[districtId] ?? '알 수 없는 지역';
          
          // 지역명에서 첫 번째 공백 이전의 텍스트 추출 (예: '부산 해운대구' -> '부산')
          final regionName = districtName.split(' ')[0];
          
          // 지역별 랜덤 댓글 생성
          content = _getRandomComment(regionName);
        } else {
          // 서울 지역 댓글
          final comments = [
            '이 근처에 맛집 많아요! 특히 ○○식당 강추!',
            '주차하기 좀 힘든 것 같아요. 대중교통 추천!',
            '여기 분위기 너무 좋아요. 데이트 코스로 딱이에요.',
            '오늘 날씨 좋아서 산책하기 좋네요!',
            '이 근처에 카페 괜찮은 곳 있을까요?',
            '정말 멋진 장소인 것 같아요. 사진 찍기 좋아요!',
            '여기 자주 오는데 항상 좋아요. 강추합니다!',
            '처음 와봤는데 생각보다 괜찮네요!',
            '주변에 편의점 어디 있나요?',
            '오늘 사람이 많아서 좀 복잡했어요.',
            '이 동네 집값이 많이 올랐다던데 맞나요?',
            '주변에 주차장 있는 곳 추천해주세요!',
            '여긴 밤에 오면 더 예쁜 것 같아요. 야경이 좋아요!',
            '아이들과 오기 좋은 곳인 것 같아요.',
            '여기 근처에 유명한 빵집 있다던데 어디죠?',
          ];
          
          content = comments[random.nextInt(comments.length)];
        }
        
        // 좋아요/싫어요 수 랜덤 생성
        final likes = random.nextInt(100); // 0~99
        final dislikes = random.nextInt(10); // 0~9
        
        // 생성 시점 랜덤 설정 (최근 30일 내)
        final daysAgo = random.nextInt(30); // 최근 30일 이내
        final createdAt = DateTime.now().subtract(Duration(days: daysAgo));
        
        // 댓글 ID 생성 (블록ID와 인덱스를 활용해 고유한 ID 생성)
        final commentId = 10000 + (blockId * 100) + i;
        
        // 댓글 객체 생성
        final comment = Comment(
          commentId: commentId,
          userId: userId,
          username: username,
          blockId: blockId,
          content: content,
          likes: likes,
          dislikes: dislikes,
          createdAt: createdAt,
        );
        
        // 댓글 서비스에 추가
        commentService.addDummyComment(blockId, comment);
        
        // 댓글 클러스터 관리자에 추가
        _commentClusterManager.addComment(blockId, comment);
      }
      
      if (kDebugMode) {
        final comments = commentService.comments[blockId] ?? [];
        print('블록 $blockId (${_blockAddresses[blockId]})에 ${comments.length}개의 댓글 생성 완료');
      }
    }
    
    // 클러스터 업데이트
    _updateClusters();
    
    // 상태 업데이트 (중요: 마커 및 UI 갱신을 위해)
    setState(() {
      if (kDebugMode) {
        print('댓글 생성 후 UI 업데이트 - 마커 수: ${_commentClusterManager.clusterMarkers.length}');
      }
    });
  }
  
  /// 업데이트된 클러스터 정보 출력
  void _printClusterInfo() {
    if (kDebugMode) {
      print('현재 댓글 클러스터 상태:');
      print('- 클러스터 마커 수: ${_commentClusterManager.clusterMarkers.length}');
      print('- 클러스터 개수: ${_commentClusterManager.clusters.length}');
      
      // 각 블록별 댓글 수 계산
      final commentService = Provider.of<CommentService>(context, listen: false);
      int totalComments = 0;
      for (final blockId in _blockLocations.keys) {
        final comments = commentService.comments[blockId] ?? [];
        totalComments += comments.length;
      }
      print('- 총 댓글 수: $totalComments');
    }
  }
  
  /// 지역별 랜덤 댓글 생성
  String _getRandomComment(String regionName) {
    final random = Random();
    
    // 지역별 특화 댓글 템플릿
    final Map<String, List<String>> regionComments = {
      '부산': [
        '부산 해운대 너무 아름다워요!',
        '광안리 불꽃축제 정말 멋졌어요.',
        '이 근처에 맛있는 해산물 식당 아시는 분?',
        '부산 여행 중인데 가볼만한 곳 추천해주세요!',
        '부산 사투리 너무 귀여워요~',
        '자갈치시장 방문했는데 정말 신선한 해산물이 많아요.',
        '부산 냉면 맛집 어디인가요?',
        '영도다리 뷰가 정말 멋져요.',
      ],
      '대구': [
        '대구 막창 여기가 제일 맛있어요!',
        '83타워에서 야경 구경하기 좋아요.',
        '동성로 쇼핑하기 좋네요.',
        '이월드 놀러 왔어요. 재밌어요!',
        '약령시장 구경 중이에요.',
        '대구 사람들 정이 많아요~',
        '이 근처에 카페 추천해주세요!',
      ],
      '인천': [
        '송도 센트럴파크 산책하기 좋아요.',
        '영종도 바다 뷰가 정말 멋져요.',
        '차이나타운 음식 맛있어요!',
        '월미도 놀이공원 재밌어요.',
        '인천공항 근처 맛집 어디 있나요?',
        '인천 여행 중인데 추천할 만한 곳 있을까요?',
      ],
      '광주': [
        '충장로 쇼핑하기 좋아요!',
        '광주 맛집 추천해주세요.',
        '무등산 등산 코스 어떤게 좋을까요?',
        '광주비엔날레 관람 중이에요.',
        '광주 사람들이 정말 친절해요.',
        '이 근처에 유명한 한정식집 있나요?',
      ],
      '대전': [
        '엑스포 과학공원 구경 중이에요.',
        '대전 성심당 빵 정말 맛있어요!',
        '유성온천 다녀왔어요. 피로가 싹 풀렸어요.',
        '대전 근처 등산코스 추천해주세요.',
        '이 동네 맛집 어디인가요?',
      ],
      '울산': [
        '울산 대왕암공원 경치가 정말 좋아요.',
        '태화강 십리대숲 산책하기 좋아요.',
        '울산 고래축제 재밌어요!',
        '울산 12봉 등산 코스 어떤가요?',
        '이 근처 해산물 맛집 추천해주세요.',
      ],
      '제주': [
        '제주도 날씨가 정말 좋아요!',
        '성산일출봉 일출 너무 아름다워요.',
        '우도 가는 배 시간표 어디서 볼 수 있나요?',
        '한라산 등반 코스 추천해주세요.',
        '제주 흑돼지 맛집 어디인가요?',
        '올레길 걷기 좋아요.',
        '중문 해변이 생각보다 아름답네요.',
        '제주 감귤 너무 맛있어요!',
      ],
      '강원': [
        '강원도 설악산 경치가 정말 멋져요.',
        '춘천 닭갈비 맛집 추천해주세요.',
        '강릉 커피거리 카페 추천해주세요.',
        '정동진 일출 보러 왔어요.',
        '속초 중앙시장 맛집 어디인가요?',
        '평창 스키장 방문 계획 중이에요.',
      ],
      '전주': [
        '전주 한옥마을 구경 중이에요.',
        '전주 비빔밥 맛집 추천해주세요.',
        '이 근처에 유명한 한정식집 있나요?',
        '전주 한지박물관 너무 좋았어요.',
        '경기전 야경이 아름다워요.',
      ],
    };
    
    // 기본 댓글 목록 (해당 지역에 특화된 댓글이 없을 경우 사용)
    final defaultComments = [
      '$regionName 여행 중인데 너무 좋아요!',
      '이 동네 분위기가 정말 좋네요.',
      '여기 근처 맛집 추천해주세요.',
      '오늘 날씨 좋아서 산책하기 좋아요.',
      '$regionName에 처음 왔는데 생각보다 좋네요!',
      '주변에 가볼만한 곳 있을까요?',
      '이 근처에 주차하기 괜찮은 곳 어디 있나요?',
      '지역 특산품 살 수 있는 곳 추천해주세요.',
    ];
    
    // 해당 지역의 특화 댓글이 있으면 사용, 없으면 기본 댓글 사용
    final comments = regionComments[regionName] ?? defaultComments;
    
    return comments[random.nextInt(comments.length)];
  }
  
  /// 지도 초기화
  Future<void> _initializeMap() async {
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
        _isMapError = false;
      });
    } catch (e) {
      print('지도 초기화 실패: $e');
      setState(() {
        _isLoading = false;
        _isMapError = true;
      });
    }
  }

  /// 장소 검색
  Future<void> _searchPlaces(String query) async {
    if (query.isEmpty) return;
    
    setState(() {
      _isSearching = true;
      _showSearchResults = true;
    });
    
    try {
      final results = await _placesService.searchPlaces(query);
      
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    } catch (e) {
      print('검색 오류: $e');
      setState(() {
        _isSearching = false;
      });
    }
  }

  /// 현재 위치로 이동
  Future<void> _moveToCurrentLocation() async {
    try {
      setState(() {
        _isLoading = true;
      });
      
      // 위치 권한 확인
      if (!_locationPermissionGranted) {
        await _requestLocationPermission();
        if (!_locationPermissionGranted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('위치 권한이 필요합니다.'),
              backgroundColor: Colors.red,
            ),
          );
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }
      
      // 현재 위치 가져오기
      final locationData = await location_pkg.Location().getLocation();
      
      if (locationData.latitude == null || locationData.longitude == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('위치 정보를 가져올 수 없습니다.'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
        return;
      }
      
      // 컨트롤러 가져오기
                final controller = await _controller.future;
      
      // 카메라 이동
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(locationData.latitude!, locationData.longitude!),
          MapConstants.defaultZoom,
        ),
      );
      
      // 마커 추가
      setState(() {
        _userMarker = Marker(
          markerId: const MarkerId('user_location'),
          position: LatLng(locationData.latitude!, locationData.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: const InfoWindow(title: '내 위치'),
        );
      });
      
      setState(() {
        _isLoading = false;
      });
              } catch (e) {
      print('현재 위치로 이동 실패: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('현재 위치로 이동하는데 실패했습니다.'),
          backgroundColor: Colors.red,
        ),
      );
      setState(() {
        _isLoading = false;
      });
    }
  }

  // max 함수 정의
  double max(double a, double b) {
    return a > b ? a : b;
  }

  /// 더미 블록 데이터 생성
  void _createDummyBlockData() {
    // 서울시 주요 지역 더미 데이터 (블록)
    final dummyBlockData = [
      // 서울 지역 (블록 ID: 1-50)
      {
        'blockId': 1,
        'address': '테헤란로 1-10',
        'location': const LatLng(37.5024, 127.0303),
        'districtId': 1, // 강남구
      },
      {
        'blockId': 2,
        'address': '테헤란로 11-20',
        'location': const LatLng(37.5032, 127.0330),
        'districtId': 1, // 강남구
      },
      {
        'blockId': 3,
        'address': '강남대로 1-20',
        'location': const LatLng(37.4968, 127.0280),
        'districtId': 2, // 서초구
      },
      {
        'blockId': 4,
        'address': '강남대로 21-40',
        'location': const LatLng(37.4980, 127.0270),
        'districtId': 2, // 서초구
      },
      {
        'blockId': 5,
        'address': '월드컵로 212',
        'location': const LatLng(37.5565, 126.9090),
        'districtId': 3, // 마포구
      },
      {
        'blockId': 6,
        'address': '와우산로 94',
        'location': const LatLng(37.5545, 126.9100),
        'districtId': 3, // 마포구
      },
      {
        'blockId': 7,
        'address': '종로 1-10',
        'location': const LatLng(37.5703, 126.9800),
        'districtId': 4, // 종로구
      },
      {
        'blockId': 8,
        'address': '종로 11-20',
        'location': const LatLng(37.5710, 126.9810),
        'districtId': 4, // 종로구
      },
      {
        'blockId': 9,
        'address': '여의동로 1-10',
        'location': const LatLng(37.5220, 126.9070),
        'districtId': 5, // 영등포구
      },
      {
        'blockId': 10,
        'address': '여의동로 11-20',
        'location': const LatLng(37.5210, 126.9075),
        'districtId': 5, // 영등포구
      },
      // 추가 마포구 도로 데이터
      {
        'blockId': 15,
        'address': '홍익로 3길',
        'location': const LatLng(37.5530, 126.9242),
        'districtId': 3, // 마포구
      },
      {
        'blockId': 16,
        'address': '양화로 15길',
        'location': const LatLng(37.5551, 126.9235),
        'districtId': 3, // 마포구
      },
      {
        'blockId': 17,
        'address': '서교동 395-18',
        'location': const LatLng(37.5538, 126.9190),
        'districtId': 3, // 마포구
      },
      
      // 부산 지역 (블록 ID: 51-70)
      {
        'blockId': 51,
        'address': '해운대해변로 264',
        'location': const LatLng(35.1586, 129.1598),
        'districtId': 100, // 해운대구
      },
      {
        'blockId': 52,
        'address': '해운대해변로 280',
        'location': const LatLng(35.1580, 129.1610),
        'districtId': 100, // 해운대구
      },
      {
        'blockId': 53,
        'address': '해운대해변로 300',
        'location': const LatLng(35.1575, 129.1630),
        'districtId': 100, // 해운대구
      },
      {
        'blockId': 54,
        'address': '광안해변로 219',
        'location': const LatLng(35.1531, 129.1182),
        'districtId': 101, // 수영구
      },
      {
        'blockId': 55,
        'address': '광안해변로 240',
        'location': const LatLng(35.1526, 129.1192),
        'districtId': 101, // 수영구
      },
      {
        'blockId': 56,
        'address': '광안해변로 260',
        'location': const LatLng(35.1520, 129.1200),
        'districtId': 101, // 수영구
      },
      {
        'blockId': 57,
        'address': '국제시장로 49',
        'location': const LatLng(35.0981, 129.0307),
        'districtId': 102, // 중구
      },
      {
        'blockId': 58,
        'address': '국제시장로 60',
        'location': const LatLng(35.0990, 129.0320),
        'districtId': 102, // 중구
      },
      {
        'blockId': 59,
        'address': '용두산공원길 37-55',
        'location': const LatLng(35.1001, 129.0330),
        'districtId': 102, // 중구
      },
      
      // 대구 지역 (블록 ID: 71-85)
      {
        'blockId': 71,
        'address': '동성로 2길',
        'location': const LatLng(35.8707, 128.5959),
        'districtId': 110, // 중구
      },
      {
        'blockId': 72,
        'address': '동성로 10길',
        'location': const LatLng(35.8715, 128.5970),
        'districtId': 110, // 중구
      },
      {
        'blockId': 73,
        'address': '동성로 20길',
        'location': const LatLng(35.8720, 128.5980),
        'districtId': 110, // 중구
      },
      {
        'blockId': 74,
        'address': '수성못로 92',
        'location': const LatLng(35.8186, 128.6247),
        'districtId': 111, // 수성구
      },
      {
        'blockId': 75,
        'address': '수성못로 100',
        'location': const LatLng(35.8195, 128.6260),
        'districtId': 111, // 수성구
      },
      {
        'blockId': 76,
        'address': '수성못로 120',
        'location': const LatLng(35.8200, 128.6280),
        'districtId': 111, // 수성구
      },
      
      // 인천 지역 (블록 ID: 86-95)
      {
        'blockId': 86,
        'address': '송도 센트럴파크로 123',
        'location': const LatLng(37.3947, 126.6352),
        'districtId': 115, // 연수구
      },
      {
        'blockId': 87,
        'address': '송도 컨벤시아대로 165',
        'location': const LatLng(37.3935, 126.6365),
        'districtId': 115, // 연수구
      },
      {
        'blockId': 88,
        'address': '송도 국제대로 158',
        'location': const LatLng(37.3925, 126.6340),
        'districtId': 115, // 연수구
      },
      {
        'blockId': 89,
        'address': '차이나타운로 56',
        'location': const LatLng(37.4738, 126.6179),
        'districtId': 116, // 중구
      },
      {
        'blockId': 90,
        'address': '신포로 23길',
        'location': const LatLng(37.4745, 126.6170),
        'districtId': 116, // 중구
      },
      {
        'blockId': 91,
        'address': '월미문화로 20',
        'location': const LatLng(37.4730, 126.6160),
        'districtId': 116, // 중구
      },
      
      // 광주 지역 (블록 ID: 96-105)
      {
        'blockId': 96,
        'address': '충장로 1가',
        'location': const LatLng(35.1454, 126.9157),
        'districtId': 120, // 동구
      },
      {
        'blockId': 97,
        'address': '충장로 2가',
        'location': const LatLng(35.1460, 126.9167),
        'districtId': 120, // 동구
      },
      {
        'blockId': 98,
        'address': '충장로 3가',
        'location': const LatLng(35.1467, 126.9177),
        'districtId': 120, // 동구
      },
      {
        'blockId': 99,
        'address': '아시아문화전당로 38',
        'location': const LatLng(35.1391, 126.9192),
        'districtId': 121, // 동구
      },
      {
        'blockId': 100,
        'address': '금남로 1가',
        'location': const LatLng(35.1400, 126.9180),
        'districtId': 121, // 동구
      },
      {
        'blockId': 101,
        'address': '금남로 2가',
        'location': const LatLng(35.1408, 126.9170),
        'districtId': 121, // 동구
      },
      
      // 대전 지역 (블록 ID: 106-115)
      {
        'blockId': 106,
        'address': '엑스포로 107',
        'location': const LatLng(36.3759, 127.3831),
        'districtId': 125, // 유성구
      },
      {
        'blockId': 107,
        'address': '엑스포로 120',
        'location': const LatLng(36.3750, 127.3845),
        'districtId': 125, // 유성구
      },
      {
        'blockId': 108,
        'address': '대덕대로 480',
        'location': const LatLng(36.3740, 127.3860),
        'districtId': 125, // 유성구
      },
      {
        'blockId': 109,
        'address': '대전 중구 대종로 480',
        'location': const LatLng(36.3282, 127.4297),
        'districtId': 126, // 중구
      },
      {
        'blockId': 110,
        'address': '중앙로 159',
        'location': const LatLng(36.3270, 127.4285),
        'districtId': 126, // 중구
      },
      {
        'blockId': 111,
        'address': '성심당길 15',
        'location': const LatLng(36.3260, 127.4275),
        'districtId': 126, // 중구
      },
      
      // 울산 지역 (블록 ID: 116-125)
      {
        'blockId': 116,
        'address': '대왕암로 93',
        'location': const LatLng(35.4915, 129.4364),
        'districtId': 130, // 동구
      },
      {
        'blockId': 117,
        'address': '대왕암로 110',
        'location': const LatLng(35.4925, 129.4380),
        'districtId': 130, // 동구
      },
      {
        'blockId': 118,
        'address': '대왕암공원길 30',
        'location': const LatLng(35.4905, 129.4350),
        'districtId': 130, // 동구
      },
      {
        'blockId': 119,
        'address': '태화로 307',
        'location': const LatLng(35.5334, 129.3104),
        'districtId': 131, // 중구
      },
      {
        'blockId': 120,
        'address': '태화로 320',
        'location': const LatLng(35.5345, 129.3120),
        'districtId': 131, // 중구
      },
      {
        'blockId': 121,
        'address': '신정로 20',
        'location': const LatLng(35.5320, 129.3115),
        'districtId': 131, // 중구
      },
      
      // 제주 지역 (블록 ID: 126-135)
      {
        'blockId': 126,
        'address': '성산리 성산일출봉',
        'location': const LatLng(33.4589, 126.9420),
        'districtId': 135, // 서귀포시
      },
      {
        'blockId': 127,
        'address': '성산리 해안도로',
        'location': const LatLng(33.4600, 126.9435),
        'districtId': 135, // 서귀포시
      },
      {
        'blockId': 128,
        'address': '성산일출로 284',
        'location': const LatLng(33.4580, 126.9410),
        'districtId': 135, // 서귀포시
      },
      {
        'blockId': 129,
        'address': '제주 올레길 7코스',
        'location': const LatLng(33.2437, 126.5673),
        'districtId': 136, // 서귀포시
      },
      {
        'blockId': 130,
        'address': '천지연로 15',
        'location': const LatLng(33.2430, 126.5665),
        'districtId': 136, // 서귀포시
      },
      {
        'blockId': 131,
        'address': '중문관광로 110',
        'location': const LatLng(33.2420, 126.5655),
        'districtId': 136, // 서귀포시
      },
      {
        'blockId': 132,
        'address': '한라산국립공원',
        'location': const LatLng(33.3667, 126.5333),
        'districtId': 137, // 제주시
      },
      {
        'blockId': 133,
        'address': '영실로 184',
        'location': const LatLng(33.3680, 126.5320),
        'districtId': 137, // 제주시
      },
      {
        'blockId': 134,
        'address': '서귀포시 1100로 2070-61',
        'location': const LatLng(33.3657, 126.5310),
        'districtId': 137, // 제주시
      },
      
      // 강원 지역 (블록 ID: 136-145)
      {
        'blockId': 136,
        'address': '강릉 경포대해변',
        'location': const LatLng(37.8050, 128.9081),
        'districtId': 140, // 강릉시
      },
      {
        'blockId': 137,
        'address': '경포로 407',
        'location': const LatLng(37.8060, 128.9090),
        'districtId': 140, // 강릉시
      },
      {
        'blockId': 138,
        'address': '강문해변길 8',
        'location': const LatLng(37.8070, 128.9100),
        'districtId': 140, // 강릉시
      },
      {
        'blockId': 139,
        'address': '설악산국립공원',
        'location': const LatLng(38.1195, 128.4659),
        'districtId': 141, // 속초시
      },
      {
        'blockId': 140,
        'address': '설악로 833',
        'location': const LatLng(38.1185, 128.4670),
        'districtId': 141, // 속초시
      },
      {
        'blockId': 141,
        'address': '속초해수욕장',
        'location': const LatLng(38.1175, 128.4645),
        'districtId': 141, // 속초시
      },
      
      // 전주 지역 (블록 ID: 146-150)
      {
        'blockId': 146,
        'address': '전주 한옥마을',
        'location': const LatLng(35.8147, 127.1526),
        'districtId': 145, // 전주시 완산구
      },
      {
        'blockId': 147,
        'address': '전동성당길 12-9',
        'location': const LatLng(35.8157, 127.1516),
        'districtId': 145, // 전주시 완산구
      },
      {
        'blockId': 148,
        'address': '은행로 33',
        'location': const LatLng(35.8137, 127.1536),
        'districtId': 145, // 전주시 완산구
      },
    ];
    
    // 행정구역 더미 데이터
    final dummyDistrictData = [
      {
        'districtId': 1,
        'districtName': '강남구',
        'location': const LatLng(37.5172, 127.0473), // 강남역 인근으로 조정
      },
      {
        'districtId': 2,
        'districtName': '서초구',
        'location': const LatLng(37.4837, 127.0324), // 서초동 중심으로 조정
      },
      {
        'districtId': 3,
        'districtName': '마포구',
        'location': const LatLng(37.5556, 126.9096), // 마포구청 근처로 조정
      },
      {
        'districtId': 4,
        'districtName': '종로구',
        'location': const LatLng(37.5735, 126.9790), // 종로 중심으로 조정
      },
      {
        'districtId': 5,
        'districtName': '영등포구',
        'location': const LatLng(37.5208, 126.9068), // 영등포역 인근으로 조정
      },
      
      // 전국 주요 지역 행정구역 데이터 (새로 추가)
      {
        'districtId': 100,
        'districtName': '부산 해운대구',
        'location': const LatLng(35.1631, 129.1639), // 해운대 중심
      },
      {
        'districtId': 101,
        'districtName': '부산 수영구',
        'location': const LatLng(35.1521, 129.1142), // 광안리 인근
      },
      {
        'districtId': 102,
        'districtName': '부산 중구',
        'location': const LatLng(35.1096, 129.0323), // 남포동 인근
      },
      {
        'districtId': 110,
        'districtName': '대구 중구',
        'location': const LatLng(35.8681, 128.5975), // 동성로 인근
      },
      {
        'districtId': 111,
        'districtName': '대구 수성구',
        'location': const LatLng(35.8221, 128.6220), // 수성못 인근
      },
      {
        'districtId': 115,
        'districtName': '인천 연수구',
        'location': const LatLng(37.3906, 126.6352), // 송도 인근
      },
      {
        'districtId': 116,
        'districtName': '인천 중구',
        'location': const LatLng(37.4755, 126.6144), // 차이나타운 인근
      },
      {
        'districtId': 120,
        'districtName': '광주 동구',
        'location': const LatLng(35.1447, 126.9230), // 충장로 인근
      },
      {
        'districtId': 121,
        'districtName': '광주 동구',
        'location': const LatLng(35.1392, 126.9203), // 문화전당 인근
      },
      {
        'districtId': 125,
        'districtName': '대전 유성구',
        'location': const LatLng(36.3803, 127.3800), // 엑스포과학공원 인근
      },
      {
        'districtId': 126,
        'districtName': '대전 중구',
        'location': const LatLng(36.3254, 127.4254), // 성심당 인근
      },
      {
        'districtId': 130,
        'districtName': '울산 동구',
        'location': const LatLng(35.4886, 129.4330), // 대왕암공원 인근
      },
      {
        'districtId': 131,
        'districtName': '울산 중구',
        'location': const LatLng(35.5384, 129.3114), // 태화강국가정원 인근
      },
      {
        'districtId': 135,
        'districtName': '제주 서귀포시',
        'location': const LatLng(33.4580, 126.9437), // 성산일출봉 인근
      },
      {
        'districtId': 136,
        'districtName': '제주 서귀포시',
        'location': const LatLng(33.2447, 126.5687), // 올레길 인근
      },
      {
        'districtId': 137,
        'districtName': '제주 제주시',
        'location': const LatLng(33.3700, 126.5300), // 한라산 인근
      },
      {
        'districtId': 140,
        'districtName': '강원 강릉시',
        'location': const LatLng(37.8064, 128.9038), // 경포대 인근
      },
      {
        'districtId': 141,
        'districtName': '강원 속초시',
        'location': const LatLng(38.1120, 128.4672), // 설악산 인근
      },
      {
        'districtId': 145,
        'districtName': '전북 전주시',
        'location': const LatLng(35.8197, 127.1503), // 한옥마을 인근
      },
    ];
    
    // 블록 데이터 맵에 추가
    for (final data in dummyBlockData) {
      final blockId = data['blockId'] as int;
      final location = data['location'] as LatLng;
      final address = data['address'] as String;
      final districtId = data['districtId'] as int;
      
      _blockLocations[blockId] = location;
      _blockAddresses[blockId] = address;
      _blockToDistrictMap[blockId] = districtId;
    }
    
    // 행정구역 데이터 맵에 추가
    for (final data in dummyDistrictData) {
      final districtId = data['districtId'] as int;
      final districtName = data['districtName'] as String;
      final location = data['location'] as LatLng;
      
      _districtLocations[districtId] = location;
      _districtNames[districtId] = districtName;
    }
  }
  
  /// 클러스터 업데이트
  void _updateClusters() {
    if (_controller.isCompleted) {
      _commentClusterManager.updateClusters(
        _cameraPosition.zoom,
        _blockLocations,
      );
      
      // 클러스터 마커 생성
      _commentClusterManager.createClusterMarkers(
        _blockLocations,
        _onClusterTap,
      );
      
      // 상태 업데이트
      setState(() {});
    }
  }
  
  /// 클러스터 탭 이벤트 처리
  void _onClusterTap(String clusterId) {
    final blockIds = _commentClusterManager.clusters[clusterId];
    if (blockIds == null || blockIds.isEmpty) return;
    
    // 클러스터의 첫 번째 블록 ID로 선택
    _showBlockCommentsModal(blockIds.first);
  }
  
  /// 댓글 모달 표시 (블록별)
  void _showBlockCommentsModal(int blockId) {
    setState(() {
      _selectedBlockId = blockId;
    });
    
    // 선택된 위치로 지도 이동
    final location = _blockLocations[blockId];
    if (location != null && _controller.isCompleted) {
      _controller.future.then((controller) {
        controller.animateCamera(
          CameraUpdate.newLatLngZoom(
            location,
            max(MapConstants.commentContainerZoomThreshold, _cameraPosition.zoom), // 최소 줌 레벨 설정
          ),
        );
      });
    }
    
    _showCommentsModal(
      title: _blockAddresses[blockId] ?? '알 수 없는 위치',
      blockId: blockId,
    );
  }
  
  /// 댓글 모달 표시 (행정구역별)
  void _showDistrictCommentsModal(int districtId) {
    // 행정구역에 속한 모든 블록 ID 찾기
    final blockIds = _blockToDistrictMap.entries
        .where((entry) => entry.value == districtId)
        .map((entry) => entry.key)
        .toList();
    
    if (blockIds.isEmpty) return;
    
    // 선택된 위치로 지도 이동
    final location = _districtLocations[districtId];
    if (location != null && _controller.isCompleted) {
      _controller.future.then((controller) {
        controller.animateCamera(
          CameraUpdate.newLatLngZoom(
            location,
            15.0, // 행정구역 전체가 보이는 줌 레벨
          ),
        );
      });
    }
    
    // 첫 번째 블록 ID로 모달 표시
    _showCommentsModal(
      title: '${_districtNames[districtId] ?? '알 수 없는 지역'} 전체',
      blockId: blockIds.first,
      showDistrictInfo: true,
      districtId: districtId,
    );
  }
  
  /// 댓글 모달 표시 (공통)
  void _showCommentsModal({
    required String title,
    required int blockId,
    bool showDistrictInfo = false,
    int? districtId,
  }) {
    setState(() {
      _selectedBlockId = blockId;
    });
    
    // 댓글 모달 표시
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.2,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(SizeConstants.borderRadiusLarge),
                  topRight: Radius.circular(SizeConstants.borderRadiusLarge),
                ),
              ),
              child: Column(
                children: [
                  // 드래그 핸들
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  
                  // 위치 정보 헤더
                  Padding(
                    padding: const EdgeInsets.all(SizeConstants.paddingMedium),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: Theme.of(context).textTheme.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              
                              // 행정구역 정보 표시
                              if (showDistrictInfo && districtId != null)
                                Text(
                                  '이 지역의 모든 댓글',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const Divider(),
                  
                  // 댓글 목록
                  Expanded(
                    child: CommentList(
                      blockId: blockId,
                      scrollController: scrollController,
                    ),
          ),
        ],
      ),
    );
          },
        );
      },
    ).then((_) {
      setState(() {
        _selectedBlockId = null;
      });
    });
  }
} 