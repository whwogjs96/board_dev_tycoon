import 'package:flutter/material.dart';
import '../../../domain/entities/employee.dart';

IconData _typeIcon(DeveloperType type) {
  switch (type) {
    case DeveloperType.android:
      return Icons.android;
    case DeveloperType.ios:
      return Icons.phone_iphone;
    case DeveloperType.web:
      return Icons.language;
    case DeveloperType.backend:
      return Icons.storage;
    case DeveloperType.dba:
      return Icons.dns;
  }
}

Color _typeColor(DeveloperType type) {
  switch (type) {
    case DeveloperType.android:
      return Colors.green.shade400;
    case DeveloperType.ios:
      return Colors.purple.shade300;
    case DeveloperType.web:
      return Colors.blue.shade300;
    case DeveloperType.backend:
      return Colors.orange.shade400;
    case DeveloperType.dba:
      return Colors.teal.shade400;
  }
}

class EmployeeListItem extends StatelessWidget {
  final EmployeeInfo data;
  final VoidCallback onHire;
  final VoidCallback? onFire;

  const EmployeeListItem({
    Key? key,
    required this.data,
    required this.onHire,
    this.onFire,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final typeColor = _typeColor(data.type);
    final isActive = data.count > 0;
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: EdgeInsets.zero,
      child: Stack(
        children: [
          // 카드 내용
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 대표 아이콘+타입+레벨텍스트
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: typeColor.withOpacity(0.15),
                        child: Icon(_typeIcon(data.type), color: typeColor, size: 24),
                        radius: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${data.type.displayName} 개발자',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        data.level.displayName,
                        style: const TextStyle(
                          color: Colors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // 3분할 정보 박스
                  Row(
                    children: [
                      _InfoBox(
                        icon: Icons.attach_money,
                        iconColor: Colors.orange[700]!,
                        value: '${data.salary * data.count}',
                        label: '월급',
                      ),
                      const SizedBox(width: 8),
                      _InfoBox(
                        icon: Icons.code,
                        iconColor: Colors.indigo[700]!,
                        value: '${data.codePerSec * data.count}',
                        label: '코드/초',
                      ),
                      const SizedBox(width: 8),
                      _InfoBox(
                        icon: Icons.people,
                        iconColor: Colors.green[700]!,
                        value: '${data.count}',
                        label: '직원',
                        valueStyle: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: isActive ? Colors.black : Colors.grey[400],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _HireImpactRow(
                    salary: data.salary,
                    codePerSec: data.codePerSec,
                  ),
                  const SizedBox(height: 18),
                  // 고용/해고 버튼
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onHire,
                          icon: const Icon(Icons.add, size: 20),
                          label: const Text('고용', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            elevation: 0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onFire,
                          icon: const Icon(Icons.remove, size: 20),
                          label: const Text('해고', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: onFire != null ? Colors.red : Colors.grey,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // 상단 컬러바 (겹치게)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: typeColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final TextStyle? valueStyle;

  const _InfoBox({
    Key? key,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.valueStyle,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(height: 2),
            Text(value, style: valueStyle ?? const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class _HireImpactRow extends StatelessWidget {
  final int salary;
  final int codePerSec;

  const _HireImpactRow({
    required this.salary,
    required this.codePerSec,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '1명당',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _HireImpactValue(
                icon: Icons.money_off,
                value: '-$salary',
                valueColor: Colors.red.shade600,
              ),
              _HireImpactValue(
                icon: Icons.bolt,
                value: '+$codePerSec',
                valueColor: Colors.blue.shade600,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HireImpactValue extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color valueColor;

  const _HireImpactValue({
    required this.icon,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18, color: valueColor),
        const SizedBox(width: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
