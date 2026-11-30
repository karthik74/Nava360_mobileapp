// Drives the pure GPS photo-stamp renderer (lib/core/photo_stamp.dart) on
// generated photos and writes the results as JPEGs to look at.
//
// Output directory: --dart-define=PHOTO_STAMP_OUT=/some/dir (defaults to
// build/photo_stamp_samples). The map thumbnail uses real OpenStreetMap tiles
// for central Bengaluru, fetched once into test/fixtures/photo_stamp_tiles/
// (no network during the test).
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nava360/core/photo_stamp.dart';

const _outDir = String.fromEnvironment('PHOTO_STAMP_OUT',
    defaultValue: 'build/photo_stamp_samples');

const _lat = 12.971599, _lng = 77.594566; // central Bengaluru
final _at = DateTime(2026, 11, 30, 14, 15);

Future<void> _loadGeist() async {
  final loader = FontLoader('Geist');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final bytes = File('assets/fonts/Geist-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

/// A simple photo-like scene: sky gradient, sun, ground, a few buildings.
img.Image _scene(int w, int h) {
  final im = img.Image(width: w, height: h);
  final horizon = (h * 0.62).round();
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (y < horizon) {
        final t = y / horizon;
        im.setPixelRgb(x, y, (90 + 120 * t).round(), (150 + 80 * t).round(),
            (230 - 20 * t).round());
      } else {
        final t = (y - horizon) / (h - horizon);
        final n = ((x * 7 + y * 13) % 17) - 8; // texture
        im.setPixelRgb(x, y, (110 - 40 * t + n).round(),
            (140 - 50 * t + n).round(), (70 - 20 * t + n).round());
      }
    }
  }
  img.fillCircle(im,
      x: (w * 0.8).round(), y: (h * 0.18).round(), radius: (w * 0.06).round(),
      color: img.ColorRgb8(255, 226, 140));
  final bw = w ~/ 9;
  for (var i = 0; i < 5; i++) {
    final bh = (h * (0.18 + 0.07 * ((i * 3) % 4))).round();
    final x0 = (w * 0.08).round() + i * (bw + w ~/ 40);
    img.fillRect(im,
        x1: x0, y1: horizon - bh, x2: x0 + bw, y2: horizon,
        color: img.ColorRgb8(70 + i * 18, 72 + i * 10, 90 + i * 12));
    for (var wy = horizon - bh + 20; wy < horizon - 30; wy += 46) {
      for (var wx = x0 + 16; wx < x0 + bw - 30; wx += 40) {
        img.fillRect(im,
            x1: wx, y1: wy, x2: wx + 18, y2: wy + 24,
            color: img.ColorRgb8(240, 230, 170));
      }
    }
  }
  // A "document" corner marker so we can check the photo is untouched.
  img.fillRect(im, x1: 0, y1: 0, x2: 40, y2: 40, color: img.ColorRgb8(255, 0, 0));
  img.fillRect(im,
      x1: 0, y1: h - 40, x2: 40, y2: h - 1, color: img.ColorRgb8(0, 0, 255));
  return im;
}

Uint8List _jpeg(img.Image im, {int quality = 90}) =>
    img.encodeJpg(im, quality: quality);

Future<Uint8List?> _bengaluruMap() async {
  final tiles = <StampTileKey, Uint8List>{};
  for (final k in stampTilesFor(_lat, _lng)) {
    final f = File('test/fixtures/photo_stamp_tiles/16_${k.x}_${k.y}.png');
    if (!f.existsSync()) return null;
    tiles[k] = f.readAsBytesSync();
  }
  return composeStampMap(_lat, _lng, tiles);
}

Future<img.Image> _render(String name, Uint8List photo, PhotoStampData data,
    {int quality = 85}) async {
  final out = await renderPhotoStamp(photo, data, quality: quality);
  Directory(_outDir).createSync(recursive: true);
  File('$_outDir/$name.jpg').writeAsBytesSync(out);
  return img.decodeJpg(out)!;
}

void _expectRed(img.Image im, int x, int y) {
  final p = im.getPixel(x, y);
  expect(p.r, greaterThan(200));
  expect(p.g, lessThan(60));
  expect(p.b, lessThan(60));
}

