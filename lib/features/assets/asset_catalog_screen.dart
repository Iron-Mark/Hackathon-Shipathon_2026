import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

import '../../app/theme.dart';
import '../shared/widgets.dart';

enum AssetLibraryKind { models, data, audio, images, spritesheets }

extension on AssetLibraryKind {
  String get label => switch (this) {
    AssetLibraryKind.models => '3D objects',
    AssetLibraryKind.data => 'Game data',
    AssetLibraryKind.audio => 'Audio',
    AssetLibraryKind.images => 'Images',
    AssetLibraryKind.spritesheets => 'Spritesheets',
  };

  IconData get icon => switch (this) {
    AssetLibraryKind.models => Icons.view_in_ar_outlined,
    AssetLibraryKind.data => Icons.data_object,
    AssetLibraryKind.audio => Icons.graphic_eq,
    AssetLibraryKind.images => Icons.image_outlined,
    AssetLibraryKind.spritesheets => Icons.grid_on,
  };
}

class AssetLibraryItem {
  const AssetLibraryItem(this.path, this.kind);

  final String path;
  final AssetLibraryKind kind;

  String get name {
    final file = path.split('/').last;
    final stem = file.substring(0, file.lastIndexOf('.'));
    return stem
        .split(RegExp(r'[_-]'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  String get extension => path.split('.').last.toUpperCase();
}

class AssetLibrary {
  static Future<List<AssetLibraryItem>> load({AssetBundle? bundle}) async {
    final manifest = await AssetManifest.loadFromAssetBundle(
      bundle ?? rootBundle,
    );
    final items = <AssetLibraryItem>[];
    for (final path in manifest.listAssets()) {
      final kind = _kindFor(path);
      if (kind != null) items.add(AssetLibraryItem(path, kind));
    }
    items.sort((a, b) {
      final kind = a.kind.index.compareTo(b.kind.index);
      return kind == 0 ? a.path.compareTo(b.path) : kind;
    });
    return items;
  }

  static AssetLibraryKind? _kindFor(String path) {
    final lower = path.toLowerCase();
    final isImage =
        lower.endsWith('.bmp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp');
    if (lower.contains('spritesheet') ||
        lower.contains('sprite_sheet') ||
        lower.contains('atlas') ||
        lower.endsWith('.plist')) {
      return AssetLibraryKind.spritesheets;
    }
    if (lower.startsWith('assets/models/') && lower.endsWith('.glb')) {
      return AssetLibraryKind.models;
    }
    if (lower.startsWith('assets/data/') && lower.endsWith('.json')) {
      return AssetLibraryKind.data;
    }
    if (lower.startsWith('assets/audio/') && lower.endsWith('.wav')) {
      return AssetLibraryKind.audio;
    }
    if (isImage &&
        (lower.startsWith('docs/demo/img/') ||
            lower == 'docs/demo/favicon.png' ||
            lower.startsWith('web/icons/') ||
            lower == 'web/favicon.png' ||
            lower.startsWith('android/app/src/main/res/mipmap-') ||
            lower.startsWith('ios/runner/assets.xcassets/') ||
            lower.startsWith('macos/runner/assets.xcassets/'))) {
      return AssetLibraryKind.images;
    }
    return null;
  }
}

class AssetFileMetadata {
  const AssetFileMetadata({
    required this.byteSize,
    this.imageWidth,
    this.imageHeight,
    this.audioDuration,
    this.jsonSummary,
  });

  final int byteSize;
  final int? imageWidth;
  final int? imageHeight;
  final Duration? audioDuration;
  final String? jsonSummary;

  static Future<AssetFileMetadata> load(
    AssetLibraryItem asset, {
    AssetBundle? bundle,
  }) async {
    final data = await (bundle ?? rootBundle).load(asset.path);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    int? imageWidth;
    int? imageHeight;
    Duration? audioDuration;
    String? jsonSummary;

    switch (asset.kind) {
      case AssetLibraryKind.images:
        final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
        try {
          final descriptor = await ui.ImageDescriptor.encoded(buffer);
          try {
            imageWidth = descriptor.width;
            imageHeight = descriptor.height;
          } finally {
            descriptor.dispose();
          }
        } finally {
          buffer.dispose();
        }
        break;
      case AssetLibraryKind.audio:
        audioDuration = _wavDuration(bytes);
        break;
      case AssetLibraryKind.data:
        final decoded = jsonDecode(utf8.decode(bytes));
        jsonSummary = switch (decoded) {
          Map<String, dynamic> object => 'Object with ${object.length} fields',
          List<dynamic> array => 'Array with ${array.length} items',
          _ => 'JSON ${decoded.runtimeType}',
        };
        break;
      case AssetLibraryKind.models:
      case AssetLibraryKind.spritesheets:
        break;
    }

    return AssetFileMetadata(
      byteSize: bytes.length,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      audioDuration: audioDuration,
      jsonSummary: jsonSummary,
    );
  }

  static Duration _wavDuration(Uint8List bytes) {
    if (bytes.length < 12 ||
        String.fromCharCodes(bytes.sublist(0, 4)) != 'RIFF' ||
        String.fromCharCodes(bytes.sublist(8, 12)) != 'WAVE') {
      throw const FormatException('Invalid WAV header.');
    }

    final data = ByteData.sublistView(bytes);
    int? bytesPerSecond;
    int? audioBytes;
    var offset = 12;

    while (offset + 8 <= bytes.length) {
      final chunk = String.fromCharCodes(bytes.sublist(offset, offset + 4));
      final length = data.getUint32(offset + 4, Endian.little);
      final contentOffset = offset + 8;
      if (length > bytes.length - contentOffset) {
        throw const FormatException('Truncated WAV chunk.');
      }

      if (chunk == 'fmt ' && length >= 16) {
        bytesPerSecond = data.getUint32(contentOffset + 8, Endian.little);
      } else if (chunk == 'data') {
        audioBytes = length;
      }
      if (bytesPerSecond != null && audioBytes != null) break;
      offset = contentOffset + length + (length.isOdd ? 1 : 0);
    }

    if (bytesPerSecond == null || bytesPerSecond == 0 || audioBytes == null) {
      throw const FormatException('WAV duration metadata is missing.');
    }
    return Duration(
      microseconds: (audioBytes / bytesPerSecond * 1000000).round(),
    );
  }
}

class AssetCatalogScreen extends StatefulWidget {
  const AssetCatalogScreen({super.key});

  @override
  State<AssetCatalogScreen> createState() => _AssetCatalogScreenState();
}

class _AssetCatalogScreenState extends State<AssetCatalogScreen> {
  late final Future<List<AssetLibraryItem>> _assets = AssetLibrary.load();
  final TextEditingController _searchController = TextEditingController();
  AssetLibraryKind? _kind;
  String _query = '';
  String? _selectedPath;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IronScreen(
      title: 'Asset library',
      subtitle: 'Browse and preview every asset.',
      maxWidth: 1440,
      child: FutureBuilder<List<AssetLibraryItem>>(
        future: _assets,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return IronPanel(
              accent: true,
              child: Text('Asset catalog failed to load: ${snapshot.error}'),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snapshot.requireData;
          final visible = all
              .where((asset) => _kind == null || asset.kind == _kind)
              .where(
                (asset) =>
                    _query.isEmpty ||
                    asset.name.toLowerCase().contains(_query.toLowerCase()) ||
                    asset.path.toLowerCase().contains(_query.toLowerCase()),
              )
              .toList();
          AssetLibraryItem? selected;
          if (visible.isNotEmpty) {
            selected = visible.firstWhere(
              (asset) => asset.path == _selectedPath,
              orElse: () {
                if (_kind == null) {
                  for (final asset in visible) {
                    if (asset.kind == AssetLibraryKind.models) return asset;
                  }
                }
                return visible.first;
              },
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CategoryStrip(
                selected: _kind,
                totalCount: all.length,
                counts: {
                  for (final kind in AssetLibraryKind.values)
                    kind: all.where((asset) => asset.kind == kind).length,
                },
                onSelected: (kind) => setState(() {
                  _kind = kind;
                  _selectedPath = null;
                }),
              ),
              const SizedBox(height: IronSpacing.m),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 900;
                    final keyboardVisible =
                        MediaQuery.viewInsetsOf(context).bottom > 0;
                    final list = _AssetListPane(
                      assets: visible,
                      selectedPath: selected?.path,
                      kind: _kind,
                      query: _query,
                      controller: _searchController,
                      onQuery: (query) => setState(() => _query = query),
                      onClearSearch: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      onSelected: (asset) =>
                          setState(() => _selectedPath = asset.path),
                    );
                    if (keyboardVisible) return list;
                    final preview = _AssetDetailPane(
                      asset: selected,
                      emptyLabel: 'Nothing to preview.',
                    );
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(width: 320, child: list),
                          const VerticalDivider(
                            width: IronSpacing.xl,
                            color: IronColors.border,
                          ),
                          Expanded(child: preview),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        Expanded(child: list),
                        const Divider(height: IronSpacing.xl),
                        SizedBox(
                          height: (constraints.maxHeight * 0.42)
                              .clamp(170.0, 300.0)
                              .clamp(0.0, constraints.maxHeight)
                              .toDouble(),
                          child: preview,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.selected,
    required this.totalCount,
    required this.counts,
    required this.onSelected,
  });

  final AssetLibraryKind? selected;
  final int totalCount;
  final Map<AssetLibraryKind, int> counts;
  final ValueChanged<AssetLibraryKind?> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: IronSpacing.s,
    runSpacing: IronSpacing.xs,
    children: [
      ChoiceChip(
        avatar: const Icon(Icons.view_list_outlined, size: 18),
        label: Text('All assets  $totalCount'),
        selected: selected == null,
        onSelected: (_) => onSelected(null),
      ),
      for (final kind in AssetLibraryKind.values)
        ChoiceChip(
          avatar: Icon(kind.icon, size: 18),
          label: Text('${kind.label}  ${counts[kind]}'),
          selected: selected == kind,
          onSelected: (_) => onSelected(kind),
        ),
    ],
  );
}

class _AssetListPane extends StatelessWidget {
  const _AssetListPane({
    required this.assets,
    required this.selectedPath,
    required this.kind,
    required this.query,
    required this.controller,
    required this.onQuery,
    required this.onClearSearch,
    required this.onSelected,
  });

  final List<AssetLibraryItem> assets;
  final String? selectedPath;
  final AssetLibraryKind? kind;
  final String query;
  final TextEditingController controller;
  final ValueChanged<String> onQuery;
  final VoidCallback onClearSearch;
  final ValueChanged<AssetLibraryItem> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: controller,
        onChanged: onQuery,
        style: Theme.of(context).textTheme.bodyLarge,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          labelText: 'Search assets',
          hintText: 'Name or path',
          filled: true,
          fillColor: IronColors.surfaceRaised,
          border: InputBorder.none,
          focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: IronColors.accentBright, width: 2),
          ),
          isDense: true,
          suffixIcon: query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: onClearSearch,
                  icon: const Icon(Icons.close),
                ),
        ),
      ),
      if (query.isNotEmpty && assets.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(
            top: IronSpacing.xs,
            bottom: IronSpacing.s,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${assets.length} ${assets.length == 1 ? 'match' : 'matches'}',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
            ),
          ),
        )
      else
        const SizedBox(height: IronSpacing.s),
      Expanded(
        child: assets.isEmpty
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    query.isNotEmpty
                        ? 'No matches. Try another name or path.'
                        : kind == AssetLibraryKind.spritesheets
                        ? 'No spritesheets are bundled with this build.'
                        : kind == null
                        ? 'No assets are bundled with this build.'
                        : 'No assets in this category.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: IronColors.textMuted,
                    ),
                  ),
                  if (query.isNotEmpty) ...[
                    const SizedBox(height: IronSpacing.s),
                    TextButton(
                      onPressed: onClearSearch,
                      child: const Text('CLEAR SEARCH'),
                    ),
                  ],
                ],
              )
            : kind == AssetLibraryKind.images
            ? GridView.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 160,
                  mainAxisExtent: 142,
                  crossAxisSpacing: IronSpacing.s,
                  mainAxisSpacing: IronSpacing.s,
                ),
                itemCount: assets.length,
                itemBuilder: (context, index) {
                  final asset = assets[index];
                  return _ImageAssetTile(
                    asset: asset,
                    selected: asset.path == selectedPath,
                    onTap: () => onSelected(asset),
                  );
                },
              )
            : ListView.separated(
                itemCount: assets.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final asset = assets[index];
                  final selected = asset.path == selectedPath;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label:
                        '${asset.name}, ${asset.kind.label}, ${asset.extension} asset',
                    child: InkWell(
                      onTap: () => onSelected(asset),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: IronSpacing.m,
                          vertical: IronSpacing.s,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? IronColors.surfaceRaised
                              : Colors.transparent,
                          border: Border(
                            left: BorderSide(
                              color: selected
                                  ? IronColors.accent
                                  : Colors.transparent,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (asset.kind == AssetLibraryKind.images)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  IronRadius.small,
                                ),
                                child: ColoredBox(
                                  color: IronColors.surfaceRaised,
                                  child: Image.asset(
                                    asset.path,
                                    width: 40,
                                    height: 40,
                                    cacheWidth: 80,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(
                                              Icons.broken_image_outlined,
                                              color: IronColors.textMuted,
                                            ),
                                  ),
                                ),
                              )
                            else
                              Icon(
                                asset.kind.icon,
                                color: IronColors.textMuted,
                              ),
                            const SizedBox(width: IronSpacing.m),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    asset.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: IronColors.text,
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                        ),
                                  ),
                                  Text(
                                    asset.path,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: IronColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    ],
  );
}

