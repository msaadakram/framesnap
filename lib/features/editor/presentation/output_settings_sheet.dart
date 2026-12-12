import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/app_tokens.dart';
import '../../../core/util/naming.dart';
import '../../../core/widgets/ds_buttons.dart';
import '../../../core/widgets/ds_segmented.dart';
import '../../../core/widgets/ds_surfaces.dart';
import '../../../l10n/l10n.dart';
import '../../extractor/domain/frame_extractor.dart';
import '../data/editor_controller.dart';

/// Output settings bottom sheet (brief §2): format, quality, resolution,
/// naming template (with live preview), destination, rotation toggle.
Future<void> showOutputSettingsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _OutputSettingsSheet(),
  );
}

class _OutputSettingsSheet extends ConsumerStatefulWidget {
  const _OutputSettingsSheet();

  @override
  ConsumerState<_OutputSettingsSheet> createState() =>
      _OutputSettingsSheetState();
}

class _OutputSettingsSheetState extends ConsumerState<_OutputSettingsSheet> {
  late OutputFormat _format;
  late int _quality;
  late ResolutionPreset _resolution;
  late SaveDestination _destination;
  late bool _applyRotation;
  final TextEditingController _templateController = TextEditingController();
  final TextEditingController _customWidthController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final editor = ref.read(editorProvider);
    _format = editor.format;
    _quality = editor.quality;
    _resolution = editor.resolution;
    _destination = editor.destination;
    _applyRotation = editor.applyRotation;
    _templateController.text = editor.namingTemplate;
    _customWidthController.text = editor.customWidth.toString();
  }

  @override
  void dispose() {
    _templateController.dispose();
    _customWidthController.dispose();
    super.dispose();
  }

  String _previewName() {
    final editor = ref.read(editorProvider);
    return applyNameTemplate(
      _templateController.text.isEmpty
          ? '{name}_{index}_{time}'
          : _templateController.text,
      sourceBaseName: editor.sourceName,
      index: 7,
      total: 42,
      timestampMs: 62500,
      extension: _format.extension,
    );
  }

  void _apply() {
    final customWidth = int.tryParse(_customWidthController.text) ?? 1280;
    ref
        .read(editorProvider.notifier)
        .applyOutput(
          format: _format,
          quality: _quality,
          resolution: _resolution,
          customWidth: customWidth.clamp(16, 12000),
          namingTemplate: _templateController.text.trim().isEmpty
              ? '{name}_{index}_{time}'
              : _templateController.text.trim(),
          destination: _destination,
          applyRotation: _applyRotation,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final palette = AppPalette.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        children: [
          Text(
            l10n.outputSettings,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.formatLabel),
          DsSegmented<OutputFormat>(
            segments: [
              (OutputFormat.jpg, 'JPG'),
              (OutputFormat.png, 'PNG'),
              (OutputFormat.webp, 'WebP'),
            ],
            selected: _format,
            onChanged: (value) => setState(() => _format = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: '${l10n.qualityLabel} — $_quality%'),
          Slider(
            value: _quality.toDouble(),
            min: 50,
            max: 100,
            divisions: 50,
            label: '$_quality%',
            onChanged: (value) => setState(() => _quality = value.round()),
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.resolutionLabel),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final preset in ResolutionPreset.values)
                ChoiceChip(
                  label: Text(_resolutionLabel(l10n, preset)),
                  selected: _resolution == preset,
                  onSelected: (_) => setState(() => _resolution = preset),
                ),
            ],
          ),
          if (_resolution == ResolutionPreset.custom) ...[
            const SizedBox(height: AppSpacing.sm),
            TextField(
              controller: _customWidthController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.customWidth,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.namingTemplateLabel),
          TextField(
            controller: _templateController,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              hintText: '{name}_{index}_{time}',
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            _previewName(),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: palette.mutedText),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.lg),
          DsSectionHeader(title: l10n.destinationLabel),
          DsSegmented<SaveDestination>(
            segments: [
              (SaveDestination.gallery, l10n.destGallery),
              (SaveDestination.folder, l10n.destFolder),
              (SaveDestination.zip, l10n.destZip),
              (SaveDestination.share, l10n.destShare),
            ],
            selected: _destination,
            onChanged: (value) => setState(() => _destination = value),
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            title: Text(l10n.applyRotation),
            value: _applyRotation,
            onChanged: (value) => setState(() => _applyRotation = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          DsPrimaryButton(
            label: l10n.apply,
            icon: Icons.check,
            onPressed: _apply,
          ),
        ],
      ),
    );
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
