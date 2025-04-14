import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../models/comment_model.dart';
import '../services/comment_service.dart';
import '../utils/comment_cluster_manager.dart';
import '../utils/constants.dart';
import 'comment_container.dart';
import 'comment_list.dart';
import 'district_comment_marker.dart';

/// 지도 위에 댓글 컨테이너를 오버레이하는 위젯
///
/// 지도 위에 표시되는 댓글 컨테이너들을 관리하고,
/// 지도 이동/줌에 따라 컨테이너 위치와 크기를 동적으로 조절합니다.
class CommentOverlay extends StatefulWidget {
  /// 지도 컨트롤러
  final GoogleMapController mapController;
  
  /// 댓글 클러스터 관리자
  final CommentClusterManager clusterManager;
  
  /// 블록 ID별 위치 정보 맵
  final Map<int, LatLng> blockLocations;
  
  /// 블록 ID별 도로명 주소 맵
  final Map<int, String> blockAddresses;

  /// 행정구역(동) ID별 위치 정보 맵
  final Map<int, LatLng> districtLocations;
  
  /// 행정구역(동) ID별 이름 맵
  final Map<int, String> districtNames;
  
  /// 블록 ID별 행정구역(동) ID 맵
  final Map<int, int> blockToDistrictMap;
  
  /// 현재 카메라 위치
  final CameraPosition cameraPosition;
  
  /// 오버레이 표시 여부
  final bool visible;
  
  /// 클러스터 데이터 새로고침 콜백
  final VoidCallback onRefreshClusters;
  
  /// 댓글 목록 모달 표시 콜백 (블록 ID)
  final Function(int blockId) onShowBlockComments;

  /// 행정구역 댓글 목록 모달 표시 콜백 (행정구역 ID)
  final Function(int districtId) onShowDistrictComments;
  
  /// 댓글 컨테이너 표시 임계 줌 레벨
  final double commentContainerZoomThreshold;
  
  const CommentOverlay({
    Key? key,
    required this.mapController,
    required this.clusterManager,
    required this.blockLocations,
    required this.blockAddresses,
    required this.districtLocations,
    required this.districtNames,
    required this.blockToDistrictMap,
    required this.cameraPosition,
    required this.onRefreshClusters,
    required this.onShowBlockComments,
    required this.onShowDistrictComments,
    this.visible = true,
    this.commentContainerZoomThreshold = 14.5,
  }) : super(key: key);

  @override
  State<CommentOverlay> createState() => _CommentOverlayState();
}

class _CommentOverlayState extends State<CommentOverlay> {
  // 화면에 표시된 컨테이너 위젯 목록
  List<Widget> _overlayWidgets = [];
  
  // 현재 화면 좌표계에서의 블록 위치
  Map<int, Offset> _blockScreenPositions = {};

  // 현재 화면 좌표계에서의 행정구역 위치
  Map<int, Offset> _districtScreenPositions = {};

  // 행정구역별 댓글 수 캐시
  Map<int, int> _districtCommentCounts = {};
  
  @override
  void initState() {
    super.initState();
    _updateOverlay();
  }
  
  @override
  void didUpdateWidget(CommentOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // 카메라 위치가 변경되거나 클러스터 데이터가 변경되었을 때만 컨테이너 업데이트
    if (oldWidget.cameraPosition.target != widget.cameraPosition.target ||
        oldWidget.cameraPosition.zoom != widget.cameraPosition.zoom ||
        oldWidget.clusterManager != widget.clusterManager ||
        oldWidget.visible != widget.visible) {
      _updateOverlay();
    }
  }
  