class _ImageAssetTile extends StatelessWidget {
  const _ImageAssetTile({
    required this.asset,
    required this.selected,
    required this.onTap,
  });

  final AssetLibraryItem asset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '${asset.name}, image',
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(IronRadius.small),
      child: Padding(
        padding: const EdgeInsets.all(IronSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: IronColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(IronRadius.small),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(IronSpacing.xs),
                  child: Image.asset(
                    asset.path,
                    cacheWidth: 280,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.broken_image_outlined,
                      color: IronColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: IronSpacing.xs),
            Text(
              asset.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: selected ? IronColors.accentBright : IronColors.text,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

String _formatByteSize(int byteSize) {
  if (byteSize < 1024) return '$byteSize B';
  final kilobytes = byteSize / 1024;
  if (kilobytes < 1024) {
    return '${kilobytes.toStringAsFixed(kilobytes >= 100 ? 0 : 1)} KB';
  }
  final megabytes = kilobytes / 1024;
  return '${megabytes.toStringAsFixed(1)} MB';
}

String _formatDuration(Duration duration) {
  if (duration.inMinutes == 0) {
    return '${(duration.inMilliseconds / 1000).toStringAsFixed(2)} s';
  }
  final minutes = duration.inMinutes.toString().padLeft(2, '0');
  final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

class _AssetDetailPane extends StatefulWidget {
  const _AssetDetailPane({required this.asset, required this.emptyLabel});
  final AssetLibraryItem? asset;
  final String emptyLabel;

  @override
  State<_AssetDetailPane> createState() => _AssetDetailPaneState();
}

class _AssetDetailPaneState extends State<_AssetDetailPane> {
  Future<AssetFileMetadata>? _metadata;
  vm.Vector3? _modelBounds;

  @override
  void initState() {
    super.initState();
    _updateAsset(widget.asset);
  }

  @override
  void didUpdateWidget(covariant _AssetDetailPane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset?.path != widget.asset?.path) {
      _updateAsset(widget.asset);
    }
  }

  void _updateAsset(AssetLibraryItem? asset) {
    _metadata = asset == null ? null : AssetFileMetadata.load(asset);
    _modelBounds = null;
  }

  void _setModelBounds(vm.Vector3 bounds) {
    if (mounted) setState(() => _modelBounds = bounds);
  }

  Future<void> _copyPath(String path) async {
    try {
      await Clipboard.setData(ClipboardData(text: path));
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not copy asset path: ${error.message ?? 'clipboard unavailable'}',
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Asset path copied')));
  }

  @override
  Widget build(BuildContext context) {
    final selected = widget.asset;
    if (selected == null) {
      return Center(child: Text(widget.emptyLabel));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                selected.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(width: IronSpacing.m),
            Text(
              selected.extension,
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: IronColors.accentBright),
            ),
          ],
        ),
        const SizedBox(height: IronSpacing.xs),
        Row(
          children: [
            Expanded(
              child: SelectableText(
                selected.path,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
              ),
            ),
            IconButton(
              tooltip: 'Copy asset path',
              onPressed: () => _copyPath(selected.path),
              icon: const Icon(Icons.copy_outlined),
            ),
          ],
        ),
        const SizedBox(height: IronSpacing.m),
        Expanded(
          child: switch (selected.kind) {
            AssetLibraryKind.models => _ModelPreview(
              key: ValueKey(selected.path),
              asset: selected,
              onBounds: _setModelBounds,
            ),
            AssetLibraryKind.data => _JsonPreview(
              key: ValueKey(selected.path),
              asset: selected,
            ),
            AssetLibraryKind.audio => _AudioPreview(
              key: ValueKey(selected.path),
              asset: selected,
            ),
            AssetLibraryKind.images => _ImagePreview(asset: selected),
            AssetLibraryKind.spritesheets => const Center(
              child: Text('No spritesheets are bundled with this build.'),
            ),
          },
        ),
        const SizedBox(height: IronSpacing.s),
        FutureBuilder<AssetFileMetadata>(
          future: _metadata,
          builder: (context, snapshot) {
            final style = Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted);
            if (snapshot.hasError) {
              return Text(
                'Asset details failed: ${snapshot.error}',
                style: style,
              );
            }
            if (!snapshot.hasData) {
              return Text('Reading asset details...', style: style);
            }

            final metadata = snapshot.requireData;
            Widget detail(String value) => Text(value, style: style);
            return Wrap(
              spacing: IronSpacing.l,
              runSpacing: IronSpacing.xs,
              children: [
                detail('File size ${_formatByteSize(metadata.byteSize)}'),
                if (metadata.imageWidth != null && metadata.imageHeight != null)
                  detail(
                    'Dimensions ${metadata.imageWidth} x '
                    '${metadata.imageHeight} px',
                  ),
                if (metadata.audioDuration case final duration?)
                  detail('Duration ${_formatDuration(duration)}'),
                if (metadata.jsonSummary case final summary?) detail(summary),
                if (_modelBounds case final bounds?)
                  detail(
                    'Bounds ${bounds.x.toStringAsFixed(2)} x '
                    '${bounds.y.toStringAsFixed(2)} x '
                    '${bounds.z.toStringAsFixed(2)}',
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ModelPreview extends StatefulWidget {
  const _ModelPreview({super.key, required this.asset, required this.onBounds});
  final AssetLibraryItem asset;
  final ValueChanged<vm.Vector3> onBounds;

  @override
  State<_ModelPreview> createState() => _ModelPreviewState();
}

class _ModelPreviewState extends State<_ModelPreview> {
  final Scene _scene = Scene();
  Node? _turntable;
  PerspectiveCamera? _camera;
  String? _error;
  double _rotation = 0;

  @override
  void initState() {
    super.initState();
    _scene
      ..environmentIntensity = 0.8
      ..exposure = 0.9
      ..directionalLight = DirectionalLight(
        direction: vm.Vector3(-0.35, -1, 0.45),
        color: vm.Vector3(1, 0.93, 0.82),
        intensity: 2.2,
      );
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final model = await Node.fromGlbAsset(widget.asset.path);
      final bounds = model.combinedWorldBounds;
      if (bounds == null) throw StateError('Model has no renderable bounds.');
      final center = bounds.center;
      final centeredBounds = vm.Aabb3.copy(bounds)
        ..min.sub(center)
        ..max.sub(center);
      final modelOffset = Node()
        ..position = -center
        ..add(model);
      final turntable = Node(name: 'asset-turntable')..add(modelOffset);
      _scene.add(turntable);
      if (!mounted) return;
      setState(() {
        _turntable = turntable;
        _camera = PerspectiveCamera.framing(
          centeredBounds,
          direction: vm.Vector3(3, 2, 6),
          margin: 1.5,
        );
      });
      widget.onBounds(centeredBounds.max - centeredBounds.min);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  void _rotateBy(double amount) {
    final turntable = _turntable;
    if (turntable == null) return;
    _rotation += amount;
    turntable.rotation = vm.Quaternion.axisAngle(
      vm.Vector3(0, 1, 0),
      _rotation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final camera = _camera;
    final turntable = _turntable;
    if (_error case final error?) {
      return Center(
        child: Text(
          'Model preview could not load.\n$error',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: IronColors.textMuted),
        ),
      );
    }
    if (camera == null || turntable == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Semantics(
      label:
          '3D preview of ${widget.asset.name}. Drag to rotate or use the rotate buttons.',
      child: GestureDetector(
        onHorizontalDragUpdate: (details) => _rotateBy(details.delta.dx * 0.01),
        child: DecoratedBox(
          decoration: const BoxDecoration(color: IronColors.surface),
          child: Stack(
            fit: StackFit.expand,
            children: [
              SceneView(_scene, cameraBuilder: (_) => camera, pixelRatio: 1.5),
              Positioned(
                left: IronSpacing.m,
                bottom: IronSpacing.m,
                child: IgnorePointer(
                  child: Text(
                    'DRAG TO ROTATE',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
              Positioned(
                right: IronSpacing.xs,
                bottom: IronSpacing.xs,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Rotate left',
                      onPressed: () => _rotateBy(-0.4),
                      icon: const Icon(Icons.rotate_left),
                    ),
                    IconButton(
                      tooltip: 'Rotate right',
                      onPressed: () => _rotateBy(0.4),
                      icon: const Icon(Icons.rotate_right),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JsonPreview extends StatefulWidget {
  const _JsonPreview({super.key, required this.asset});
  final AssetLibraryItem asset;

  @override
  State<_JsonPreview> createState() => _JsonPreviewState();
}

class _JsonPreviewState extends State<_JsonPreview> {
  late final Future<String> _contents = rootBundle
      .loadString(widget.asset.path)
      .then(
        (raw) => const JsonEncoder.withIndent('  ').convert(jsonDecode(raw)),
      );

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _contents,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(child: Text('Data preview failed: ${snapshot.error}'));
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return DecoratedBox(
        decoration: const BoxDecoration(color: IronColors.surface),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(IronSpacing.m),
          child: SelectableText(
            snapshot.requireData,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontFamily: 'monospace',
              height: 1.45,
              color: IronColors.text,
            ),
          ),
        ),
      );
    },
  );
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.asset});
  final AssetLibraryItem asset;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(color: IronColors.surface),
    child: Stack(
      children: [
        Positioned.fill(child: _imageViewer(maxScale: 4)),
        Positioned(
          right: IronSpacing.s,
          top: IronSpacing.s,
          child: IconButton.filledTonal(
            tooltip: 'Open full-screen preview',
            onPressed: () => _openFullScreen(context),
            icon: const Icon(Icons.fullscreen),
          ),
        ),
      ],
    ),
  );

  Widget _imageViewer({required double maxScale}) => InteractiveViewer(
    minScale: 0.8,
    maxScale: maxScale,
    child: Image.asset(
      asset.path,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) =>
          Center(child: Text('Image preview failed: $error')),
    ),
  );

  Future<void> _openFullScreen(BuildContext context) => showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: IronColors.background,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: IronSpacing.l,
                vertical: IronSpacing.s,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      asset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(dialogContext).textTheme.titleLarge,
                    ),
                  ),
                  Text(
                    asset.extension,
                    style: Theme.of(dialogContext).textTheme.labelSmall
                        ?.copyWith(color: IronColors.accentBright),
                  ),
                  const SizedBox(width: IronSpacing.s),
                  IconButton(
                    tooltip: 'Close full-screen preview',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(child: _imageViewer(maxScale: 8)),
            Padding(
              padding: const EdgeInsets.all(IronSpacing.l),
              child: SelectableText(
                asset.path,
                style: Theme.of(
                  dialogContext,
                ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _AudioPreview extends StatefulWidget {
  const _AudioPreview({super.key, required this.asset});
  final AssetLibraryItem asset;

  @override
  State<_AudioPreview> createState() => _AudioPreviewState();
}

class _AudioPreviewState extends State<_AudioPreview> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSubscription;
  bool _playing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _stateSubscription = _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playing = state == PlayerState.playing);
    });
  }

  Future<void> _togglePlayback() async {
    try {
      if (_playing) {
        await _player.stop();
      } else {
        final bytes = await rootBundle.load(widget.asset.path);
        await _player.play(
          BytesSource(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
            mimeType: 'audio/wav',
          ),
        );
      }
      if (mounted) setState(() => _error = null);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: IronColors.surface,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.graphic_eq,
            size: 48,
            color: IronColors.accentBright,
            semanticLabel: 'Audio file',
          ),
          const SizedBox(height: IronSpacing.m),
          FilledButton.icon(
            onPressed: _togglePlayback,
            icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
            label: Text(_playing ? 'STOP PREVIEW' : 'PLAY PREVIEW'),
          ),
          if (_error != null) ...[
            const SizedBox(height: IronSpacing.s),
            Text(
              'Audio preview failed: $_error',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
            ),
          ],
        ],
      ),
    ),
  );
}
