import 'package:json_annotation/json_annotation.dart';

part 'comment_model.g.dart';

/// 댓글 반응 타입 열거형 (좋아요/싫어요/없음)
enum ReactionType {
  @JsonValue('like')
  like,
  
  @JsonValue('dislike')
  dislike,
  
  @JsonValue(null)
  none,
}

/// 댓글 정보를 담는 모델 클래스
/// 
/// JSON 직렬화/역직렬화를 위해 json_serializable 사용
/// 코드 생성을 위해 `flutter pub run build_runner build` 실행 필요
@JsonSerializable()
class Comment {
  /// 댓글 고유 ID
  final int commentId;
  
  /// 작성자 사용자 ID
  final int userId;
  
  /// 작성자 이름
  final String username;
  
  /// 댓글이 달린 위치(블록) ID
  final int blockId;
  
  /// 댓글 내용
  final String content;
  
  /// 좋아요 수
  int likes;
  
  /// 싫어요 수
  int dislikes;
  
  /// 현재 사용자의 반응 (좋아요/싫어요/없음)
  ReactionType? userReaction;
  
  /// 생성 시간
  final DateTime createdAt;
  
  /// 수정 시간 (수정된 경우)
  final DateTime? updatedAt;
  
  /// 생성자
  Comment({
    required this.commentId,
    required this.userId,
    required this.username,
    required this.blockId,
    required this.content,
    required this.likes,
    required this.dislikes,
    this.userReaction,
    required this.createdAt,
    this.updatedAt,
  });
  
  /// JSON에서 Comment 객체로 변환하는 팩토리 생성자
  factory Comment.fromJson(Map<String, dynamic> json) => _$CommentFromJson(json);
  
  /// Comment 객체를 JSON으로 변환하는 메서드
  Map<String, dynamic> toJson() => _$CommentToJson(this);
  
  /// 댓글 객체 복사본 생성 (특정 필드만 변경 가능)
  Comment copyWith({
    int? commentId,
    int? userId,
    String? username,
    int? blockId,
    String? content,
    int? likes,
    int? dislikes,
    ReactionType? userReaction,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Comment(
      commentId: commentId ?? this.commentId,
      userId: userId ?? this.userId,
      username: username ?? this.username,
      blockId: blockId ?? this.blockId,
      content: content ?? this.content,
      likes: likes ?? this.likes,
      dislikes: dislikes ?? this.dislikes,
      userReaction: userReaction ?? this.userReaction,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
  
  /// 좋아요 또는 싫어요 적용 후 카운트 업데이트
  void applyReaction(ReactionType newReaction) {
    // 이전 반응이 없을 경우
    if (userReaction == null || userReaction == ReactionType.none) {
      if (newReaction == ReactionType.like) {
        likes++;
      } else if (newReaction == ReactionType.dislike) {
        dislikes++;
      }
    } 
    // 이전 반응이 좋아요였을 경우
    else if (userReaction == ReactionType.like) {
      likes--;
      if (newReaction == ReactionType.dislike) {
        dislikes++;
      }
    } 
    // 이전 반응이 싫어요였을 경우
    else if (userReaction == ReactionType.dislike) {
      dislikes--;
      if (newReaction == ReactionType.like) {
        likes++;
      }
    }
    
    // 새 반응 적용
    userReaction = newReaction;
  }
} 