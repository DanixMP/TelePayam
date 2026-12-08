import 'package:flutter/widgets.dart';
import 'package:university_messenger/features/onboarding/presentation/phone_screen.dart';

/// The welcome step is merged into phone entry: one screen both introduces
/// the app and starts the sign-in. The route stays so existing redirects work.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => const PhoneScreen();
}