void _expectBlue(img.Image im, int x, int y) {
  final p = im.getPixel(x, y);
  expect(p.b, greaterThan(200));
  expect(p.r, lessThan(60));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadGeist);

  test('formatting', () {
    expect(formatStampCoords(12.9715987, 77.594566),
        'Lat 12.971599° Long 77.594566°');
    final s = formatStampTime(DateTime(2026, 11, 30, 14, 15));
    expect(s, startsWith('30/11/2026 02:15 PM GMT '));
    expect(s, matches(RegExp(r'GMT [+-]\d\d:\d\d$')));
  });

  test('tile maths: 2x2 tiles around Bengaluru, URL from template', () {
    final keys = stampTilesFor(_lat, _lng);
    expect(keys, hasLength(4));
    expect(stampTileUrl(keys.first),
        'https://tile.openstreetmap.org/16/46893/30385.png');
  });

  test('1 landscape 2000px, map + full address', () async {
    final map = await _bengaluruMap();
    expect(map, isNotNull, reason: 'tile fixtures missing');
    final src = _scene(2000, 1500);
    final out = await _render(
      '1_landscape_map_address',
      _jpeg(src),
      PhotoStampData(
        capturedAt: _at,
        latitude: _lat,
        longitude: _lng,
        accuracy: 8,
        placeTitle: 'Bengaluru, Karnataka, India',
        addressLine:
            'Mahatma Gandhi Road, Shanthala Nagar, Ashok Nagar, Bengaluru, Karnataka 560001, India',
        mapImage: map,
      ),
    );
    expect(out.width, 2000);
    expect(out.height, greaterThan(1500)); // band added below, not over
    _expectRed(out, 10, 10);
    _expectBlue(out, 10, 1500 - 10); // last photo rows intact
  });

  test('2 portrait 1024px, map + very long address', () async {
    final map = await _bengaluruMap();
    final src = _scene(1024, 1365);
    final out = await _render(
      '2_portrait_map_long_address',
      _jpeg(src),
      PhotoStampData(
        capturedAt: _at,
        latitude: _lat,
        longitude: _lng,
        accuracy: 14.6,
        placeTitle:
            'Kumaraswamy Layout 2nd Stage, Bengaluru Urban, Karnataka, India',
        addressLine:
            'No. 201, 2nd Floor, Sri Lakshmi Venkateshwara Complex, 60 Feet Road, '
            'Opposite Government Higher Primary School, 5th Cross, Kumaraswamy '
            'Layout 2nd Stage, Banashankari 3rd Stage, Bengaluru Urban, '
            'Bengaluru, Karnataka 560078, India — near the bus depot and the '
            'big banyan tree next to the temple',
        mapImage: map,
      ),
      quality: 70,
    );
    expect(out.width, 1024);
    expect(out.height, greaterThan(1365));
    _expectRed(out, 10, 10);
    _expectBlue(out, 10, 1365 - 10);
  });

  test('3 no network: no map, coordinates instead of address', () async {
    final src = _scene(1600, 1200);
    final out = await _render(
      '3_no_network_coords_only',
      _jpeg(src),
      PhotoStampData(
          capturedAt: _at, latitude: _lat, longitude: _lng, accuracy: 22),
    );
    expect(out.width, 1600);
    expect(out.height, greaterThan(1200));
  });

  test('4 no GPS: time + "Location unavailable"', () async {
    final src = _scene(1024, 1365);
    final out = await _render(
        '4_no_gps', _jpeg(src), PhotoStampData(capturedAt: _at));
    expect(out.width, 1024);
    expect(out.height, greaterThan(1365));
  });

  test('5 EXIF orientation 6: band lands at the visual bottom', () async {
    // Upright scene is portrait 1024x1365; store it rotated (landscape pixels)
    // with orientation=6, as Android cameras do.
    final upright = _scene(1024, 1365);
    final stored = img.copyRotate(upright, angle: -90); // 1365x1024 pixels
    stored.exif.imageIfd.orientation = 6;
    final bytes = _jpeg(stored);
    expect(img.decodeJpgExif(bytes)?.imageIfd.orientation, 6);
    final map = await _bengaluruMap();
    final out = await _render(
      '5_exif_rotated_portrait',
      bytes,
      PhotoStampData(
        capturedAt: _at,
        latitude: _lat,
        longitude: _lng,
        accuracy: 5,
        placeTitle: 'Bengaluru, Karnataka, India',
        addressLine: 'MG Road, Ashok Nagar, Bengaluru, Karnataka 560001, India',
        mapImage: map,
      ),
    );
    expect(out.width, 1024); // upright width, not the stored 1365
    expect(out.height, greaterThan(1365));
    _expectRed(out, 10, 10); // red marker back at the top-left
    _expectBlue(out, 10, 1365 - 10);
    // Orientation tag must not survive (it would rotate the band away).
    final o = img.decodeJpgExif(File('$_outDir/5_exif_rotated_portrait.jpg')
            .readAsBytesSync())
        ?.imageIfd
        .orientation;
    expect(o == null || o == 1, isTrue);
  });

  test('corrupt map bytes: band still renders without a thumbnail', () async {
    final out = await renderPhotoStamp(
      _jpeg(_scene(800, 600)),
      PhotoStampData(
          capturedAt: _at,
          latitude: _lat,
          longitude: _lng,
          mapImage: Uint8List.fromList([1, 2, 3])),
    );
    expect(img.decodeJpg(out)!.width, 800);
  });

  test('undecodable photo throws (wrapper then keeps the original)', () async {
    await expectLater(
      renderPhotoStamp(Uint8List.fromList(List.filled(64, 7)),
          PhotoStampData(capturedAt: _at)),
      throwsA(anything),
    );
  });
}
