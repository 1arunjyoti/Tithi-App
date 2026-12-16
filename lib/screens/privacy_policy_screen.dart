import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../core/navigation/haptic_back_button.dart';
import '../theme/app_theme.dart';
import '../theme/app_metrics.dart';
import '../theme/app_typography.dart';
import '../widgets/app_card.dart';
import '../widgets/page_scaffold.dart';
import '../widgets/screen_body.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PageScaffold(
      title: Text(l10n?.privacyPolicy ?? 'Privacy Policy'),
      leading: const HapticBackButton(),
      body: ScreenBody(
        child: ListView(
          padding: EdgeInsets.only(
            top: AppSpacing.s16,
            bottom: AppSpacing.s16 + AppTheme.navigationBarInset(context),
          ),
          children: [
            _buildPolicyCard(
              context,
              title: l10n?.privacyYourDataStays ?? 'Your Data Stays With You',
              content:
                  l10n?.privacyYourDataDesc ??
                  'Tithi is privacy-first: all astronomical calculations, calendar generation and event processing happen on your device, and the app contains no account system, analytics or advertising trackers. The exception is place lookup, described in the next card: when you are online, Tithi shares your coordinates, typed place names and approximate map viewports with OpenStreetMap (Nominatim and its tile servers) to name and find places. Nothing else leaves your device.',
              icon: Icons.offline_bolt_rounded,
            ),
            const SizedBox(height: AppSpacing.s16),
            _buildPolicyCard(
              context,
              title: l10n?.privacyLocationUsage ?? 'Location Usage',
              content:
                  l10n?.privacyLocationDesc ??
                  'We request location access to calculate accurate Tithi, Nakshatra and sunrise/sunset timings for your coordinates, which are stored only on this device (in a private on-device database). When online, a GPS fix is sent to OpenStreetMap\'s Nominatim service to turn it into a place name; if Nominatim cannot be reached, a bundled offline city index is used instead. The location picker also loads OpenStreetMap tiles for the area you view, and tapping Temples opens your maps app with a search near your current place. OpenStreetMap receives your IP address with these requests and can observe which places you look up and view. We run no servers of our own and receive none of this data.',
              icon: Icons.location_on_rounded,
            ),
            const SizedBox(height: AppSpacing.s16),
            _buildPolicyCard(
              context,
              title: l10n?.privacyAiTitle ?? 'AI Assist (Optional)',
              content:
                  l10n?.privacyAiDesc ??
                  'AI assist is off by default. When you turn it on and choose to ask AI, Tithi builds a short summary of the panchang for your city (date, tithi, nakshatra, sunrise and sunset) and hands it to the AI app you pick from the system share sheet. Your GPS coordinates are never included, Tithi sends nothing by itself, and the conversation afterwards is governed by that app\'s own privacy policy.',
              icon: Icons.auto_awesome_outlined,
            ),
            const SizedBox(height: AppSpacing.s16),
            _buildPolicyCard(
              context,
              title: l10n?.privacyOffline ?? 'Offline Functionality',
              content:
                  l10n?.privacyOfflineDesc ??
                  'The core Panchang — all calculations, the calendar, festivals, notifications and home-screen widgets — works completely offline, with the Swiss Ephemeris data embedded in the app. Only the optional online place services above (place-name lookup, place search and map tiles) need a network connection.',
              icon: Icons.signal_wifi_off_rounded,
            ),
            const SizedBox(height: AppSpacing.s16),
            _buildPolicyCard(
              context,
              title: l10n?.privacyOpenSource ?? 'Open Source Transparency',
              content:
                  l10n?.privacyOpenSourceDesc ??
                  'Tithi is an open-source project. Our code is publicly available for audit, ensuring that our privacy promises are backed by verifiable transparency. What you see is exactly what you get.',
              icon: Icons.code_rounded,
            ),
            const SizedBox(height: 48),
            Center(
              child: Text(
                l10n?.lastUpdated ?? 'Last Updated: December 2026',
                style: context.textTheme.labelSmall?.copyWith(
                  color: context.hintInk,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPolicyCard(
    BuildContext context, {
    required String title,
    required String content,
    required IconData icon,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.s10),
                decoration: BoxDecoration(
                  color: context.colors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.dense),
                ),
                child: Icon(
                  icon,
                  color: context.colors.primary,
                  size: AppIconSize.nav,
                ),
              ),
              const SizedBox(width: AppSpacing.s16),
              Expanded(
                child: Text(
                  title,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: AppTypography.bold,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            content,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colors.onSurface.withValues(alpha: 0.8),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
