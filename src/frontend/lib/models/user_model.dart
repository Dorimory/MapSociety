import 'package:json_annotation/json_annotation.dart';

part 'user_model.g.dart';

/// 사용자 정보를 담는 모델 클래스
/// 
/// JSON 직렬화/역직렬화를 위해 json_serializable 사용
/// 코드 생성을 위해 `flutter pub run build_runner build` 실행 필요
@JsonSerializable()
class User {
  /// 사용자 고유 ID
  final int userId;
  
  /// 사용자 이름 (닉네임)
  final String username;
  
  /// 사용자 이메일
  final String email;
  
  /// 프로필 이미지 URL (선택 사항)
  final String? profileImage;
  
  /// 사용자가 선택한 폰트 스타일 (default, casual, serious, modern)
  final String fontPreference;
  
  /// 사용자가 선택한 텍스트 색상 (default, green, blue, purple, orange)
  final String colorPreference;
  
  /// 계정 생성 시간
  final DateTime createdAt;
  
  /// 마지막 로그인 시간
  final DateTime? lastLogin;
  
  /// 생성자
  User({
    required this.userId,
    required this.username,
    required this.email,
    this.profileImage,
    this.fontPreference = 'default',
    this.colorPreference = 'default',
    required this.createdAt,
    this.lastLogin,
  });
  
  /// JSON에서 User 객체로 변환하는 팩토리 생성자
  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  
  /// User 객체를 JSON으로 변환하는 메서드
  Map<String, dynamic> toJson() => _$UserToJson(this);
  
  /// 사용자 객체 복사본 생성 (특정 필드만 변경 가능)
  User copyWith({
    int? userId,
    String? username,
    String? email,
    String? profileImage,
    String? fontPreference,
    String? colorPreference,
    DateTime? createdAt,
    DateTime? lastLogin,
  }) {
    return User(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      email: email ?? this.email,
      profileImage: profileImage ?? this.profileImage,
      fontPreference: fontPreference ?? this.fontPreference,
      colorPreference: colorPreference ?? this.colorPreference,
      createdAt: createdAt ?? this.createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
    );
  }
} 