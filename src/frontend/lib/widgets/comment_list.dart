import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';

import '../models/comment_model.dart';
import '../services/auth_service.dart';
import '../services/comment_service.dart';
import '../utils/constants.dart';
import '../utils/http_exception.dart';
import 'comment_item.dart';
import 'loading_indicator.dart';

/// 댓글 목록 위젯
///
/// 특정 위치에 대한 댓글 목록 표시 및 댓글 작성 기능 제공
class CommentList extends StatefulWidget {
  final int blockId;
  final ScrollController? scrollController;

  const CommentList({
    Key? key,
    required this.blockId,
    this.scrollController,
  }) : super(key: key);

  @override
  State<CommentList> createState() => _CommentListState();
}

class _CommentListState extends State<CommentList> {
  // 댓글 작성 컨트롤러
  final _commentController = TextEditingController();
  
  // 로딩 상태
  bool _isLoading = false;
  
  // 댓글 작성 중 상태
  bool _isSubmitting = false;
  
  // 정렬 기준
  String _sortBy = 'likes';
  
  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }
  
  /// 댓글 작성
  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;
    
    final commentService = Provider.of<CommentService>(context, listen: false);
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
    
    // 입력 비활성화
    setState(() {
      _isSubmitting = true;
    });
    
    try {
      final content = _commentController.text.trim();
      
      // 임시 테스트용 댓글 생성
      final comment = Comment(
        commentId: 50000 + Random().nextInt(10000),
        userId: 9999,
        username: '현재 사용자',
        blockId: widget.blockId,
        content: content,
        likes: 0,
        dislikes: 0,
        createdAt: DateTime.now(),
      );
      
      // 댓글 추가
      commentService.addDummyComment(widget.blockId, comment);
      
      // 입력 필드 초기화
      _commentController.clear();
      
      // 업데이트된 댓글 목록으로 새로고침
      setState(() {
        _isSubmitting = false;
      });
    } catch (error) {
      setState(() {
        _isSubmitting = false;
      });
      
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
  }
  
  /// 댓글 정렬 기준 변경
  Future<void> _changeSortOrder(String sortBy) async {
    if (_sortBy == sortBy) return;
    
    setState(() {
      _isLoading = true;
      _sortBy = sortBy;
    });
    
    final commentService = Provider.of<CommentService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    try {
      // 변경된 정렬 기준으로 댓글 목록 조회
      await commentService.fetchComments(
        widget.blockId,
        authService.token!,
        sort: sortBy,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is HttpException 
                ? error.getFriendlyMessage()
                : '댓글 목록 조회 중 오류가 발생했습니다.'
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
  
  /// 댓글에 좋아요/싫어요 추가
  Future<void> _reactToComment(int commentId, ReactionType reactionType) async {
    final commentService = Provider.of<CommentService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    // 인증 토큰 확인
    if (!authService.isAuth) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('댓글에 반응하려면 로그인이 필요합니다.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    
    try {
      // 댓글 서비스에 반응 추가 요청
      await commentService.reactToComment(
        commentId,
        reactionType,
        authService.token!,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is HttpException 
                ? error.getFriendlyMessage()
                : '댓글 반응 업데이트 중 오류가 발생했습니다.'
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
  
  /// 댓글 목록 위젯 구성
  Widget _buildCommentList() {
    final comments = Provider.of<CommentService>(context)
        .comments[widget.blockId] ?? [];
    
    if (_isLoading) {
      return const LoadingIndicator(message: '댓글을 불러오는 중...');
    }
    
    if (comments.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              '이 위치에 첫 댓글을 남겨보세요!',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }
    
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 80), // 댓글 입력창 아래 패딩
      controller: widget.scrollController,
      itemCount: comments.length,
      itemBuilder: (ctx, index) {
        final comment = comments[index];
        return CommentItem(
          comment: comment,
          onReact: _reactToComment,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        // 댓글 정렬 컨트롤
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SizeConstants.paddingMedium,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppText.commentsTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              _buildSortMenu(context),
            ],
          ),
        ),
        
        const Divider(),
        
        // 댓글 목록
        Expanded(
          child: _buildCommentList(),
        ),
        
        // 댓글 입력창
        _buildCommentInput(context),
      ],
    );
  }
  
  /// 정렬 메뉴 위젯
  Widget _buildSortMenu(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.sort),
      tooltip: '정렬 기준',
      onSelected: _changeSortOrder,
      itemBuilder: (BuildContext context) => [
        const PopupMenuItem<String>(
          value: 'likes',
          child: Row(
            children: [
              Icon(Icons.thumb_up_outlined, size: 16),
              SizedBox(width: 8),
              Text('좋아요순'),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'latest',
          child: Row(
            children: [
              Icon(Icons.access_time, size: 16),
              SizedBox(width: 8),
              Text('최신순'),
            ],
          ),
        ),
        const PopupMenuItem<String>(
          value: 'oldest',
          child: Row(
            children: [
              Icon(Icons.history, size: 16),
              SizedBox(width: 8),
              Text('오래된순'),
            ],
          ),
        ),
      ],
    );
  }
  
  /// 댓글 입력창 위젯
  Widget _buildCommentInput(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(SizeConstants.paddingMedium),
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // 프로필 아이콘 (사용자 이미지 대체)
          CircleAvatar(
            radius: 16,
            backgroundColor: theme.primaryColor.withOpacity(0.1),
            child: Icon(
              Icons.person,
              size: 20,
              color: theme.primaryColor,
            ),
          ),
          
          const SizedBox(width: SizeConstants.spacingMedium),
          
          // 텍스트 입력 필드
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: AppText.commentHint,
                hintStyle: TextStyle(color: Colors.grey[400]),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(
                    SizeConstants.borderRadiusMedium,
                  ),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: SizeConstants.paddingMedium,
                  vertical: SizeConstants.paddingSmall,
                ),
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _addComment(),
            ),
          ),
          
          const SizedBox(width: SizeConstants.spacingMedium),
          
          // 전송 버튼
          _isSubmitting
              ? SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      theme.primaryColor,
                    ),
                  ),
                )
              : IconButton(
                  icon: Icon(
                    Icons.send,
                    color: theme.primaryColor,
                  ),
                  onPressed: _addComment,
                ),
        ],
      ),
    );
  }
} 