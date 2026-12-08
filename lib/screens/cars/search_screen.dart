import 'package:flutter/material.dart';

import '../../data/mock_data.dart';
import '../../theme/app_theme.dart';
import '../requests/mechanic_details_screen.dart';
import '../requests/mechanics_list_screen.dart';
import '../requests/widgets/request_screen_shell_widget.dart';
import '../requests/widgets/request_section_heading_widget.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _resultTile({
    required Widget leading,
    required String title,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppMetrics.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: leading,
        title: Text(title, style: AppText.cardTitle),
        subtitle: subtitle == null || subtitle.isEmpty
            ? null
            : Text(
                subtitle,
                style: AppText.fieldLabel.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: AppColors.textSecondary,
        ),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String query = _query.trim().toLowerCase();

    final List<Map<String, Object>> services = MockData.mockServices.where((
      Map<String, Object> service,
    ) {
      final String title = service['title'].toString().replaceAll('\n', ' ');
      return title.toLowerCase().contains(query);
    }).toList();

    final List<Map<String, dynamic>> workshops = MockData.mockMechanics.where((
      Map<String, dynamic> workshop,
    ) {
      final String text =
          '${workshop['workshopName'] ?? ''} '
          '${workshop['specialty'] ?? ''} '
          '${workshop['address'] ?? ''}';
      return text.toLowerCase().contains(query);
    }).toList();

    return RequestScreenShellWidget(
      title: 'البحث',
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(17, 12, 17, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (String value) {
                setState(() => _query = value);
              },
              decoration: InputDecoration(
                hintText: 'ابحث عن خدمة أو ورشة...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'مسح البحث',
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          Expanded(
            child: services.isEmpty && workshops.isEmpty
                ? Center(
                    child: Text(
                      'مفيش نتائج مطابقة',
                      style: AppText.body.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(17, 8, 17, 20),
                    children: <Widget>[
                      if (services.isNotEmpty) ...<Widget>[
                        const RequestSectionHeadingWidget('الخدمات'),
                        ...services.map(
                          (Map<String, Object> service) => _resultTile(
                            leading: Icon(
                              service['icon'] as IconData,
                              color: AppColors.primaryAction,
                            ),
                            title: service['title'].toString().replaceAll(
                              '\n',
                              ' ',
                            ),
                            onTap: () {
                              Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (BuildContext context) =>
                                      const MechanicsListScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (workshops.isNotEmpty) ...<Widget>[
                        const RequestSectionHeadingWidget('الورش'),
                        ...workshops.map(
                          (Map<String, dynamic> workshop) => _resultTile(
                            leading: const Icon(
                              Icons.build,
                              color: AppColors.primaryAction,
                            ),
                            title:
                                workshop['workshopName']?.toString() ??
                                'ورشة صيانة',
                            subtitle:
                                '${workshop['specialty'] ?? ''} • '
                                '${workshop['address'] ?? ''}',
                            onTap: () {
                              Navigator.push<void>(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (BuildContext context) =>
                                      MechanicDetailsScreen(mechanic: workshop),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
