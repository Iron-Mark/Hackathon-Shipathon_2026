import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/features/assets/asset_catalog_screen.dart';
import 'package:iron_ascent/features/shared/icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'asset library includes each source category and reports no sheets',
    () async {
      final assets = await AssetLibrary.load();

      expect(assets, hasLength(88));
      expect(
        assets.where((asset) => asset.kind == AssetLibraryKind.models),
        hasLength(15),
      );
      expect(
        assets.where((asset) => asset.kind == AssetLibraryKind.data),
        hasLength(11),
      );
      expect(
        assets.where((asset) => asset.kind == AssetLibraryKind.audio),
        hasLength(10),
      );
      expect(
        assets.where((asset) => asset.kind == AssetLibraryKind.images),
        hasLength(52),
      );
      expect(
        assets.where((asset) => asset.kind == AssetLibraryKind.spritesheets),
        isEmpty,
      );
    },
  );

  test('image filters separate branding from demo screenshots', () async {
    final images = (await AssetLibrary.load()).where(
      (asset) => asset.kind == AssetLibraryKind.images,
    );

    expect(
      images.where((asset) => AssetImageGroup.branding.includes(asset)),
      hasLength(36),
    );
    expect(
      images.where((asset) => AssetImageGroup.screenshots.includes(asset)),
      hasLength(16),
    );
  });

  testWidgets('defers previews until an asset is selected', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AssetCatalogScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Select an asset to preview.'), findsOneWidget);
    expect(find.text('Reading asset details...'), findsNothing);
  });

  testWidgets('renders the custom asset icon family', (tester) async {
    const kinds = [
      IronIconKind.assetGrid,
      IronIconKind.assetEquipment,
      IronIconKind.assetPerson,
      IronIconKind.assetCardio,
      IronIconKind.assetArena,
      IronIconKind.assetMarket,
      IronIconKind.assetMobility,
      IronIconKind.assetData,
      IronIconKind.assetAudio,
      IronIconKind.assetImage,
      IronIconKind.assetSpritesheet,
      IronIconKind.search,
      IronIconKind.close,
      IronIconKind.copy,
      IronIconKind.rotateLeft,
      IronIconKind.rotateRight,
      IronIconKind.fullscreen,
      IronIconKind.play,
      IronIconKind.stop,
      IronIconKind.settings,
      IronIconKind.inventory,
      IronIconKind.pause,
      IronIconKind.info,
      IronIconKind.decrease,
      IronIconKind.increase,
      IronIconKind.save,
      IronIconKind.basket,
      IronIconKind.circle,
      IronIconKind.radio,
      IronIconKind.location,
      IronIconKind.chevronDown,
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final kind in kinds)
                ExcludeSemantics(child: IronIcon(kind, size: 48)),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });

  test('reports WAV file size and duration', () async {
    final bytes = _waveFixture();
    final metadata = await AssetFileMetadata.load(
      const AssetLibraryItem('assets/audio/test.wav', AssetLibraryKind.audio),
      bundle: _MemoryAssetBundle(bytes),
    );

    expect(metadata.byteSize, bytes.length);
    expect(metadata.audioDuration, const Duration(seconds: 1));
  });

  test('reads game-data file size without parsing JSON contents', () async {
    final bytes = Uint8List.fromList('not JSON'.codeUnits);
    final metadata = await AssetFileMetadata.load(
      const AssetLibraryItem('assets/data/example.json', AssetLibraryKind.data),
      bundle: _MemoryAssetBundle(bytes),
    );

    expect(metadata.byteSize, bytes.length);
  });

  test('reads image dimensions from the bundled favicon', () async {
    final metadata = await AssetFileMetadata.load(
      const AssetLibraryItem('web/favicon.png', AssetLibraryKind.images),
    );

    expect(metadata.imageWidth, greaterThan(0));
    expect(metadata.imageHeight, greaterThan(0));
  });
}

class _MemoryAssetBundle extends CachingAssetBundle {
  _MemoryAssetBundle(Uint8List bytes) : _data = ByteData.sublistView(bytes);

  final ByteData _data;

  @override
  Future<ByteData> load(String key) async => _data;
}

Uint8List _waveFixture() {
  const sampleRate = 44100;
  const dataLength = sampleRate * 2;
  final bytes = Uint8List(44 + dataLength);
  final data = ByteData.sublistView(bytes);

  void writeTag(int offset, String tag) {
    bytes.setRange(offset, offset + tag.length, tag.codeUnits);
  }

  writeTag(0, 'RIFF');
  data.setUint32(4, bytes.length - 8, Endian.little);
  writeTag(8, 'WAVE');
  writeTag(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, sampleRate, Endian.little);
  data.setUint32(28, sampleRate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  writeTag(36, 'data');
  data.setUint32(40, dataLength, Endian.little);
  return bytes;
}
