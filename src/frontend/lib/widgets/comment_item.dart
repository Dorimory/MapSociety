import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/comment_model.dart';
import '../utils/constants.dart';

/// 댓글 항목 위젯
///
/// 개별 댓글을 표시하고 좋아요/싫어요 기능 제공
class CommentItem extends StatelessWidget {
  // 표시할 댓글 객체
  final Comment comment;
  
  // 댓글 반응 콜백 함수
  final Function(int, ReactionType) onReact;
  
  // 날짜 포맷터
  final DateFormat _dateFormat = DateFormat('yyyy.MM.dd HH:mm');
  
  CommentItem({
    Key? key,
    required this.comment,
    required this.onReact,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: SizeConstants.paddingMedium,
        vertical: SizeConstants.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(SizeConstants.borderRadiusMedium),
        border: Border.all(
          color: Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(SizeConstants.paddingMedium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 댓글 작성자 정보 행
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 사용자 아바타
                CircleAvatar(
                  radius: 16,
                  backgroundColor: _getAvatarColor(comment.username),
                  child: Text(
                    comment.username.isNotEmpty
                        ? comment.username[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                
                const SizedBox(width: 8),
                
                // 사용자 이름 및 날짜
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        comment.username,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _dateFormat.format(comment.createdAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // 수정됨 표시
                if (comment.updatedAt != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(
                        SizeConstants.borderRadiusSmall,
                      ),
                    ),
                    child: Text(
                      '수정됨',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
              ],
            ),
            
            const SizedBox(height: SizeConstants.spacingMedium),
            
            // 댓글 내용
            Text(
              comment.content,
              style: theme.textTheme.bodyMedium,
            ),
            
            const SizedBox(height: SizeConstants.spacingMedium),
            
            // 댓글 반응 (좋아요/싫어요) 버튼
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // 좋아요 버튼
                _buildReactionButton(
                  context,
                  icon: Icons.thumb_up_outlined,
                  activeIcon: Icons.thumb_up,
                  count: comment.likes,
                  isActive: comment.userReaction == ReactionType.like,
                  onPressed: () => _handleReaction(ReactionType.like),
                ),
                
                // 싫어요 버튼
                _buildReactionButton(
                  context,
                  icon: Icons.thumb_down_outlined,
                  activeIcon: Icons.thumb_down,
                  count: comment.dislikes,
                  isActive: comment.userReaction == ReactionType.dislike,
                  onPressed: () => _handleReaction(ReactionType.dislike),
                ),
                
                // 플래그(신고) 버튼
                IconButton(
                  icon: const Icon(
                    Icons.flag_outlined,
                    size: 16,
                  ),
                  color: Colors.grey[400],
                  onPressed: () {
                    // 신고 기능 구현 (추후 개발)
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('댓글 신고 기능은 개발 중입니다.'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
  
  /// 사용자 이름에 따른 아바타 색상 생성
  Color _getAvatarColor(String username) {
    // 사용자 이름에 따라 고유한 색상 생성
    final List<Color> colors = [
      Colors.blue,
      Colors.green,
      Colors.purple,
      Colors.orange,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
      Colors.red,
    ];
    
    // 간단한 해시 함수로 사용자 이름을 색상 인덱스로 변환
    int hash = 0;
    for (int i = 0; i < username.length; i++) {
      hash = username.codeUnitAt(i) + ((hash << 5) - hash);
    }
    
    return colors[hash.abs() % colors.length];
  }
  
  /// 댓글 반응 처리
  void _handleReaction(ReactionType reactionType) {
    // 현재 사용자의 반응 상태 확인
    final currentReaction = comment.userReaction;
    
    // 같은 반응이 이미 선택되어 있으면 반응 취소
    final newReaction = (currentReaction == reactionType) 
        ? ReactionType.none 
        : reactionType;
    
    // 반응 콜백 함수 호출
    onReact(comment.commentId, newReaction);
  }
  
  /// 반응 버튼 위젯
  Widget _buildReactionButton(
    BuildContext context, {
    required IconData icon,
    required IconData activeIcon,
    required int count,
    required bool isActive,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(SizeConstants.borderRadiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SizeConstants.paddingSmall,
          vertical: 4,
        ),
        child: Row(
          children: [
            Icon(
              isActive ? activeIcon : icon,
              size: 16,
              color: isActive ? theme.primaryColor : Colors.grey[400],
            ),
            const SizedBox(width: 4),
            Text(
              count.toString(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: isActive ? theme.primaryColor : Colors.grey[600],
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
} 