import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/comment_model.dart';
import 'constants.dart';

/// 댓글 클러스터링 관리 클래스
///
/// 지도 상에서 댓글 컨테이너들을 클러스터링하고 관리합니다.
class CommentClusterManager with ChangeNotifier {
  // 블록 ID별 댓글 맵
  final Map<int, List<Comment>> _comments = {};
  
  // 클러스터 ID별 포함된 블록 ID 목록
  final Map<String, List<int>> _clusters = {};
  
  // 클러스터 ID를 키로 하는 마커 맵
  final Map<String, Marker> _clusterMarkers = {};
  
  // 지도 줌 레벨에 따른 클러스터링 거리 (미터 단위)
  final Map<double, double> _clusteringDistances = {
    10.0: 1000, // 줌 레벨 10에서는 1km 내의 댓글들을 클러스터링
    12.0: 500,  // 줌 레벨 12에서는 500m 내의 댓글들을 클러스터링
    14.0: 200,  // 줌 레벨 14에서는 200m 내의 댓글들을 클러스터링
    16.0: 100,  // 줌 레벨 16에서는 100m 내의 댓글들을 클러스터링
    18.0: 50,   // 줌 레벨 18에서는 50m 내의 댓글들을 클러스터링
  };
  
  // Getter 메서드들
  Map<int, List<Comment>> get comments => _comments;
  Map<String, List<int>> get clusters => _clusters;
  Map<String, Marker> get clusterMarkers => _clusterMarkers;
  
  /// 블록별 댓글 목록 업데이트
  void updateComments(int blockId, List<Comment> commentList) {
    _comments[blockId] = commentList;
    notifyListeners();
  }
  
  /// 블록별 댓글 추가
  void addComment(int blockId, Comment comment) {
    if (_comments.containsKey(blockId)) {
      _comments[blockId]!.add(comment);
    } else {
      _comments[blockId] = [comment];
    }
    notifyListeners();
  }
  
  /// 현재 줌 레벨에 적합한 클러스터링 거리 계산
  double getClusteringDistance(double zoomLevel) {
    // 가장 가까운 줌 레벨 찾기
    double? closestZoom;
    double minDiff = double.infinity;
    
    for (final keyZoom in _clusteringDistances.keys) {
      final diff = (keyZoom - zoomLevel).abs();
      if (diff < minDiff) {
        minDiff = diff;
        closestZoom = keyZoom;
      }
    }
    
    return _clusteringDistances[closestZoom!]!;
  }
  
  /// 좌표 간 거리 계산 (Haversine 공식 사용)
  double calculateDistance(LatLng point1, LatLng point2) {
    const double earthRadius = 6371000; // 지구 반경 (미터)
    
    // 위도와 경도를 라디안으로 변환
    final lat1 = point1.latitude * (3.141592653589793 / 180);
    final lon1 = point1.longitude * (3.141592653589793 / 180);
    final lat2 = point2.latitude * (3.141592653589793 / 180);
    final lon2 = point2.longitude * (3.141592653589793 / 180);
    
    // Haversine 공식
    final dLat = lat2 - lat1;
    final dLon = lon2 - lon1;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    
    return earthRadius * c;
  }
  
  // sin 함수 구현
  double sin(double x) {
    return x - (x * x * x) / 6 + (x * x * x * x * x) / 120;
  }
  
  // cos 함수 구현
  double cos(double x) {
    return 1 - (x * x) / 2 + (x * x * x * x) / 24;
  }
  
  // sqrt 함수 구현
  double sqrt(double x) {
    if (x <= 0) return 0;
    double r = x;
    for (int i = 0; i < 10; i++) {
      r = (r + x / r) / 2;
    }
    return r;
  }
  
  // atan2 함수 구현
  double atan2(double y, double x) {
    if (x > 0) {
      return atan(y / x);
    } else if (x < 0) {
      return y >= 0 ? atan(y / x) + 3.141592653589793 : atan(y / x) - 3.141592653589793;
    } else {
      return y > 0 ? 1.5707963267948966 : -1.5707963267948966;
    }
  }
  
  // atan 함수 구현
  double atan(double x) {
    double a = x.abs();
    double s = 1;
    
    if (a > 1) {
      s = -1;
      a = 1 / a;
    }
    
    double r = a * (1 - 0.1 * a * a);
    return s * r;
  }
  