  /// 오버레이 위치 및 상태 업데이트
  Future<void> _updateOverlay() async {
    if (!widget.visible) {
      setState(() {
        _overlayWidgets = [];
        _blockScreenPositions = {};
        _districtScreenPositions = {};
      });
      return;
    }
    
    final commentService = Provider.of<CommentService>(context, listen: false);
    final blockComments = commentService.comments;
    
    // 현재 화면 영역 계산
    final LatLngBounds visibleRegion = await widget.mapController.getVisibleRegion();
    
    // 현재 줌 레벨
    final double currentZoom = widget.cameraPosition.zoom;
    
    // 행정구역별 댓글 수 계산 (캐싱)
    _updateDistrictCommentCounts(blockComments);
    
    // 줌 레벨이 임계값보다 크면 도로명 주소별 컨테이너 표시
    if (currentZoom >= widget.commentContainerZoomThreshold) {
      await _updateBlockCommentOverlay(blockComments, visibleRegion);
    } 
    // 줌 레벨이 임계값보다 작으면 행정구역별 마커 표시
    else {
      await _updateDistrictCommentOverlay(visibleRegion);
    }
  }

  /// 행정구역별 댓글 수 계산 및 캐싱
  void _updateDistrictCommentCounts(Map<int, List<Comment>> blockComments) {
    final Map<int, int> districtCounts = {};
    
    // 모든 블록의 댓글 수를 행정구역별로 집계
    for (final entry in blockComments.entries) {
      final blockId = entry.key;
      final comments = entry.value;
      
      // 블록의 행정구역 ID 찾기
      final districtId = widget.blockToDistrictMap[blockId];
      if (districtId == null) continue;
      
      // 행정구역별 댓글 수 누적
      districtCounts[districtId] = (districtCounts[districtId] ?? 0) + comments.length;
    }
    
    _districtCommentCounts = districtCounts;
  }
  
  /// 도로명 주소별 댓글 컨테이너 오버레이 업데이트
  Future<void> _updateBlockCommentOverlay(
    Map<int, List<Comment>> blockComments,
    LatLngBounds visibleRegion,
  ) async {
    // 화면 좌표계에서의 블록 위치 계산
    _blockScreenPositions = {};
    
    // 디바이스 픽셀 비율 가져오기
    final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    
    // 맵 패딩 정보 (지도에 설정된 패딩과 일치시켜야 함)
    final EdgeInsets mapPadding = EdgeInsets.only(
      bottom: 80,
      top: MediaQuery.of(context).padding.top + 60,
    );
    
    for (final entry in widget.blockLocations.entries) {
      final blockId = entry.key;
      final location = entry.value;
      
      // 화면에 표시되는 위치인지 확인
      if (!_isLocationVisible(location, visibleRegion)) continue;
      
      // LatLng를 화면 좌표로 변환 (디바이스 픽셀)
      final screenCoordinate = await widget.mapController.getScreenCoordinate(location);
      
      // 디바이스 픽셀을 논리적 픽셀로 변환
      final logicalX = screenCoordinate.x / devicePixelRatio;
      final logicalY = screenCoordinate.y / devicePixelRatio;
      
      _blockScreenPositions[blockId] = Offset(logicalX, logicalY);
    }
    
    // 컨테이너 위젯 목록 생성
    final List<Widget> containers = [];
    
    // 도로명 주소별 댓글 컨테이너 생성
    for (final blockId in _blockScreenPositions.keys) {
      // 해당 블록에 댓글이 없으면 컨테이너 표시하지 않음
      if (!blockComments.containsKey(blockId) || blockComments[blockId]!.isEmpty) {
        continue;
      }
      
      final position = _blockScreenPositions[blockId]!;
      final comments = blockComments[blockId]!;
      
      // 도로명 주소 가져오기
      final address = widget.blockAddresses[blockId] ?? '알 수 없는 위치';
      
      // 위젯 크기를 고려한 앵커 위치 조정 (말풍선 꼬리가 마커 위치에 오도록)
      final containerWidth = MapConstants.commentContainerWidth;
      final containerHeight = MapConstants.commentContainerHeight;
      final tailHeight = MapConstants.commentContainerTailHeight;
      
      // 컨테이너 위젯 생성
      containers.add(
        Positioned(
          left: position.dx - (containerWidth / 2), // 중앙 정렬
          top: position.dy - containerHeight - tailHeight, // 아래쪽 끝이 위치에 닿도록 (꼬리 높이 고려)
          child: CommentContainer(
            comments: comments,
            locationName: address,
            onTap: () {
              widget.onShowBlockComments(blockId);
            },
          ),
        ),
      );
    }
    
    setState(() {
      _overlayWidgets = containers;
    });
  }

