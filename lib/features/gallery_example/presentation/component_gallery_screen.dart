import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_theme.dart';
import '../../../core/design/app_tokens.dart';
import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_image_tile.dart';
import '../../../core/widgets/ds_segmented.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';

import 'dart:io';

/// Debug-only component gallery (brief §6): every design-system component
/// in every state, in both themes.
class ComponentGalleryScreen extends StatefulWidget {
  const ComponentGalleryScreen({super.key});

  @override
  State<ComponentGalleryScreen> createState() => _ComponentGalleryScreenState();
}

class _ComponentGalleryScreenState extends State<ComponentGalleryScreen> {
  bool _dark = true;
  String _segment = 'a';
  double _slider = 40;
  RangeValues _range = const RangeValues(20, 80);
  bool _switch = true;
  int _chip = 1;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Debug builds only')),
      );
    }
    final theme = _dark ? AppTheme.dark() : AppTheme.light();
    return Theme(
      data: theme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Components'),
          actions: [
            IconButton(
              tooltip: 'Toggle theme',
              icon: Icon(_dark ? Icons.light_mode : Icons.dark_mode),
              onPressed: () => setState(() => _dark = !_dark),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            const DsSectionHeader(title: 'Buttons'),
            DsPrimaryButton(
              label: 'Primary',
              icon: Icons.play_arrow,
              onPressed: () {},
            ),
            const SizedBox(height: AppSpacing.sm),
            DsPrimaryButton(label: 'Loading', loading: true, onPressed: null),
            const SizedBox(height: AppSpacing.sm),
            DsPrimaryButton(label: 'Disabled', onPressed: null),
            const SizedBox(height: AppSpacing.sm),
            DsSecondaryButton(
              label: 'Secondary',
              icon: Icons.add,
              onPressed: () {},
            ),
            const SizedBox(height: AppSpacing.md),
            const DsSectionHeader(title: 'Capture'),
            Center(
              child: DsCaptureButton(
                onPressed: () {},
                semanticLabel: 'Capture',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const DsSectionHeader(title: 'Chips and segmented'),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                const DsStatChip(icon: Icons.photo_library, label: '42 images'),
                DsStatChip(
                  icon: Icons.timer_outlined,
                  label: '≈ 3s',
                  accent: AppPalette.of(context).captureAccent,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            DsSegmented<String>(
              segments: const [('a', 'One'), ('b', 'Two'), ('c', 'Three')],
              selected: _segment,
              onChanged: (value) => setState(() => _segment = value),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text('Chip $i'),
                    selected: _chip == i,
                    onSelected: (_) => setState(() => _chip = i),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const DsSectionHeader(title: 'Sliders'),
            Slider(
              value: _slider,
              min: 0,
              max: 100,
              divisions: 100,
              label: '${_slider.round()}%',
              onChanged: (value) => setState(() => _slider = value),
            ),
            DsRangeSlider(
              values: _range,
              min: 0,
              max: 100,
              startLabel: '${_range.start.round()}s',
              endLabel: '${_range.end.round()}s',
              onChanged: (value) => setState(() => _range = value),
            ),
            SwitchListTile(
              title: const Text('Switch'),
              value: _switch,
              onChanged: (value) => setState(() => _switch = value),
            ),
            const SizedBox(height: AppSpacing.md),
            const DsSectionHeader(title: 'Tiles and progress'),
            DsSettingsTile(
              icon: Icons.settings_outlined,
              title: 'Settings tile',
              subtitle: 'Subtitle explaining the setting',
              trailing: const Icon(Icons.chevron_right),
              onTap: () {},
            ),
            const SizedBox(height: AppSpacing.md),
            Center(child: DsProgressRing(value: 0.42, centerLabel: '42%')),
            const SizedBox(height: AppSpacing.md),
            const Row(
              children: [
                Expanded(child: DsSkeleton(height: 84, radius: 12)),
                SizedBox(width: AppSpacing.sm),
                Expanded(child: DsSkeleton(height: 84, radius: 12)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            DsEmptyState(
              icon: Icons.photo_outlined,
              title: 'Empty state',
              body: 'Friendly copy goes here.',
              action: DsSecondaryButton(label: 'Action', onPressed: () {}),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 120,
              child: DsImageTile(file: File('/nonexistent/frame.jpg')),
            ),
            const SizedBox(height: AppSpacing.md),
            Builder(
              builder: (context) => Text(
                'Localized sample: ${context.l10n.selectVideo}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
