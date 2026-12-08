import 'package:flutter/material.dart';

import '../../data/backend.dart';
import '../../data/mock_data.dart';
import '../../data/request_mapping.dart';
import '../../theme/app_theme.dart';
import 'completed_requests_screen.dart';
import 'mechanic_requests_screen.dart';
import 'request_details_screen.dart';
import 'widgets/request_card_widget.dart';
import 'widgets/request_filter_chip_widget.dart';
import 'widgets/request_screen_shell_widget.dart';
import 'widgets/request_status.dart';

class MyRequestsScreen extends StatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  State<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends State<MyRequestsScreen> {
  RequestStatus? _statusFilter;

  List<Map<String, dynamic>> get _requests {
    final String? phone = MockData.currentUser?['phone']?.toString();
    if (phone == null || phone.isEmpty) {
      return <Map<String, dynamic>>[];
    }

    return MockData.mockRequests
        .where((Map<String, dynamic> request) {
          return request['ownerPhone']?.toString() == phone;
        })
        .toList();
  }

  List<Map<String, dynamic>> get _visibleRequests {
    final RequestStatus? filter = _statusFilter;
    if (filter == null) {
      return _requests;
    }

    return _requests.where((Map<String, dynamic> request) {
      final RequestStatus status = requestStatusFromValue(request['status']);
      // الطلب المقبول معناه الورشة بدأت فيه، فبيظهر تحت قيد الصيانة
      if (filter == RequestStatus.inProgress) {
        return status == RequestStatus.accepted ||
            status == RequestStatus.inProgress;
      }
      return status == filter;
    }).toList();
  }

  Future<void> _openRequest(Map<String, dynamic> request) async {
    final RequestCardData? updatedRequest =
        await Navigator.push<RequestCardData>(
          context,
          MaterialPageRoute<RequestCardData>(
            builder: (BuildContext context) =>
                RequestDetailsScreen(request: requestCardFromMap(request)),
          ),
        );

    if (!mounted || updatedRequest == null) {
      return;
    }

    // نفس عنصر الطلب المشترك هو اللي بيتحدّث، فباقي الشاشات بتشوف الحالة الجديدة
    setState(() {
      writeRequestStatus(request, updatedRequest.status);
    });

    try {
      await Backend.syncRequest(request);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(backendErrorMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> requests = _visibleRequests;
    final bool isMechanic =
        MockData.currentUser?['userType']?.toString() == 'mechanic';

    return RequestScreenShellWidget(
      title: 'طلباتي',
      actions: <Widget>[
        IconButton(
          tooltip: 'الطلبات المكتملة',
          onPressed: () {
            Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (BuildContext context) =>
                    const CompletedRequestsScreen(),
              ),
            );
          },
          icon: const Icon(Icons.history),
        ),
        if (isMechanic)
          IconButton(
            tooltip: 'طلبات الميكانيكي',
            onPressed: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (BuildContext context) =>
                      const MechanicRequestsScreen(),
                ),
              );
            },
            icon: const Icon(Icons.build_outlined),
          ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 12, 17, 20),
        children: <Widget>[
          Text(
            'تابع حالة طلبات الصيانة الخاصة بك',
            style: AppText.body.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                RequestFilterChipWidget(
                  label: 'الكل',
                  selected: _statusFilter == null,
                  onTap: () => setState(() => _statusFilter = null),
                ),
                const SizedBox(width: 8),
                RequestFilterChipWidget(
                  label: 'قيد الانتظار',
                  selected: _statusFilter == RequestStatus.pending,
                  onTap: () =>
                      setState(() => _statusFilter = RequestStatus.pending),
                ),
                const SizedBox(width: 8),
                RequestFilterChipWidget(
                  label: 'قيد الصيانة',
                  selected: _statusFilter == RequestStatus.inProgress,
                  onTap: () =>
                      setState(() => _statusFilter = RequestStatus.inProgress),
                ),
                const SizedBox(width: 8),
                RequestFilterChipWidget(
                  label: 'مكتملة',
                  selected: _statusFilter == RequestStatus.completed,
                  onTap: () =>
                      setState(() => _statusFilter = RequestStatus.completed),
                ),
              ],
            ),
          ),
          const SizedBox(height: 17),
          if (requests.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Text(
                _requests.isEmpty
                    ? 'مفيش طلبات صيانة لحد الآن'
                    : 'مفيش طلبات في القسم ده',
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(color: AppColors.textSecondary),
              ),
            )
          else
            ...requests.map(
              (Map<String, dynamic> request) => RequestCardWidget(
                request: requestCardFromMap(request),
                onTap: () => _openRequest(request),
              ),
            ),
        ],
      ),
    );
  }
}
