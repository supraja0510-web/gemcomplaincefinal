import 'package:flutter/material.dart';

import 'screens/role_select_screen.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const GemComplianceApp());
}

class GemComplianceApp extends StatelessWidget {
  const GemComplianceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeM ComplianceAI',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const RoleSelectScreen(),
    );
  }
}
