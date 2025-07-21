import 'package:flutter/material.dart';
import '../../viewmodels/office/office_viewmodel.dart';

class OfficeMarqueeWidget extends StatelessWidget {
  final OfficeViewModel officeViewModel;
  final double scrollOffset;
  final GlobalKey textKey;
  final double textFlowWidth;

  const OfficeMarqueeWidget({
    super.key,
    required this.officeViewModel,
    required this.scrollOffset,
    required this.textKey,
    this.textFlowWidth = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Container(
        key: officeViewModel.marqueeKey,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // 전광판 아이콘 (고정 위치)
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            // 메시지 텍스트 (스크롤 애니메이션) - 고정된 공간에서만 스크롤
            Expanded(
              child: ClipRect(
                child: Transform.translate(
                  offset: Offset(scrollOffset, 0),
                  child: Text(
                    key: textKey,
                    officeViewModel.messages[officeViewModel.currentMessageIndex],
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      fontFamily: 'monospace',
                    ),
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    maxLines: 1,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // 전광판 아이콘 (고정 위치)
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
} 