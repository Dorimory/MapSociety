import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/comment_model.dart';
import '../utils/constants.dart';
import '../utils/http_exception.dart';

/// 댓글 관련 작업을 처리하는 서비스 클래스
/// 
/// 댓글 조회, 작성, 좋아요/싫어요 기능 제공
class CommentService with ChangeNotifier {
  // 특정 위치에 댓글 목록 (블록 ID를 키로 사용)
  final Map<int, List<Comment>> _comments = {};
  
  // 댓글 목록 getter
  Map<int, List<Comment>> get comments => _comments;
  
  /// 더미 댓글을 위치에 직접 추가하는 메서드 (테스트 용도)
  void addDummyComment(int blockId, Comment comment) {
    if (_comments.containsKey(blockId)) {
      _comments[blockId]!.insert(0, comment); // 목록 맨 앞에 추가 (최신 댓글)
    } else {
      _comments[blockId] = [comment];
    }
    notifyListeners();
  }
  
  /// 특정 위치의 댓글 목록 가져오기
  Future<List<Comment>> fetchComments(int blockId, String authToken, {String sort = 'likes'}) async {
    try {
      // 현재 API 서버가 없으므로 더미 데이터 반환
      await Future.delayed(const Duration(milliseconds: 500)); // 실제 API 요청을 시뮬레이션
      
      // 블록 ID에 따라 더미 댓글 가져오기
      final dummyComments = _getDummyComments(blockId);
      
      // 정렬 옵션에 따라 정렬
      if (sort == 'likes') {
        dummyComments.sort((a, b) => b.likes.compareTo(a.likes));
      } else if (sort == 'recent') {
        dummyComments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
      
      // 댓글 목록 저장
      _comments[blockId] = dummyComments;
      
      // 리스너에게 상태 변경 알림
      notifyListeners();
      
      return dummyComments;
    } catch (error) {
      if (kDebugMode) {
        print('댓글 가져오기 오류: $error');
      }
      throw HttpException('댓글을 불러올 수 없습니다.');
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
  
  /// 블록 ID에 따른 더미 댓글 반환
  List<Comment> _getDummyComments(int blockId) {
    final random = Random();
    
    // 서울 지역 더미 댓글
    final seoulComments = {
      // 강남구 (블록 ID: 1, 2)
      1: [
        Comment(
          commentId: 1,
          userId: 101,
          username: '강남러버',
          blockId: 1,
          content: '이 지역은 정말 편리해요. 모든 것이 가까이 있어서 좋습니다.',
          likes: 25,
          dislikes: 3,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        Comment(
          commentId: 2,
          userId: 102,
          username: '서울나그네',
          blockId: 1,
          content: '카페가 많아서 회의하기 좋아요. 근데 주차가 너무 어렵네요...',
          likes: 18,
          dislikes: 5,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
        Comment(
          commentId: 3,
          userId: 103,
          username: '도시여행자',
          blockId: 1,
          content: '강남역 근처라 교통은 정말 편리한데, 사람이 너무 많아요. 조금 북적거려요.',
          likes: 15,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(hours: 12)),
        ),
      ],
      2: [
        Comment(
          commentId: 4,
          userId: 104,
          username: '맛집헌터',
          blockId: 2,
          content: '여기 근처에 맛집이 많아요! 특히 분식집이 맛있습니다. 추천해요.',
          likes: 42,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
        Comment(
          commentId: 5,
          userId: 105,
          username: '직장인A',
          blockId: 2,
          content: '점심시간에 항상 사람이 많지만, 식당 종류가 다양해서 선택지가 많아요.',
          likes: 20,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
      
      // 서초구 (블록 ID: 3, 4)
      3: [
        Comment(
          commentId: 6,
          userId: 106,
          username: '음악애호가',
          blockId: 3,
          content: '예술의 전당이 가까워서 좋아요. 주말에 공연 보기 정말 좋습니다.',
          likes: 30,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
        Comment(
          commentId: 7,
          userId: 107,
          username: '서리풀',
          blockId: 3,
          content: '조용한 주거지로 좋습니다. 가끔 산책하기 좋아요.',
          likes: 15,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
      4: [
        Comment(
          commentId: 8,
          userId: 108,
          username: '법대생',
          blockId: 4,
          content: '법원, 검찰청이 가까워서 관련 일 보기 편리합니다.',
          likes: 22,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
      ],
      
      // 마포구 (블록 ID: 5, 6, 15, 16, 17)
      5: [
        Comment(
          commentId: 9,
          userId: 109,
          username: '한강러버',
          blockId: 5,
          content: '한강 공원이 가까워서 저녁에 산책하기 좋아요. 뷰가 정말 멋집니다.',
          likes: 45,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        Comment(
          commentId: 10,
          userId: 110,
          username: '맥주홀릭',
          blockId: 5,
          content: '주변에 맥주 맛집이 많아서 좋아요. 특히 수제맥주 카페가 추천!',
          likes: 38,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(hours: 20)),
        ),
      ],
      6: [
        Comment(
          commentId: 11,
          userId: 111,
          username: '홍대사람',
          blockId: 6,
          content: '홍대 근처라 문화생활 즐기기 좋아요. 전시회도 많고 카페도 예쁜 곳이 많아요.',
          likes: 55,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
        Comment(
          commentId: 12,
          userId: 112,
          username: '밤문화',
          blockId: 6,
          content: '밤에도 활기차서 좋아요. 하지만 주말에는 너무 시끄러울 때도 있어요.',
          likes: 30,
          dislikes: 10,
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ],
      15: [
        Comment(
          commentId: 13,
          userId: 113,
          username: '예술가',
          blockId: 15,
          content: '이 거리에는 작은 갤러리들이 많아서 예술 감상하기 좋아요.',
          likes: 28,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
      ],
      16: [
        Comment(
          commentId: 14,
          userId: 114,
          username: '먹방러',
          blockId: 16,
          content: '맛집 천국이에요! 한 번 먹으러 왔다가 또 오게 되는 곳입니다.',
          likes: 60,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ],
      17: [
        Comment(
          commentId: 15,
          userId: 115,
          username: '클럽러버',
          blockId: 17,
          content: '젊은 사람들이 많아 활기찬 분위기가 좋아요. 핫플레이스!',
          likes: 40,
          dislikes: 5,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
      
      // 종로구 (블록 ID: 7, 8)
      7: [
        Comment(
          commentId: 16,
          userId: 116,
          username: '역사투어',
          blockId: 7,
          content: '역사적인 장소들이 많아서 산책하면서 구경하기 좋아요.',
          likes: 35,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 7)),
        ),
        Comment(
          commentId: 17,
          userId: 117,
          username: '궁궐마니아',
          blockId: 7,
          content: '경복궁, 창덕궁이 가까워서 역사 탐방하기 좋습니다.',
          likes: 42,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
      ],
      8: [
        Comment(
          commentId: 18,
          userId: 118,
          username: '인사동',
          blockId: 8,
          content: '전통과 현대가 공존하는 거리가 매력적이에요.',
          likes: 38,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
      ],
      
      // 영등포구 (블록 ID: 9, 10)
      9: [
        Comment(
          commentId: 19,
          userId: 119,
          username: '여의도봄',
          blockId: 9,
          content: '봄에 벚꽃이 정말 예뻐요. 여의도 한강공원 꼭 방문해보세요.',
          likes: 70,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 10)),
        ),
        Comment(
          commentId: 20,
          userId: 120,
          username: '금융맨',
          blockId: 9,
          content: '금융 중심지라 업무 보기 좋지만, 퇴근 시간에는 너무 혼잡해요.',
          likes: 25,
          dislikes: 8,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ],
      10: [
        Comment(
          commentId: 21,
          userId: 121,
          username: '타임스퀘어',
          blockId: 10,
          content: '쇼핑하기 좋은 위치에요. 영화관, 마트, 백화점 모두 한 곳에!',
          likes: 45,
          dislikes: 3,
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
      ],
    };
    
    // 서울 이외 전국 지역 댓글 (새로 추가)
    // 각 지역별 블록 ID 범위: 100-149 (50개)
    final nationalComments = {
      // 부산 (블록 ID: 100-109)
      100: [ // 해운대
        Comment(
          commentId: 1001,
          userId: 201,
          username: '해운대파도',
          blockId: 100,
          content: '해운대 해변은 정말 아름다워요. 특히 일출이 장관입니다.',
          likes: 85,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
        Comment(
          commentId: 1002,
          userId: 202,
          username: '바다사랑',
          blockId: 100,
          content: '여름에 해수욕장이 정말 붐비지만, 그만큼 즐거운 분위기예요.',
          likes: 60,
          dislikes: 5,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
      ],
      101: [ // 광안리
        Comment(
          commentId: 1003,
          userId: 203,
          username: '광안대교뷰',
          blockId: 101,
          content: '밤에 보는 광안대교 야경이 정말 환상적입니다. 꼭 밤에 오세요.',
          likes: 120,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 7)),
        ),
      ],
      102: [ // 남포동
        Comment(
          commentId: 1004,
          userId: 204,
          username: '부산찐맛집',
          blockId: 102,
          content: '여기 국제시장 주변 골목에 숨겨진 맛집이 많아요. 특히 어묵이 일품!',
          likes: 55,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ],
      
      // 대구 (블록 ID: 110-114)
      110: [ // 동성로
        Comment(
          commentId: 1005,
          userId: 205,
          username: '대구쇼핑',
          blockId: 110,
          content: '쇼핑하기 좋은 거리예요. 젊은 사람들이 많고 활기찹니다.',
          likes: 45,
          dislikes: 3,
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
        Comment(
          commentId: 10050,
          userId: 2050,
          username: '동성로찐팬',
          blockId: 110,
          content: '대구 여행하면 꼭 와봐야 하는 곳이에요. 카페거리도 잘 되어있어요.',
          likes: 40,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
        Comment(
          commentId: 10051,
          userId: 2051,
          username: '스트릿푸드',
          blockId: 110,
          content: '대구 크림빵, 납작만두 등 먹거리도 다양해서 좋아요!',
          likes: 38,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ],
      111: [ // 수성못
        Comment(
          commentId: 1006,
          userId: 206,
          username: '힐링타임',
          blockId: 111,
          content: '도심 속 힐링 공간이에요. 산책하기 정말 좋습니다.',
          likes: 62,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
        Comment(
          commentId: 10060,
          userId: 2060,
          username: '대구맘',
          blockId: 111,
          content: '저녁에 오면 예쁜 조명이 켜져서 더 멋있어요. 나들이 코스로 추천합니다.',
          likes: 55,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
        Comment(
          commentId: 10061,
          userId: 2061,
          username: '물안개',
          blockId: 111,
          content: '이른 아침에 오면 물안개가 피어올라서 환상적인 풍경을 볼 수 있어요.',
          likes: 48,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
      ],
      
      // 인천 (블록 ID: 115-119)
      115: [ // 송도
        Comment(
          commentId: 1007,
          userId: 207,
          username: '미래도시',
          blockId: 115,
          content: '현대적인 도시 모습이 멋져요. 센트럴파크에서 산책하기 좋습니다.',
          likes: 50,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 8)),
        ),
        Comment(
          commentId: 10070,
          userId: 2070,
          username: '송도주민',
          blockId: 115,
          content: '깨끗하고 잘 정돈된 도시 환경이 좋아요. 자전거 타기도 좋습니다!',
          likes: 42,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
        Comment(
          commentId: 10071,
          userId: 2071,
          username: '인천러버',
          blockId: 115,
          content: '트라이볼 근처 맛집 많아요. 주말에 가족과 함께 오기 좋은 곳입니다.',
          likes: 38,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
      116: [ // 차이나타운
        Comment(
          commentId: 1008,
          userId: 208,
          username: '중화요리',
          blockId: 116,
          content: '중국 음식 맛집이 많아요. 짜장면의 본고장을 느낄 수 있습니다.',
          likes: 70,
          dislikes: 4,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
        Comment(
          commentId: 10080,
          userId: 2080,
          username: '인천여행',
          blockId: 116,
          content: '주말에 항상 사람이 많지만 그만큼 활기찬 분위기가 좋아요. 공화춘 짜장면 맛있어요!',
          likes: 65,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
        Comment(
          commentId: 10081,
          userId: 2081,
          username: '역사탐방',
          blockId: 116,
          content: '인천 개항장 역사문화 탐방로를 따라 걸으면서 개항기 건물들을 구경할 수 있어요.',
          likes: 55,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ],
      
      // 광주 (블록 ID: 120-124)
      120: [ // 충장로
        Comment(
          commentId: 1009,
          userId: 209,
          username: '광주쇼핑',
          blockId: 120,
          content: '쇼핑과 먹거리가 풍부한 곳이에요. 젊은 거리라 활기차요.',
          likes: 40,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 7)),
        ),
      ],
      121: [ // 국립아시아문화전당
        Comment(
          commentId: 1010,
          userId: 210,
          username: '문화생활',
          blockId: 121,
          content: '건축물이 멋지고 다양한 전시를 볼 수 있어요. 주변 카페도 분위기 좋습니다.',
          likes: 55,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 10)),
        ),
      ],
      
      // 대전 (블록 ID: 125-129)
      125: [ // 엑스포과학공원
        Comment(
          commentId: 1011,
          userId: 211,
          username: '과학덕후',
          blockId: 125,
          content: '아이들과 함께 과학을 쉽게 배울 수 있는 곳이에요. 주말 나들이로 좋습니다.',
          likes: 65,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
      ],
      126: [ // 성심당
        Comment(
          commentId: 1012,
          userId: 212,
          username: '빵순이',
          blockId: 126,
          content: '대전 하면 성심당! 튀김소보로가 정말 맛있어요. 꼭 맛보세요.',
          likes: 85,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 4)),
        ),
      ],
      
      // 울산 (블록 ID: 130-134)
      130: [ // 대왕암공원
        Comment(
          commentId: 1013,
          userId: 213,
          username: '울산바다',
          blockId: 130,
          content: '바다 경치가 아름다워요. 산책로도 잘 되어있어서 걷기 좋습니다.',
          likes: 58,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 8)),
        ),
      ],
      131: [ // 태화강국가정원
        Comment(
          commentId: 1014,
          userId: 214,
          username: '정원사랑',
          blockId: 131,
          content: '도심 속 자연을 느낄 수 있어요. 특히 봄에 꽃이 만발할 때 방문하세요.',
          likes: 70,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
      ],
      
      // 제주 (블록 ID: 135-139)
      135: [ // 성산일출봉
        Comment(
          commentId: 1015,
          userId: 215,
          username: '제주사랑',
          blockId: 135,
          content: '일출을 보기 위해 새벽에 가면 정말 장관이에요. 등산로도 잘 되어있습니다.',
          likes: 130,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 9)),
        ),
        Comment(
          commentId: 1016,
          userId: 216,
          username: '여행가이드',
          blockId: 135,
          content: '주변에 우도로 가는 배도 있어서 함께 둘러보기 좋아요.',
          likes: 95,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 7)),
        ),
      ],
      136: [ // 올레길
        Comment(
          commentId: 1017,
          userId: 217,
          username: '트레킹맘',
          blockId: 136,
          content: '걷기 좋은 코스예요. 자연을 느끼며 힐링할 수 있습니다.',
          likes: 85,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 6)),
        ),
      ],
      137: [ // 한라산
        Comment(
          commentId: 1018,
          userId: 218,
          username: '산악인',
          blockId: 137,
          content: '정상에서 보는 경치가 정말 환상적이에요. 등산 장비 꼭 챙겨가세요.',
          likes: 110,
          dislikes: 3,
          createdAt: DateTime.now().subtract(const Duration(days: 10)),
        ),
      ],
      
      // 강원 (블록 ID: 140-144)
      140: [ // 경포대해변
        Comment(
          commentId: 1019,
          userId: 219,
          username: '강릉커피',
          blockId: 140,
          content: '해변도 좋지만 근처 커피거리의 카페들이 분위기 좋고 커피도 맛있어요.',
          likes: 75,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 7)),
        ),
      ],
      141: [ // 설악산
        Comment(
          commentId: 1020,
          userId: 220,
          username: '등산가',
          blockId: 141,
          content: '계절마다 다른 매력이 있어요. 특히 가을 단풍이 아름답습니다.',
          likes: 95,
          dislikes: 0,
          createdAt: DateTime.now().subtract(const Duration(days: 8)),
        ),
      ],
      
      // 전주 (블록 ID: 145-149)
      145: [ // 한옥마을
        Comment(
          commentId: 1021,
          userId: 221,
          username: '한옥사랑',
          blockId: 145,
          content: '전통 한옥의 아름다움을 느낄 수 있어요. 한복 체험도 해보세요.',
          likes: 88,
          dislikes: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 5)),
        ),
        Comment(
          commentId: 1022,
          userId: 222,
          username: '맛집여행',
          blockId: 145,
          content: '전주비빔밥, 콩나물국밥 등 전통 음식을 맛볼 수 있는 맛집이 많아요.',
          likes: 105,
          dislikes: 2,
          createdAt: DateTime.now().subtract(const Duration(days: 3)),
        ),
      ],
    };
    
    // 블록 ID에 해당하는 댓글 반환
    if (blockId >= 100 && blockId < 150) {
      // 전국 지역 댓글 반환
      return nationalComments[blockId] ?? [];
    } else {
      // 서울 지역 댓글 반환
      return seoulComments[blockId] ?? [];
    }
  }
} 