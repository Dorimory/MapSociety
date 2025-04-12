import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/comment_model.dart';
import '../utils/constants.dart';
import '../utils/http_exception.dart';

/// 댓글 관련 작업을 처리하는 서비스 클래스
/// 
/// 댓글 조회, 작성, 좋아요/싫어요 기능 제공
class CommentService with ChangeNotifier {
  // 특정 위치에 대한 댓글 목록 (블록 ID를 키로 사용)
  final Map<int, List<Comment>> _comments = {};
  
  // 댓글 목록 getter
  Map<int, List<Comment>> get comments => _comments;
  
  /// 특정 위치의 댓글 목록 가져오기
  Future<List<Comment>> fetchComments(int blockId, String authToken, {String sort = 'likes'}) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.getCommentsForLocation(blockId)}?sort=$sort'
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
          responseData['message'] ?? '댓글을 가져오는데 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 댓글 목록 파싱
      final List<Comment> loadedComments = [];
      for (final commentData in responseData) {
        loadedComments.add(Comment.fromJson(commentData));
      }
      
      // 댓글 목록 저장
      _comments[blockId] = loadedComments;
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
      
      return loadedComments;
    } catch (error) {
      if (kDebugMode) {
        print('댓글 가져오기 오류: $error');
      }
      rethrow;
    }
  }
  
  /// 댓글 작성하기
  Future<Comment> addComment(int blockId, String content, String authToken) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.getCommentsForLocation(blockId)}'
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
          'content': content,
        }),
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        throw HttpException(
          responseData['message'] ?? '댓글 작성에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 서버에서 반환한 정보로 댓글 객체 생성
      // 서버에서는 모든 필드를 반환하지 않을 수 있으므로 기본값 설정
      final newComment = Comment(
        commentId: responseData['comment_id'],
        userId: responseData['user_id'] ?? 0, // API가 반환하지 않을 경우 기본값 설정
        username: responseData['username'] ?? 'Anonymous', // API가 반환하지 않을 경우 기본값 설정
        blockId: blockId,
        content: responseData['content'],
        likes: responseData['likes'] ?? 0,
        dislikes: responseData['dislikes'] ?? 0,
        createdAt: responseData['created_at'] != null 
            ? DateTime.parse(responseData['created_at']) 
            : DateTime.now(),
        userReaction: null,
      );
      
      // 댓글 목록에 추가
      if (_comments.containsKey(blockId)) {
        _comments[blockId]!.add(newComment);
      } else {
        _comments[blockId] = [newComment];
      }
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
      
      return newComment;
    } catch (error) {
      if (kDebugMode) {
        print('댓글 작성 오류: $error');
      }
      rethrow;
    }
  }
  
  /// 댓글에 좋아요/싫어요 추가 또는 변경
  Future<void> reactToComment(int commentId, ReactionType reactionType, String authToken) async {
    final url = Uri.parse(
      '${ApiConstants.baseUrl}${ApiConstants.getCommentReaction(commentId)}'
    );
    
    // API에 전송할 반응 타입 문자열 변환
    String? reactionTypeStr;
    if (reactionType == ReactionType.like) {
      reactionTypeStr = 'like';
    } else if (reactionType == ReactionType.dislike) {
      reactionTypeStr = 'dislike';
    } else {
      reactionTypeStr = null; // 반응 취소
    }
    
    try {
      // 모든 블록의 댓글 목록에서 해당 댓글 찾기
      Comment? targetComment;
      int? targetBlockId;
      
      for (final entry in _comments.entries) {
        final blockId = entry.key;
        final comments = entry.value;
        
        final index = comments.indexWhere((c) => c.commentId == commentId);
        if (index != -1) {
          targetComment = comments[index];
          targetBlockId = blockId;
          break;
        }
      }
      
      if (targetComment == null || targetBlockId == null) {
        throw HttpException('댓글을 찾을 수 없습니다.');
      }
      
      // 낙관적 업데이트 (UI 반응성을 위해 서버 응답 전에 로컬 상태 업데이트)
      final oldReaction = targetComment.userReaction;
      targetComment.applyReaction(reactionType);
      notifyListeners();
      
      // API 요청 전송
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: json.encode({
          'reaction_type': reactionTypeStr,
        }),
      );
      
      // 응답 처리
      final responseData = json.decode(response.body);
      
      // 오류 응답 확인
      if (response.statusCode >= 400) {
        // 오류 발생 시 이전 상태로 롤백
        if (oldReaction != null) {
          targetComment.applyReaction(oldReaction);
        } else {
          targetComment.userReaction = null;
        }
        notifyListeners();
        
        throw HttpException(
          responseData['message'] ?? '댓글 반응 업데이트에 실패했습니다.',
          statusCode: response.statusCode,
        );
      }
      
      // 서버에서 반환한 정확한 좋아요/싫어요 수로 업데이트
      targetComment.likes = responseData['likes'];
      targetComment.dislikes = responseData['dislikes'];
      
      // 반응 타입 업데이트
      if (responseData['user_reaction'] == 'like') {
        targetComment.userReaction = ReactionType.like;
      } else if (responseData['user_reaction'] == 'dislike') {
        targetComment.userReaction = ReactionType.dislike;
      } else {
        targetComment.userReaction = ReactionType.none;
      }
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
    } catch (error) {
      if (kDebugMode) {
        print('댓글 반응 오류: $error');
      }
      rethrow;
    }
  }
  
  /// 특정 위치의 댓글 목록 초기화
  void clearComments(int blockId) {
    if (_comments.containsKey(blockId)) {
      _comments.remove(blockId);
      notifyListeners();
    }
  }
  
  /// 모든 댓글 목록 초기화
  void clearAllComments() {
    _comments.clear();
    notifyListeners();
  }
} 