  /// 행정구역별 댓글 마커 오버레이 업데이트
  Future<void> _updateDistrictCommentOverlay(LatLngBounds visibleRegion) async {
    // 화면 좌표계에서의 행정구역 위치 계산
    _districtScreenPositions = {};
    
    // 디바이스 픽셀 비율 가져오기
    final double devicePixelRatio = MediaQuery.of(context).devicePixelRatio;
    
    // 맵 패딩 정보 (지도에 설정된 패딩과 일치시켜야 함)
    final EdgeInsets mapPadding = EdgeInsets.only(
      bottom: 80,
      top: MediaQuery.of(context).padding.top + 60,
    );
    
    for (final entry in widget.districtLocations.entries) {
      final districtId = entry.key;
      final location = entry.value;
      
      // 화면에 표시되는 위치인지 확인
      if (!_isLocationVisible(location, visibleRegion)) continue;
      
      // LatLng를 화면 좌표로 변환 (디바이스 픽셀)
      final screenCoordinate = await widget.mapController.getScreenCoordinate(location);
      
      // 디바이스 픽셀을 논리적 픽셀로 변환
      final logicalX = screenCoordinate.x / devicePixelRatio;
      final logicalY = screenCoordinate.y / devicePixelRatio;
      
      _districtScreenPositions[districtId] = Offset(logicalX, logicalY);
    }
    
    // 마커 위젯 목록 생성
    final List<Widget> markers = [];
    
    // 행정구역별 마커 생성
    for (final districtId in _districtScreenPositions.keys) {
      final position = _districtScreenPositions[districtId]!;
      final districtName = widget.districtNames[districtId] ?? '알 수 없는 지역';
      final commentCount = _districtCommentCounts[districtId] ?? 0;
      
      // 댓글이 0개인 경우 마커를 표시하지 않음
      if (commentCount <= 0) continue;
      
      // 위젯 크기를 고려한 앵커 위치 조정
      final markerWidth = MapConstants.districtMarkerWidth;
      final markerHeight = MapConstants.districtMarkerHeight;
      final tailHeight = MapConstants.commentContainerTailHeight;
      
      // 마커 위젯 생성
      markers.add(
        Positioned(
          left: position.dx - (markerWidth / 2), // 중앙 정렬
          top: position.dy - markerHeight - tailHeight, // 아래쪽 끝이 위치에 닿도록 (꼬리 높이 고려)
          child: DistrictCommentMarker(
            districtName: districtName,
            commentCount: commentCount,
            onTap: () {
              widget.onShowDistrictComments(districtId);
            },
          ),
        ),
      );
    }
    
    setState(() {
      _overlayWidgets = markers;
    });
  }
  
  /// 주어진 위치가 화면에 표시되는지 확인
  bool _isLocationVisible(LatLng location, LatLngBounds visibleRegion) {
    return location.latitude >= visibleRegion.southwest.latitude &&
           location.latitude <= visibleRegion.northeast.latitude &&
           location.longitude >= visibleRegion.southwest.longitude &&
           location.longitude <= visibleRegion.northeast.longitude;
  }
  
  @override
  Widget build(BuildContext context) {
    // 오버레이가 비활성화되었거나 위젯이 없으면 빈 위젯 반환
    if (!widget.visible || _overlayWidgets.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Stack(
      children: _overlayWidgets,
    );
  }
} 