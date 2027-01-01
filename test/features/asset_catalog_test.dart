import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/features/assets/asset_catalog_screen.dart';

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

  test('reports WAV file size and duration', () async {
    final bytes = _waveFixture();
    final metadata = await AssetFileMetadata.load(
      const AssetLibraryItem('assets/audio/test.wav', AssetLibraryKind.audio),
      bundle: _MemoryAssetBundle(bytes),
    );

    expect(metadata.byteSize, bytes.length);
    expect(metadata.audioDuration, const Duration(seconds: 1));
  });

  test('summarizes JSON objects for the inspector', () async {
    final bytes = Uint8List.fromList(
      utf8.encode('{"name":"bench","levels":[1,2]}'),
    );
    final metadata = await AssetFileMetadata.load(
      const AssetLibraryItem('assets/data/example.json', AssetLibraryKind.data),
      bundle: _MemoryAssetBundle(bytes),
    );

    expect(metadata.byteSize, bytes.length);
    expect(metadata.jsonSummary, 'Object with 2 fields');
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
