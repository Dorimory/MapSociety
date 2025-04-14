/// 앱 전체에서 사용되는 상수들을 모아둔 파일

import 'package:flutter/material.dart';
import 'api_keys.dart'; // API 키 가져오기

// API 관련 상수
class ApiConstants {
  // API 기본 URL - 환경에 따라 적절한 URL 주석 해제하여 사용
  // 개발/테스트 환경별 URL (git에서 이 파일 변경사항 무시하도록 설정 권장)
  // static const String baseUrl = 'http://10.0.2.2:3000'; // 에뮬레이터에서 localhost 접근용
  // static const String baseUrl = 'http://localhost:3000'; // Windows 테스트용
  static const String baseUrl = 'http://49.164.187.130:3000'; // 팀원 서버 주소
  // API URL은 환경에 따라 변경해야 하므로 실제 배포 시에는 환경 설정 파일로 분리하는 것이 좋음
  
  // API 엔드포인트
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String locations = '/locations';
  static const String userProfile = '/user/profile';
  
  // API 요청 타임아웃 설정 (밀리초)
  static const int connectionTimeout = 5000;
  static const int receiveTimeout = 3000;
  
  // 댓글 가져오기 API 경로 생성
  static String getCommentsForLocation(int blockId) => '/locations/$blockId/comments';
  
  // 댓글 반응 API 경로 생성
  static String getCommentReaction(int commentId) => '/comments/$commentId/reaction';
  
  // 채팅방 API 경로 생성
  static String getChatRoomsForDistrict(int districtId) => '/districts/$districtId/chat-rooms';
  
  // 채팅 메시지 API 경로 생성
  static String getMessagesForChatRoom(int roomId) => '/chat-rooms/$roomId/messages';
  
  // 위치 상세 정보 API 경로 생성
  static String getLocationDetail(int blockId) => '/locations/$blockId/details';
}

// 앱 내 저장소 키 상수
class StorageKeys {
  static const String authToken = 'auth_token';
  static const String userId = 'user_id';
  static const String username = 'username';
  static const String fontPreference = 'font_preference';
  static const String colorPreference = 'color_preference';
  static const String lastLocation = 'last_location';
}

// 앱에서 사용하는 텍스트 상수
class AppText {
  // 로그인 및 회원가입 관련
  static const String appName = '맵 소사이어티';
  static const String login = '로그인';
  static const String register = '회원가입';
  static const String email = '이메일';
  static const String password = '비밀번호';
  static const String username = '사용자 이름';
  static const String forgotPassword = '비밀번호를 잊으셨나요?';
  static const String noAccount = '계정이 없으신가요?';
  static const String haveAccount = '이미 계정이 있으신가요?';
  
  // 홈 화면 관련
  static const String homeTitle = '맵 소사이어티';
  static const String explore = '탐색';
  static const String myProfile = '내 프로필';
  static const String settings = '설정';
  static const String chatRooms = '채팅방';
  
  // 댓글 관련
  static const String commentsTitle = '댓글';
  static const String comments = '댓글';
  static const String commentHint = '댓글 작성...';
  static const String writeComment = '댓글 작성...';
  static const String post = '게시';
  static const String loginRequired = '로그인이 필요합니다';
  static const String like = '좋아요';
  static const String dislike = '싫어요';
  
  // 위치 액션 버튼
  static const String shareLabel = '공유';
  static const String navigateLabel = '길찾기';
  static const String saveLabel = '저장';
  
  // 설정 관련
  static const String darkMode = '다크 모드';
  static const String fontStyle = '글꼴 스타일';
  static const String textColor = '텍스트 색상';
  static const String notifications = '알림';
  static const String language = '언어';
  static const String logout = '로그아웃';
  
  // 오류 메시지
  static const String networkError = '네트워크 연결에 문제가 있습니다';
  static const String serverError = '서버 오류가 발생했습니다';
  static const String invalidCredentials = '이메일 또는 비밀번호가 잘못되었습니다';
  static const String commentTooLong = '댓글은 500자 이내로 작성해주세요';
  static const String emptyComment = '댓글 내용을 입력해주세요';
  
  // 기타
  static const String cancel = '취소';
  static const String ok = '확인';
  static const String yes = '예';
  static const String no = '아니오';
  static const String loading = '로딩 중...';
  static const String retry = '다시 시도';
}

/// 지도 관련 상수
class MapConstants {
  // Private 생성자
  MapConstants._();
  
  /// 기본 위도 (서울시청)
  static const double defaultLatitude = 37.5662;
  
  /// 기본 경도 (서울시청)
  static const double defaultLongitude = 126.9784;
  
  /// 서울시청 위도
  static const double seoulCityHallLatitude = 37.5662;
  
  /// 서울시청 경도
  static const double seoulCityHallLongitude = 126.9784;
  
  /// 기본 줌 레벨
  static const double defaultZoom = 15.0;
  
  /// 도로명 주소별 댓글 표시 임계 줌 레벨
  static const double commentContainerZoomThreshold = 14.5;
  
  /// 말풍선 컨테이너 너비
  static const double commentContainerWidth = 180.0;
  
  /// 말풍선 컨테이너 높이
  static const double commentContainerHeight = 130.0;
  
  /// 말풍선 꼬리 높이
  static const double commentContainerTailHeight = 10.0;
  
  /// 행정구역 마커 너비
  static const double districtMarkerWidth = 120.0;
  
  /// 행정구역 마커 높이
  static const double districtMarkerHeight = 80.0;
  
  /// 검색 반경 (미터)
  static const int searchRadius = 5000;
  
  /// 위치 업데이트 간격 (밀리초)
  static const int locationUpdateInterval = 10000;
  
  /// 위치 업데이트 거리 필터 (미터)
  static const double locationDistanceFilter = 10.0;
  
  /// Google Maps API 키
  static const String googleMapsApiKey = ApiKeys.googleMapsApiKey;
  
  /// Google Places API 키
  static const String googlePlacesApiKey = ApiKeys.googlePlacesApiKey;
}

// 애니메이션 관련 상수
class AnimationConstants {
  static const Duration shortAnimation = Duration(milliseconds: 150);
  static const Duration mediumAnimation = Duration(milliseconds: 300);
  static const Duration longAnimation = Duration(milliseconds: 500);
  
  // 중간 지속 시간
  static const Duration durationMedium = Duration(milliseconds: 300);
}

// 앱에서 사용하는 사이즈 관련 상수
class SizeConstants {
  // 경계 반경
  static const double borderRadiusSmall = 4.0;
  static const double borderRadiusMedium = 8.0;
  static const double borderRadiusLarge = 16.0;
  
  // 아이콘 크기
  static const double iconSize = 24.0;
  
  // 패딩
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  
  // 여백
  static const double spacingSmall = 8.0;
  static const double spacingMedium = 16.0;
  static const double spacingLarge = 24.0;
} 