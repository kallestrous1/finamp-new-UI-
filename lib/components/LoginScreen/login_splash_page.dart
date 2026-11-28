import 'package:finamp/components/Buttons/cta_huge.dart';
import 'package:finamp/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

class LoginSplashPage extends StatelessWidget {
  static const routeName = "login/splash";

  final VoidCallback onGetStartedPressed;

  const LoginSplashPage({super.key, required this.onGetStartedPressed});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32.0),
      child: Center(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 80.0, bottom: 60.0),
              child: Image.asset("images/logo_flower.png", height: 180, filterQuality: FilterQuality.medium),
            ),
            Text(
              "Jellyfin powered music streaming.\n\n"
              "Credits to the open source projects Finamp and RadioBrowser\n"
              "\n"
              "To stream your music install Jellyfin on the device with your music files, "
              "and point it at the corresponding folder\n"
              "\n"
              "Once you're connected to the same internet, this app will find "
              "your music automatically.",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 60),
            CTAHuge(
              text: AppLocalizations.of(context)!.loginFlowGetStarted,
              icon: TablerIcons.music,
              onPressed: onGetStartedPressed,
            ),
          ],
        ),
      ),
    );
  }
}
