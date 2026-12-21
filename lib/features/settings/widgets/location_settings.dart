import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../providers/location_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import '../../../screens/location_picker_screen.dart';
import '../../../core/feedback/app_messages.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../widgets/app_buttons.dart';
import '../../../widgets/app_dialog.dart';
import '../../../widgets/settings_widgets.dart';

class LocationSettingsSection extends ConsumerWidget {
  const LocationSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locationAsync = ref.watch(currentLocationProvider);
    final locationService = ref.read(locationServiceProvider);
    final isEnabledAsync = ref.watch(locationEnabledProvider);

    final isEnabled = isEnabledAsync.whenOrNull(data: (val) => val);
    final isLoading = isEnabledAsync.isLoading;

    return SettingsSwitchTile(
      icon: Icons.location_on_rounded,
      title: l10n?.autoLocation ?? 'Auto Location',
      subtitle: locationAsync.when(
        data: (loc) {
          final cityName = loc?.cityName;
          if (cityName != null) {
            return l10n?.usingLocation(cityName) ?? 'Using: $cityName';
          }
          return l10n?.useGpsForTithi ??
              'Use GPS for precise Tithi calculation';
        },
        loading: () => l10n?.fetchingLocation ?? 'Fetching location...',
        error: (e, s) => l10n?.locationUnavailable ?? 'Location unavailable',
      ),
      value: isEnabled ?? false,
      isLoading: isLoading,
      onChanged: isEnabled == null
          ? null
          : (val) async {
              if (val) {
                // User wants to enable location
                var permission = await Geolocator.checkPermission();

                if (permission == LocationPermission.deniedForever) {
                  // Permission permanently denied, guide user to app settings
                  if (context.mounted) {
                    final shouldOpenSettings = await AppDialog.show<bool>(
                      context,
                      title: l10n?.permissionRequired ?? 'Permission Required',
                      content: Text(
                        l10n?.locationPermissionPermanentlyDenied ?? 'Location permission was permanently denied. Please enable it in your device settings.',
                      ),
                      actions: [
                        AppButton(
                          style: M3EButtonStyle.text,
                          onPressed: () => Navigator.of(
                            context,
                            rootNavigator: true,
                          ).pop(false),
                          child: Text(l10n?.cancel ?? 'Cancel'),
                        ),
                        AppButton(
                          onPressed: () => Navigator.of(
                            context,
                            rootNavigator: true,
                          ).pop(true),
                          child: Text(l10n?.openSettings ?? 'Open Settings'),
                        ),
                      ],
                    );

                    if (shouldOpenSettings == true) {
                      await Geolocator.openAppSettings();
                    }
                    return; // Don't enable until user grants permission manually
                  }
                }

                if (permission == LocationPermission.denied) {
                  permission = await Geolocator.requestPermission();
                  if (permission == LocationPermission.denied ||
                      permission == LocationPermission.deniedForever) {
                    // Permission still denied, don't enable
                    if (context.mounted) {
                      showAppMessage(
                        context,
                        l10n?.locationPermissionDenied ??
                            'Location permission denied.',
                        kind: AppMessageKind.error,
                      );
                    }
                    return;
                  }
                }
              }

              await locationService.setLocationEnabled(val);
              // Invalidate both providers to refresh state; the clock moves
              // with the toggle (live -> device, manual -> the place).
              ref.invalidate(locationEnabledProvider);
              refreshPlaceContext(ref);
            },
    );
  }
}

class HomeLocationSetting extends ConsumerWidget {
  const HomeLocationSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final homeLocation = ref.watch(homeLocationProvider);

    return SettingsActionTile(
      icon: Icons.home_rounded,
      title: l10n?.homeLocation ?? 'Home Location',
      // Bare trailing text at its natural width, like every other settings
      // row: the title gets the full remaining row width. ListTile
      // measures trailing first, so a long city name always paints in
      // full on one line and the title wraps before the city truncates —
      // deliberate priority. (The old fixed 120dp box reserved that width
      // even for "Not set", squeezing the title onto a second line.)
      trailing: Text(
        homeLocation?.cityName ?? (l10n?.notSet ?? 'Not set'),
        textAlign: TextAlign.end,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.textTheme.labelSmall?.copyWith(
          color: context.secondaryInk,
        ),
      ),
      onTap: () {
        // Hierarchical drill: settings row → map picker.
        AppRoutes.pushSharedX(context, const LocationPickerScreen());
      },
    );
  }
}

/// Opt-in for online place services (Nominatim reverse geocode/search and
/// OSM map tiles). Off by default: with it off, place naming and search
/// use the bundled offline city index and the app sends nothing anywhere.
/// The service owns the persisted state (location_settings box); this tile
/// only renders it and invalidates the provider the picker watches for
/// its tile layer.
class OnlinePlaceLookupSetting extends ConsumerWidget {
  const OnlinePlaceLookupSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enabledAsync = ref.watch(onlinePlaceLookupEnabledProvider);
    final enabled = enabledAsync.whenOrNull(data: (val) => val);

    return SettingsSwitchTile(
      icon: Icons.language_rounded,
      title: l10n?.onlinePlaceLookup ?? 'Online place lookup',
      subtitle: l10n?.onlinePlaceLookupSubtitle ?? 'Off by default. When on, place names, search and map tiles use OpenStreetMap, with the offline city index as fallback.',
      value: enabled ?? false,
      isLoading: enabledAsync.isLoading,
      onChanged: enabled == null
          ? null
          : (val) async {
              await ref
                  .read(locationServiceProvider)
                  .setOnlinePlaceLookupEnabled(val);
              ref.invalidate(onlinePlaceLookupEnabledProvider);
              refreshPlaceContext(ref);
            },
    );
  }
}