  /// 클러스터 업데이트 
  void updateClusters(double zoomLevel, Map<int, LatLng> blockLocations) {
    // 이전 클러스터 정보 초기화
    _clusters.clear();
    
    // 현재 줌 레벨에 적합한 클러스터링 거리
    final clusteringDistance = getClusteringDistance(zoomLevel);
    
    // 처리된 블록 목록
    final Set<int> processedBlocks = {};
    
    // 모든 블록에 대해 처리
    for (final blockId in _comments.keys) {
      // 이미 클러스터에 포함된 블록은 건너뛰기
      if (processedBlocks.contains(blockId)) continue;
      
      // 현재 블록 위치 가져오기
      final currentLocation = blockLocations[blockId];
      if (currentLocation == null) continue;
      
      // 새 클러스터 ID 생성
      final clusterId = 'cluster_$blockId';
      final clusterBlocks = <int>[blockId];
      processedBlocks.add(blockId);
      
      // 다른 블록과의 거리를 계산하여 클러스터링
      for (final otherBlockId in _comments.keys) {
        // 같은 블록이거나 이미 처리된 블록은 건너뛰기
        if (otherBlockId == blockId || processedBlocks.contains(otherBlockId)) continue;
        
        // 다른 블록 위치 가져오기
        final otherLocation = blockLocations[otherBlockId];
        if (otherLocation == null) continue;
        
        // 두 블록 간의 거리 계산
        final distance = calculateDistance(currentLocation, otherLocation);
        
        // 클러스터링 거리 내에 있으면 같은 클러스터로 추가
        if (distance <= clusteringDistance) {
          clusterBlocks.add(otherBlockId);
          processedBlocks.add(otherBlockId);
        }
      }
      
      // 클러스터 정보 저장
      _clusters[clusterId] = clusterBlocks;
    }
    
    notifyListeners();
  }
  
  /// 클러스터 마커 생성
  void createClusterMarkers(
    Map<int, LatLng> blockLocations,
    Function(String) onTap,
  ) {
    _clusterMarkers.clear();
    
    for (final entry in _clusters.entries) {
      final clusterId = entry.key;
      final blockIds = entry.value;
      
      // 클러스터에 포함된 블록이 없으면 건너뛰기
      if (blockIds.isEmpty) continue;
      
      // 클러스터 중심 좌표 계산
      double totalLat = 0;
      double totalLng = 0;
      int validLocationCount = 0;
      
      for (final blockId in blockIds) {
        final location = blockLocations[blockId];
        if (location != null) {
          totalLat += location.latitude;
          totalLng += location.longitude;
          validLocationCount++;
        }
      }
      
      // 유효한 위치가 없으면 건너뛰기
      if (validLocationCount == 0) continue;
      
      // 클러스터 중심 좌표
      final centerLat = totalLat / validLocationCount;
      final centerLng = totalLng / validLocationCount;
      
      // 댓글 수 계산
      int totalComments = 0;
      for (final blockId in blockIds) {
        final commentList = _comments[blockId];
        if (commentList != null) {
          totalComments += commentList.length;
        }
      }
      
      // 마커 생성
      final marker = Marker(
        markerId: MarkerId(clusterId),
        position: LatLng(centerLat, centerLng),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
        onTap: () => onTap(clusterId),
        infoWindow: InfoWindow(
          title: '$totalComments개의 댓글',
          snippet: '${blockIds.length}개의 위치',
        ),
      );
      
      _clusterMarkers[clusterId] = marker;
    }
    
    notifyListeners();
  }
  
  /// 클러스터에 포함된 모든 댓글 가져오기
  List<Comment> getCommentsForCluster(String clusterId) {
    final List<Comment> clusterComments = [];
    
    // 클러스터 ID에 해당하는 블록 목록 가져오기
    final blockIds = _clusters[clusterId];
    if (blockIds == null) return clusterComments;
    
    // 각 블록의 댓글 목록 추가
    for (final blockId in blockIds) {
      final commentList = _comments[blockId];
      if (commentList != null) {
        clusterComments.addAll(commentList);
      }
    }
    
    // 좋아요 수에 따라 정렬 (좋아요가 많은 순)
    clusterComments.sort((a, b) => b.likes.compareTo(a.likes));
    
    return clusterComments;
  }
  
  /// 모든 클러스터 데이터 초기화
  void clear() {
    _comments.clear();
    _clusters.clear();
    _clusterMarkers.clear();
    notifyListeners();
  }
} 