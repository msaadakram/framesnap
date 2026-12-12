import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/util/formatters.dart';
import '../../../core/widgets/ds_segmented.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../data/app_settings.dart';
import '../../history/data/history_store.dart';

/// Settings (brief §5.8): theme, defaults, destination, grid, haptics,
/// language, cache, privacy, version, rate/share/contact/licenses.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  int? _cacheBytes;
  bool _clearingCache = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadCacheSize());
  }

  Future<void> _loadCacheSize() async {
    final size = await ref.read(workDirProvider).cacheSizeBytes();
    if (mounted) setState(() => _cacheBytes = size);
  }

  Future<void> _clearCache() async {
    setState(() => _clearingCache = true);
    await ref.read(workDirProvider).clearCache();
    await ref.read(historyProvider.notifier).load();
    if (!mounted) return;
    setState(() {
      _clearingCache = false;
      _cacheBytes = 0;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.cacheCleared)));
  }

  void _patch(AppSettings Function(AppSettings) transform) {
    ref.read(settingsProvider.notifier).patch(transform);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          DsSectionHeader(title: l10n.themeLabel),
          DsSegmented<ThemeMode>(
            segments: [
              (ThemeMode.system, l10n.themeSystem),
              (ThemeMode.light, l10n.themeLight),
              (ThemeMode.dark, l10n.themeDark),
            ],
            selected: settings.themeMode,
            onChanged: (mode) => _patch((s) => s.copyWith(themeMode: mode)),
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.defaultFormatLabel),
          DsSegmented<OutputFormat>(
            segments: [
              (OutputFormat.jpg, 'JPG'),
              (OutputFormat.png, 'PNG'),
              (OutputFormat.webp, 'WebP'),
            ],
            selected: settings.format,
            onChanged: (format) => _patch((s) => s.copyWith(format: format)),
          ),
          const SizedBox(height: AppSpacing.md),
          DsSectionHeader(
            title: '${l10n.defaultQualityLabel} — ${settings.quality}%',
          ),
          Slider(
            value: settings.quality.toDouble(),
            min: 50,
            max: 100,
            divisions: 50,
            label: '${settings.quality}%',
            onChanged: (value) =>
                _patch((s) => s.copyWith(quality: value.round())),
          ),
          const SizedBox(height: AppSpacing.md),
          DsSectionHeader(title: l10n.defaultResolutionLabel),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final preset in ResolutionPreset.values)
                ChoiceChip(
                  label: Text(_resolutionLabel(l10n, preset)),
                  selected: settings.resolution == preset,
                  onSelected: (_) =>
                      _patch((s) => s.copyWith(resolution: preset)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.saveDestinationLabel),
          DsSegmented<SaveDestination>(
            segments: [
              (SaveDestination.gallery, l10n.destGallery),
              (SaveDestination.folder, l10n.destFolder),
              (SaveDestination.zip, l10n.destZip),
              (SaveDestination.share, l10n.destShare),
            ],
            selected: settings.destination,
            onChanged: (dest) => _patch((s) => s.copyWith(destination: dest)),
          ),
          const SizedBox(height: AppSpacing.md),
          DsSectionHeader(title: l10n.gridDensityLabel),
          Row(
            children: [
              for (final n in [2, 3, 4])
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                  child: ChoiceChip(
                    label: Text(l10n.columnsLabel(n)),
                    selected: settings.gridColumns == n,
                    onSelected: (_) =>
                        _patch((s) => s.copyWith(gridColumns: n)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          DsSettingsTile(
            icon: Icons.vibration_outlined,
            title: l10n.hapticsLabel,
            trailing: Switch(
              value: settings.haptics,
              onChanged: (value) => _patch((s) => s.copyWith(haptics: value)),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          DsSectionHeader(title: l10n.languageLabel),
          DsSettingsTile(
            icon: Icons.language,
            title: l10n.languageLabel,
            subtitle: settings.languageCode == null
                ? l10n.languageSystem
                : (settings.languageCode == 'ar' ? 'العربية' : 'English'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final choice = await showDialog<String>(
                context: context,
                builder: (context) => SimpleDialog(
                  title: Text(l10n.languageLabel),
                  children: [
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, ''),
                      child: Text(l10n.languageSystem),
                    ),
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 'en'),
                      child: const Text('English'),
                    ),
                    SimpleDialogOption(
                      onPressed: () => Navigator.pop(context, 'ar'),
                      child: const Text('العربية'),
                    ),
                  ],
                ),
              );
              if (choice == null) return;
              _patch(
                (s) => choice.isEmpty
                    ? s.copyWith(clearLanguage: true)
                    : s.copyWith(languageCode: choice),
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.cacheLabel),
          DsSettingsTile(
            icon: Icons.storage_outlined,
            title: l10n.cacheSizeLabel,
            subtitle: _cacheBytes == null ? '—' : formatBytes(_cacheBytes!),
            trailing: _clearingCache
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : TextButton(
                    onPressed: _clearCache,
                    child: Text(l10n.clearCache),
                  ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.privacy_tip_outlined,
                    color: palette.captureAccent,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.privacyLine,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSettingsTile(
            icon: Icons.star_outline,
            title: l10n.rateAppLabel,
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () =>
                _shareText(context, '${l10n.appTitle} — ${l10n.tagline}'),
          ),
          const SizedBox(height: AppSpacing.sm),
          DsSettingsTile(
            icon: Icons.share_outlined,
            title: l10n.shareAppLabel,
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                _shareText(context, '${l10n.appTitle} — ${l10n.tagline}'),
          ),
          const SizedBox(height: AppSpacing.sm),
          DsSettingsTile(
            icon: Icons.mail_outline,
            title: l10n.contactLabel,
            subtitle: AppConfig.contactEmail,
            trailing: const Icon(Icons.content_copy, size: 18),
            onTap: () async {
              await Clipboard.setData(
                const ClipboardData(text: AppConfig.contactEmail),
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(AppConfig.contactEmail)));
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          DsSettingsTile(
            icon: Icons.description_outlined,
            title: l10n.licensesLabel,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showLicensePage(
              context: context,
              applicationName: AppConfig.appName,
            ),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: AppSpacing.sm),
            DsSettingsTile(
              icon: Icons.widgets_outlined,
              title: l10n.componentGalleryTitle,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/components'),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Center(
            child: Text(
              '${l10n.appVersionLabel} 1.0.0',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: palette.mutedText),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Future<void> _shareText(BuildContext context, String text) async {
    await ref.read(exportServiceProvider).shareFiles([], text: text);
  }

  String _resolutionLabel(AppLocalizations l10n, ResolutionPreset preset) =>
      switch (preset) {
        ResolutionPreset.original => l10n.resolutionOriginal,
        ResolutionPreset.r4k => l10n.resolutionValue4k,
        ResolutionPreset.r1080p => l10n.resolutionValue1080,
        ResolutionPreset.r720p => l10n.resolutionValue720,
        ResolutionPreset.r480p => l10n.resolutionValue480,
        ResolutionPreset.custom => l10n.customWidth,
      };
}
