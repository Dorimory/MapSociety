import 'package:flutter/material.dart';

/// 로딩 인디케이터 위젯
///
/// 데이터 로딩 중 상태를 표시하는 애니메이션 위젯
class LoadingIndicator extends StatelessWidget {
  // 표시할 메시지
  final String? message;
  
  // 로딩 인디케이터 크기
  final double size;
  
  // 스트로크 너비
  final double strokeWidth;
  
  // 배경색 (투명도)
  final Color? backgroundColor;
  
  const LoadingIndicator({
    Key? key,
    this.message,
    this.size = 40.0,
    this.strokeWidth = 4.0,
    this.backgroundColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      color: backgroundColor,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 원형 프로그레스 인디케이터
            SizedBox(
              width: size,
              height: size,
              child: CircularProgressIndicator(
                strokeWidth: strokeWidth,
                valueColor: AlwaysStoppedAnimation<Color>(
                  theme.primaryColor,
                ),
              ),
            ),
            
            // 로딩 메시지 (존재하는 경우에만 표시)
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.primaryColor,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
} 