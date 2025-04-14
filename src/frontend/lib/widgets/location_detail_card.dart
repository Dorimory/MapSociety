import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/location_model.dart';
import '../services/auth_service.dart';
import '../utils/constants.dart';

/// 위치 상세 정보 카드 위젯
///
/// 선택된 위치의 상세 정보를 표시
class LocationDetailCard extends StatelessWidget {
  final LocationBlock locationBlock;
  final LocationDetail locationDetail;

  const LocationDetailCard({
    Key? key,
    required this.locationBlock,
    required this.locationDetail,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authService = Provider.of<AuthService>(context, listen: false);
    
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(SizeConstants.paddingMedium),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(SizeConstants.borderRadiusMedium),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 주소 정보
          Padding(
            padding: const EdgeInsets.all(SizeConstants.paddingMedium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 위치 주소
                Text(
                  locationDetail.fullAddress,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                const SizedBox(height: SizeConstants.spacingSmall),
                
                // 위치 블록 ID
                Text(
                  '블록 ID: ${locationBlock.blockId}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                
                const SizedBox(height: SizeConstants.spacingMedium),
                
                // 댓글 개수
                Row(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 16,
                      color: theme.primaryColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${locationBlock.hasComments ? (locationBlock.topComments?.length ?? 0) : 0} 개의 댓글',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // 위치 정보 통계 (댓글 수, 방문 수 등)
          _buildStatisticsRow(context),
          
          // 위치에 대한 버튼 액션
          _buildActionButtons(context),
        ],
      ),
    );
  }
  
  /// 위치 통계 정보 행
  Widget _buildStatisticsRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SizeConstants.paddingMedium,
        vertical: SizeConstants.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(SizeConstants.borderRadiusSmall),
      ),
      margin: const EdgeInsets.symmetric(
        horizontal: SizeConstants.paddingMedium,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // 인기도 (임의의 값)
          _buildStatItem(
            context,
            Icons.trending_up,
            '인기도',
            '${locationBlock.blockId % 100 + 50}%',
          ),
          
          // 방문 횟수 (임의의 값)
          _buildStatItem(
            context,
            Icons.people_outline,
            '방문',
            '${locationBlock.blockId % 1000 + 123}회',
          ),
          
          // 최근 업데이트 (현재 날짜 기준 n일 전)
          _buildStatItem(
            context,
            Icons.update,
            '업데이트',
            '${DateTime.now().day % 7 + 1}일 전',
          ),
        ],
      ),
    );
  }
  
  /// 통계 아이템 위젯
  Widget _buildStatItem(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    final theme = Theme.of(context);
    
    return Column(
      children: [
        Icon(
          icon,
          size: 18,
          color: theme.primaryColor.withOpacity(0.7),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
  
  /// 액션 버튼 행
  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SizeConstants.paddingMedium),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          // 공유 버튼
          _buildActionButton(
            context,
            Icons.share,
            AppText.shareLabel,
            onPressed: () {
              // 공유 기능 구현 (추후 개발)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('위치 공유 기능은 개발 중입니다.'),
                ),
              );
            },
          ),
          
          // 내비게이션 버튼
          _buildActionButton(
            context,
            Icons.navigation,
            AppText.navigateLabel,
            onPressed: () {
              // 내비게이션 기능 구현 (추후 개발)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('내비게이션 기능은 개발 중입니다.'),
                ),
              );
            },
          ),
          
          // 저장 버튼
          _buildActionButton(
            context,
            Icons.bookmark_border,
            AppText.saveLabel,
            onPressed: () {
              // 저장 기능 구현 (추후 개발)
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('위치 저장 기능은 개발 중입니다.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
  
  /// 액션 버튼 위젯
  Widget _buildActionButton(
    BuildContext context,
    IconData icon,
    String label,
    {required VoidCallback onPressed}
  ) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(SizeConstants.borderRadiusSmall),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SizeConstants.paddingSmall,
          vertical: SizeConstants.paddingSmall,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: theme.primaryColor,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
} 