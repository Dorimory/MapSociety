import 'package:flutter/material.dart';

import '../models/comment_model.dart';
import '../utils/constants.dart';

/// 지도 위에 표시되는 댓글 컨테이너 위젯 (말풍선 모양)
///
/// 특정 위치에 있는 댓글들을 시각적으로 표현하며,
/// 컨테이너 크기는 댓글 수와 좋아요 수에 비례합니다.
class CommentContainer extends StatelessWidget {
  /// 컨테이너에 표시할 댓글 목록
  final List<Comment> comments;
  
  /// 컨테이너 탭 이벤트 콜백
  final VoidCallback onTap;
  
  /// 도로명 주소 (위치명)
  final String locationName;
  
  /// 표시할 최대 댓글 수
  final int maxComments;
  
  const CommentContainer({
    Key? key,
    required this.comments,
    required this.onTap,
    required this.locationName,
    this.maxComments = 2,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    // 댓글이 없는 경우 빈 컨테이너 반환
    if (comments.isEmpty) {
      return const SizedBox.shrink();
    }
    
    // 테마 정보 가져오기
    final theme = Theme.of(context);
    
    // 좋아요 순으로 정렬된 댓글 목록
    final sortedComments = List<Comment>.from(comments)
      ..sort((a, b) => b.likes.compareTo(a.likes));
    
    // 표시할 댓글 (좋아요 많은 순으로 maxComments개까지)
    final displayComments = sortedComments.take(maxComments).toList();
    
    // 보여지지 않는 댓글 수
    final hiddenComments = comments.length > maxComments ? comments.length - maxComments : 0;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(
          maxWidth: 200,
          minWidth: 150,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 말풍선 컨테이너
            Container(
              decoration: BoxDecoration(
                color: theme.cardColor.withOpacity(0.9),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 위치명 헤더
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.primaryColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      locationName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  
                  const SizedBox(height: 6),
                  
                  // 댓글 목록
                  ...displayComments.map((comment) => _buildCommentItem(
                    context: context,
                    comment: comment,
                    theme: theme,
                  )),
                  
                  // 더 보기 표시
                  if (hiddenComments > 0)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 4,
                        horizontal: 8,
                      ),
                      child: Text(
                        '외 $hiddenComments개 댓글 더보기',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.primaryColor,
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
            
            // 말풍선 삼각형
            Center(
              child: Container(
                width: 15,
                height: 10,
                decoration: BoxDecoration(
                  color: theme.cardColor.withOpacity(0.9),
                ),
                child: CustomPaint(
                  painter: TrianglePainter(
                    color: theme.cardColor.withOpacity(0.9),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  /// 개별 댓글 항목 빌드
  Widget _buildCommentItem({
    required BuildContext context,
    required Comment comment,
    required ThemeData theme,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 프로필 아바타
          CircleAvatar(
            radius: 10,
            backgroundColor: _getAvatarColor(comment.username),
            child: Text(
              comment.username.isNotEmpty
                  ? comment.username[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
          
          const SizedBox(width: 6),
          
          // 댓글 내용
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 사용자 이름
                Text(
                  comment.username,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                
                // 댓글 내용
                Text(
                  comment.content,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 10,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 4),
          
          // 좋아요 수
          Column(
            children: [
              Icon(
                Icons.thumb_up,
                size: 10,
                color: Colors.blue,
              ),
              Text(
                '${comment.likes}',
                style: const TextStyle(
                  fontSize: 8,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
        ],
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
}

/// 말풍선 삼각형을 그리는 CustomPainter
class TrianglePainter extends CustomPainter {
  final Color color;
  
  TrianglePainter({required this.color});
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    
    canvas.drawPath(path, paint);
  }
  
  @override
  bool shouldRepaint(TrianglePainter oldDelegate) => color != oldDelegate.color;
} 