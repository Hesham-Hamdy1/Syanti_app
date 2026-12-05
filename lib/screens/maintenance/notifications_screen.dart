import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  List<_NotificationItem> _itemsForCurrentUser() {
    final Map<String, dynamic>? user = MockData.currentUser;
    if (user == null) {
      return <_NotificationItem>[];
    }

    final String phone = (user['phone'] ?? '').toString();
    final bool isMechanic = user['userType'] == 'mechanic';

    final List<Map<String, dynamic>> requests =
        List<Map<String, dynamic>>.of(MockData.mockRequests)
          ..sort((Map<String, dynamic> a, Map<String, dynamic> b) {
            return (b['createdAt'] ?? '').toString().compareTo(
              (a['createdAt'] ?? '').toString(),
            );
          });

    final List<_NotificationItem> items = <_NotificationItem>[];

    for (final Map<String, dynamic> request in requests) {
      final bool mine = isMechanic
          ? (request['mechanicPhone'] ?? '').toString() == phone
          : (request['ownerPhone'] ?? '').toString() == phone;
      if (!mine) {
        continue;
      }

      items.add(
        _itemFor(
          status: (request['status'] ?? '').toString(),
          service: (request['serviceType'] ?? '').toString(),
          isMechanic: isMechanic,
        ),
      );
    }

    return items;
  }

  _NotificationItem _itemFor({
    required String status,
    required String service,
    required bool isMechanic,
  }) {
    switch (status) {
      case 'pending':
        return _NotificationItem(
          title: isMechanic ? 'طلب جديد' : 'تم إنشاء الطلب',
          message: isMechanic
              ? 'وصلك طلب $service وفي انتظار ردك.'
              : 'طلب $service وصل للورشة وفي انتظار القبول.',
          icon: Icons.receipt_long_outlined,
          color: AppColors.warningStatus,
        );
      case 'accepted':
        return _NotificationItem(
          title: isMechanic ? 'قبلت الطلب' : 'تم قبول الطلب',
          message: isMechanic
              ? 'قبلت طلب $service.'
              : 'الورشة قبلت طلب $service.',
          icon: Icons.check_circle_outline,
          color: AppColors.successStatus,
        );
      case 'rejected':
        return _NotificationItem(
          title: isMechanic ? 'رفضت الطلب' : 'تم رفض الطلب',
          message: isMechanic
              ? 'رفضت طلب $service.'
              : 'الورشة اعتذرت عن طلب $service، تقدر تختار ورشة تانية.',
          icon: Icons.cancel_outlined,
          color: AppColors.primaryAction,
        );
      case 'completed':
        return _NotificationItem(
          title: isMechanic ? 'أكملت الطلب' : 'تم إكمال الطلب',
          message: isMechanic
              ? 'أكملت طلب $service، والسجل اتضاف للعربية.'
              : 'طلب $service خلص، والسجل اتضاف لتفاصيل العربية.',
          icon: Icons.task_alt,
          color: AppColors.successStatus,
        );
      default:
        return _NotificationItem(
          title: 'تحديث طلب',
          message: 'حالة طلب $service اتغيرت.',
          icon: Icons.notifications_none,
          color: AppColors.primaryAction,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<_NotificationItem> items = _itemsForCurrentUser();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('الإشعارات')),
        body: SafeArea(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    'مفيش إشعارات لحد دلوقتي.',
                    style: AppText.body.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppMetrics.gutter),
                  itemCount: items.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (BuildContext context, int index) =>
                      _NotificationCard(item: items[index]),
                ),
        ),
      ),
    );
  }
}

class _NotificationItem {
  const _NotificationItem({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color color;
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item});

  final _NotificationItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppMetrics.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(item.icon, color: item.color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(item.title, style: AppText.cardTitle),
                const SizedBox(height: 4),
                Text(
                  item.message,
                  style: AppText.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
