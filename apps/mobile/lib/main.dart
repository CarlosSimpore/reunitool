import 'package:flutter/material.dart';
import 'core/repositories/fake_meeting_repository.dart';
import 'core/repositories/meeting_repository.dart';
import 'core/theme/app_theme.dart';
import 'features/home/screens/home_operational_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final MeetingRepository meetingRepository = FakeMeetingRepository();
  runApp(ReunitoolMobileApp(repository: meetingRepository));
}

class ReunitoolMobileApp extends StatelessWidget {
  final MeetingRepository repository;

  const ReunitoolMobileApp({
    super.key,
    required this.repository,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reunitool Field',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: HomeOperationalScreen(repository: repository),
    );
  }
}
