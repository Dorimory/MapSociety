import 'package:flutter/material.dart';

/// 행정구역(동) 단위 댓글 표시용 이모티콘 말풍선 마커
class DistrictCommentMarker extends StatelessWidget {
  /// 행정구역명
  final String districtName;
  
  /// 해당 행정구역의 전체 댓글 개수
  final int commentCount;
  
  /// 마커 탭 이벤트 콜백
  final VoidCallback onTap;
  
  const DistrictCommentMarker({
    Key? key,
    required this.districtName,
    required this.commentCount,
    required this.onTap,
  }) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    // 댓글 수에 따른 이모티콘 선택
    String emoji;
    Color backgroundColor;
    
    if (commentCount == 0) {
      emoji = '😶';
      backgroundColor = Colors.grey;
    } else if (commentCount < 5) {
      emoji = '🙂';
      backgroundColor = Colors.lightBlue;
    } else if (commentCount < 20) {
      emoji = '😀';
      backgroundColor = Colors.blue;
    } else if (commentCount < 50) {
      emoji = '😄';
      backgroundColor = theme.primaryColor;
    } else {
      emoji = '🔥';
      backgroundColor = Colors.deepOrange;
    }
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 말풍선 컨테이너
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 이모티콘
                  Text(
                    emoji,
                    style: const TextStyle(
                      fontSize: 18,
                    ),
                  ),
                  
                  const SizedBox(width: 6),
                  
                  // 댓글 수와 지역명
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        districtName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                      
                      Text(
                        '댓글 $commentCount개',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // 말풍선 삼각형
            SizedBox(
              width: 15,
              height: 10,
              child: CustomPaint(
                painter: TrianglePainter(
                  color: backgroundColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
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