// ─────────────────────────────────────────────────────────────────────────────
//  GPS photo stamp — burns a location / time band under camera photos.
//
//  Two layers:
//    • A pure renderer ([renderPhotoStamp], [composeStampMap]) — photo bytes +
//      a plain [PhotoStampData] in, JPEG bytes out. No plugins, no network;
//      text is laid out with dart:ui in the app's Geist font and the heavy
//      JPEG decode / compose / encode runs in a background isolate with the
//      `image` package. Unit-tested in test/photo_stamp_test.dart.
//    • A capture wrapper ([captureStampedPhoto]) — opens the camera through
//      image_picker exactly like the screens did, reads GPS, reverse-geocodes,
//      fetches a few OpenStreetMap tiles, renders, and returns the stamped file
//      plus the fix it used.
//
//  The band is ADDED BELOW the photo (the output image is taller) so it never
//  covers a pixel of a document / cheque / receipt. Stamping never loses or
//  blocks a photo: any failure returns the original, unstamped file.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Raster tile source for the map thumbnail. Single place to repoint it at a
/// caching proxy later. Same host the in-app maps use (flutter_map screens).
const String kStampTileUrlTemplate =
    'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Identifies the app to the tile server (OSM tile policy requires a real,
/// app-specific User-Agent). Matches `userAgentPackageName` of the map screens.
const String kStampTileUserAgent = 'Nava360 (com.nava360.app)';

/// Zoom of the thumbnail (~600 m across at 16 in South India).
const int kStampMapZoom = 16;

/// Source-pixel span of the thumbnail window (one tile's worth, so at most
/// 2×2 tiles are fetched).
const int kStampMapSpan = 256;

// Time limits. The fix is started when the camera opens; once the photo is
// back we wait at most [_kFixGrace] more for it.
const Duration _kFixGrace = Duration(seconds: 5);
const Duration _kLastKnownWait = Duration(seconds: 2);
const Duration _kGeocodeTimeout = Duration(seconds: 4);
const Duration _kTileTimeout = Duration(seconds: 4);
const Duration _kRenderTimeout = Duration(seconds: 30);

// Band palette — the app's ink / brand teal (see core/theme.dart). Constants
// rather than AppColors.primary so the renderer stays pure and repeatable.
const Color _kBandBg = Color(0xFF1D1B38); // AppColors.ink
const Color _kAccent = Color(0xFF00748C); // default brand teal
const Color _kAccentSoft = Color(0xFF3FB0C9);
const String _kFont = 'Geist';

// ─────────────────────────────────────────────────────────────────────────────
//  Data
// ─────────────────────────────────────────────────────────────────────────────

/// Everything drawn in the band. All location fields are optional.
@immutable
class PhotoStampData {
  const PhotoStampData({
    required this.capturedAt,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.placeTitle,
    this.addressLine,
    this.mapImage,
  });

  final DateTime capturedAt;
  final double? latitude;
  final double? longitude;

  /// Horizontal accuracy in metres, if known.
  final double? accuracy;

  /// Short place name, e.g. "Bengaluru, Karnataka, India".
  final String? placeTitle;

  /// Fuller address line.
  final String? addressLine;

  /// Square map image (PNG/JPEG) with the coordinate at its exact centre —
  /// see [composeStampMap]. Null → band is laid out without a thumbnail.
  final Uint8List? mapImage;

  bool get hasFix => latitude != null && longitude != null;
}

/// `Lat 12.971599° Long 77.594566°`
String formatStampCoords(double lat, double lng) =>
    'Lat ${lat.toStringAsFixed(6)}° Long ${lng.toStringAsFixed(6)}°';

/// `30/11/2026 02:15 PM GMT +05:30` — device local time with its GMT offset.
String formatStampTime(DateTime t) {
  final local = t.toLocal();
  final off = local.timeZoneOffset;
  final sign = off.isNegative ? '-' : '+';
  final mins = off.inMinutes.abs();
  final hh = (mins ~/ 60).toString().padLeft(2, '0');
  final mm = (mins % 60).toString().padLeft(2, '0');
  return '${DateFormat('dd/MM/yyyy hh:mm a', 'en_US').format(local)} GMT $sign$hh:$mm';
}

// ─────────────────────────────────────────────────────────────────────────────
//  Pure renderer
// ─────────────────────────────────────────────────────────────────────────────

/// Returns [photo] (any format the `image` package decodes, normally JPEG)
/// with the stamp band appended below it, as JPEG bytes at [quality].
///
/// Orientation: the `image` package's JPEG decoder applies the EXIF
/// orientation while decoding and clears the tag, so the photo is composed
/// upright and the band always ends up at the visual bottom. Non-JPEG input
/// goes through [img.bakeOrientation] for the same effect.
Future<Uint8List> renderPhotoStamp(
  Uint8List photo,
  PhotoStampData data, {
  int quality = 85,
}) async {
  final size = await _orientedSize(photo);
  final band = await _drawBand(size.width, data);
  final q = quality.clamp(1, 100);
  return Isolate.run(
      () => _composeJpeg(photo, band.rgba, band.width, band.height, q));
}

/// Upright (EXIF-applied) pixel size, read from the JPEG header when possible
/// so the full decode happens only once, off the UI thread.
Future<({int width, int height})> _orientedSize(Uint8List photo) async {
  try {
    final info = img.JpegDecoder().startDecode(photo);
    if (info != null && info.width > 0 && info.height > 0) {
      final o = img.decodeJpgExif(photo)?.imageIfd.orientation ?? 1;
      final swap = o >= 5 && o <= 8;
      return (
        width: swap ? info.height : info.width,
        height: swap ? info.width : info.height,
      );
    }
  } catch (_) {/* not a JPEG — fall through */}
  final dims = await Isolate.run(() {
    final d = img.decodeImage(photo);
    if (d == null) throw const FormatException('Unsupported image');
    final u = img.bakeOrientation(d);
    return [u.width, u.height];
  });
  return (width: dims[0], height: dims[1]);
}

/// Isolate body: decode, stack photo + band, encode.
Uint8List _composeJpeg(
    Uint8List photo, Uint8List bandRgba, int bw, int bh, int quality) {
  final decoded = img.decodeImage(photo);
  if (decoded == null) throw const FormatException('Unsupported image');
  final src = img.bakeOrientation(decoded); // no-op for JPEG (already upright)
  if (src.width != bw) {
    throw StateError('Band width ${bw}px ≠ photo width ${src.width}px');
  }
  final out = img.Image(width: bw, height: src.height + bh, numChannels: 3);
  final dst = out.buffer.asUint8List();
  final photoRgb = src.getBytes(order: img.ChannelOrder.rgb);
  dst.setRange(0, photoRgb.length, photoRgb);
  // Band is fully opaque: copy RGB, drop alpha.
  var o = photoRgb.length;
  for (var i = 0; i + 3 < bandRgba.length; i += 4) {
    dst[o++] = bandRgba[i];
    dst[o++] = bandRgba[i + 1];
    dst[o++] = bandRgba[i + 2];
  }
  // Keep the camera's EXIF (make, original date…) minus orientation (already
  // applied) and the embedded thumbnail (it would show the unstamped photo).
  final exif = img.ExifData.from(src.exif);
  exif.imageIfd.orientation = null;
  exif.thumbnailData = null;
  exif.directories.remove('ifd1');
  out.exif = exif;
  return img.encodeJpg(out, quality: quality, chroma: img.JpegChroma.yuv420);
}

class _Band {
  _Band(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
}

TextPainter _tp(String text, double size, FontWeight weight, Color color,
    double maxWidth,
    {int maxLines = 1, double height = 1.22}) {
  return TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: _kFont,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: size * -0.005,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
}

/// Draws the band (width = photo width) and returns it as raw RGBA.
Future<_Band> _drawBand(int width, PhotoStampData data) async {
  final w = width.toDouble();
  final u = w / 1000.0; // layout unit: sizes scale with the photo width
  final pad = 30 * u;
  final gap = 26 * u;
  final accentH = math.max(2.0, 6 * u);

  ui.Image? map;
  if (data.mapImage != null && data.hasFix) {
    try {
      final codec = await ui.instantiateImageCodec(data.mapImage!);
      map = (await codec.getNextFrame()).image;
    } catch (_) {
      map = null; // corrupt map → lay out without it
    }
  }
  final mapSize = map == null ? 0.0 : 250 * u;
  final textLeft = pad + (map == null ? 0 : mapSize + gap);
  final textW = w - textLeft - pad;

  const white = Color(0xFFFFFFFF);
  const soft = Color(0xD9FFFFFF); // 85 %
  const dim = Color(0x99FFFFFF); // 60 %

  final lines = <({TextPainter tp, double before})>[];
  void add(TextPainter tp, double before) => lines.add((tp: tp, before: before));

  final coords = data.hasFix
      ? formatStampCoords(data.latitude!, data.longitude!)
      : null;
  final acc = data.accuracy != null && data.accuracy! > 0
      ? '±${data.accuracy!.round()} m'
      : null;
  final title = !data.hasFix
      ? 'Location unavailable'
      : (_clean(data.placeTitle) ?? coords!);
  final hasPlace = data.hasFix && _clean(data.placeTitle) != null;

  add(_tp(title, 40 * u, FontWeight.w600, white, textW, maxLines: 2), 0);
  final address = _clean(data.addressLine);
  if (hasPlace && address != null) {
    add(_tp(address, 27 * u, FontWeight.w400, soft, textW, maxLines: 3),
        10 * u);
  }
  if (data.hasFix) {
    // When there is no place name the coordinates are already the title.
    final line = hasPlace
        ? [coords!, if (acc != null) acc].join('   ')
        : (acc == null ? '' : 'Accuracy $acc');
    if (line.isNotEmpty) {
      add(_tp(line, 27 * u, FontWeight.w500, hasPlace ? white : soft, textW),
          12 * u);
    }
  }
  add(_tp(formatStampTime(data.capturedAt), 27 * u, FontWeight.w500, soft,
      textW), 6 * u);
  if (!data.hasFix) {
    add(_tp('GPS fix not available when the photo was taken', 23 * u,
        FontWeight.w400, dim, textW, maxLines: 2), 8 * u);
  }

  final textH =
      lines.fold<double>(0, (h, l) => h + l.before + l.tp.height);
  final contentH = math.max(mapSize, textH);
  final height = (accentH + pad + contentH + pad).ceil();

  final rec = ui.PictureRecorder();
  final c = Canvas(rec, Rect.fromLTWH(0, 0, w, height.toDouble()));
  c.drawRect(Rect.fromLTWH(0, 0, w, height.toDouble()),
      Paint()..color = _kBandBg);
  c.drawRect(
    Rect.fromLTWH(0, 0, w, accentH),
    Paint()
      ..shader = ui.Gradient.linear(
          Offset.zero, Offset(w, 0), const [_kAccent, _kAccentSoft]),
  );
  final top = accentH + pad;

  if (map != null) {
    final r = Rect.fromLTWH(pad, top + (contentH - mapSize) / 2, mapSize, mapSize);
    final rr = RRect.fromRectAndRadius(r, Radius.circular(16 * u));
    c.save();
    c.clipRRect(rr);
    c.drawImageRect(
      map,
      Rect.fromLTWH(0, 0, map.width.toDouble(), map.height.toDouble()),
      r,
      Paint()..filterQuality = FilterQuality.high,
    );
    _drawPin(c, r.center, u);
    _drawCredit(c, r, u);
    c.restore();
    c.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, 2 * u)
        ..color = const Color(0x40FFFFFF),
    );
  }

  var y = top + (contentH - textH) / 2;
  for (final l in lines) {
    y += l.before;
    l.tp.paint(c, Offset(textLeft, y));
    y += l.tp.height;
  }

  final pic = rec.endRecording();
  final image = await pic.toImage(width, height);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  pic.dispose();
  map?.dispose();
  if (bytes == null) throw StateError('Band rasterisation failed');
  return _Band(bytes.buffer.asUint8List(), width, height);
}

/// Teardrop pin whose tip sits exactly on [tip] (the coordinate).
void _drawPin(Canvas c, Offset tip, double u) {
  final r = 19 * u;
  final cy = tip.dy - 2.4 * r;
  final head = Offset(tip.dx, cy);
  // Ground shadow.
  c.drawOval(
    Rect.fromCenter(center: tip, width: 18 * u, height: 7 * u),
    Paint()..color = const Color(0x55000000),
  );
  final path = Path()
    ..moveTo(tip.dx, tip.dy)
    ..lineTo(tip.dx - r * 0.82, cy + r * 0.58)
    ..arcTo(Rect.fromCircle(center: head, radius: r), math.pi * 0.80,
        math.pi * 1.40, false)
    ..close();
  c.drawPath(path, Paint()..color = _kAccent);
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, 3 * u)
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFFFFFFF),
  );
  c.drawCircle(head, r * 0.38, Paint()..color = const Color(0xFFFFFFFF));
}

/// "© OpenStreetMap" credit required by the tile usage policy.
void _drawCredit(Canvas c, Rect map, double u) {
  final tp = _tp('© OpenStreetMap', math.max(8.0, 13 * u), FontWeight.w500,
      const Color(0xFF333333), map.width);
  final p = 4 * u;
  final box = Rect.fromLTWH(map.right - tp.width - 2 * p,
      map.bottom - tp.height - p, tp.width + 2 * p, tp.height + p);
  c.drawRect(box, Paint()..color = const Color(0xCCFFFFFF));
  tp.paint(c, Offset(box.left + p, box.top + p / 2));
}

String? _clean(String? s) {
  final t = s?.trim();
  return (t == null || t.isEmpty) ? null : t;
}

// ─────────────────────────────────────────────────────────────────────────────
//  Map thumbnail (pure composition; fetching is in the wrapper below)
// ─────────────────────────────────────────────────────────────────────────────

/// A tile at ([x], [y]) for zoom [kStampMapZoom] — tile coordinates, before
/// any wrap-around (the URL builder wraps x).
typedef StampTileKey = ({int x, int y});

({double x, double y}) _worldPx(double lat, double lng, int zoom) {
  final n = 256.0 * (1 << zoom);
  final x = (lng + 180) / 360 * n;
  final latR = lat.clamp(-85.05112878, 85.05112878) * math.pi / 180;
  final y =
      (1 - math.log(math.tan(latR) + 1 / math.cos(latR)) / math.pi) / 2 * n;
  return (x: x, y: y);
}

/// The tiles needed for a [span]-pixel window centred on the coordinate.
List<StampTileKey> stampTilesFor(double lat, double lng,
    {int zoom = kStampMapZoom, int span = kStampMapSpan}) {
  final p = _worldPx(lat, lng, zoom);
  final left = p.x - span / 2, top = p.y - span / 2;
  final n = 1 << zoom;
  final out = <StampTileKey>[];
  for (var ty = (top / 256).floor(); ty <= ((top + span - 1) / 256).floor(); ty++) {
    if (ty < 0 || ty >= n) continue;
    for (var tx = (left / 256).floor(); tx <= ((left + span - 1) / 256).floor(); tx++) {
      out.add((x: tx, y: ty));
    }
  }
  return out;
}

String stampTileUrl(StampTileKey t, {int zoom = kStampMapZoom}) {
  final n = 1 << zoom;
  final x = ((t.x % n) + n) % n;
  return kStampTileUrlTemplate
      .replaceAll('{z}', '$zoom')
      .replaceAll('{x}', '$x')
      .replaceAll('{y}', '${t.y}');
}

/// Stitches [tiles] into a [span]×[span] PNG with the coordinate exactly at
/// its centre. Returns null if any needed tile is missing or undecodable.
Future<Uint8List?> composeStampMap(
    double lat, double lng, Map<StampTileKey, Uint8List> tiles,
    {int zoom = kStampMapZoom, int span = kStampMapSpan}) async {
  final p = _worldPx(lat, lng, zoom);
  final left = p.x - span / 2, top = p.y - span / 2;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(Rect.fromLTWH(0, 0, span.toDouble(), span.toDouble()),
      Paint()..color = const Color(0xFFF2EFE9));
  final decoded = <ui.Image>[];
  try {
    for (final k in stampTilesFor(lat, lng, zoom: zoom, span: span)) {
      final bytes = tiles[k];
      if (bytes == null) return null;
      final codec = await ui.instantiateImageCodec(bytes);
      final im = (await codec.getNextFrame()).image;
      decoded.add(im);
      c.drawImage(im, Offset(k.x * 256 - left, k.y * 256 - top), Paint());
    }
    final pic = rec.endRecording();
    final out = await pic.toImage(span, span);
    final png = await out.toByteData(format: ui.ImageByteFormat.png);
    out.dispose();
    pic.dispose();
    return png?.buffer.asUint8List();
  } catch (_) {
    return null;
  } finally {
    for (final d in decoded) {
      d.dispose();
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Capture wrapper
// ─────────────────────────────────────────────────────────────────────────────

/// What [captureStampedPhoto] hands back: the file the screen uploads (the
/// stamped JPEG, or the original if stamping was off / failed) and the GPS fix
/// that was drawn on it, so callers that also send coordinates send the same.
class StampedPhoto {
  const StampedPhoto({
    required this.file,
    required this.capturedAt,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.stamped = false,
  });

  final XFile file;
  final DateTime capturedAt;
  final double? latitude;
  final double? longitude;
  final double? accuracy;

  /// True when [file] carries the band.
  final bool stamped;

  String get path => file.path;
  String get name => file.name;
  bool get hasFix => latitude != null && longitude != null;
}

/// Drop-in for `ImagePicker().pickImage(...)` that stamps camera photos.
///
/// * [source] gallery, or [stamp] false → a plain `pickImage` with the same
///   arguments (no GPS, no stamping) — behaviour identical to before.
/// * Camera + [stamp] → the GPS fix starts before the camera opens; once the
///   photo is back we wait at most a few seconds more (last-known position as
///   fallback), reverse-geocode and fetch map tiles in parallel with short
///   limits, and render the band below the photo.
/// * Cancelled camera → null. Any stamping failure → the original file.
Future<StampedPhoto?> captureStampedPhoto({
  ImageSource source = ImageSource.camera,
  double? maxWidth,
  double? maxHeight,
  int? imageQuality,
  bool stamp = true,
  ImagePicker? picker,
}) async {
  final p = picker ?? ImagePicker();
  if (source != ImageSource.camera || !stamp) {
    final x = await p.pickImage(
      source: source,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
      imageQuality: imageQuality,
    );
    return x == null ? null : StampedPhoto(file: x, capturedAt: DateTime.now());
  }

  final fix = _FixRequest.start(); // resolves while the camera is open
  final shot = await p.pickImage(
    source: source,
    maxWidth: maxWidth,
    maxHeight: maxHeight,
    imageQuality: imageQuality,
  );
  if (shot == null) return null;
  final capturedAt = DateTime.now();

  Position? pos;
  try {
    pos = await fix.result();
    final lat = pos?.latitude, lng = pos?.longitude;
    final lookups = await Future.wait<Object?>([
      lat == null ? Future.value(null) : _reverseGeocode(lat, lng!),
      lat == null ? Future.value(null) : _fetchMap(lat, lng!),
    ]);
    final place = lookups[0] as ({String? title, String? address})?;
    final data = PhotoStampData(
      capturedAt: capturedAt,
      latitude: lat,
      longitude: lng,
      accuracy: pos?.accuracy,
      placeTitle: place?.title,
      addressLine: place?.address,
      mapImage: lookups[1] as Uint8List?,
    );
    final jpeg = await renderPhotoStamp(await shot.readAsBytes(), data,
            quality: imageQuality ?? 85)
        .timeout(_kRenderTimeout);
    final outPath = _stampedPath(shot.path);
    await File(outPath).writeAsBytes(jpeg, flush: true);
    return StampedPhoto(
      file: XFile(outPath, mimeType: 'image/jpeg'),
      capturedAt: capturedAt,
      latitude: lat,
      longitude: lng,
      accuracy: pos?.accuracy,
      stamped: true,
    );
  } catch (e, st) {
    debugPrint('[photo_stamp] stamping skipped: $e\n$st');
    return StampedPhoto(
      file: shot,
      capturedAt: capturedAt,
      latitude: pos?.latitude,
      longitude: pos?.longitude,
      accuracy: pos?.accuracy,
    );
  }
}

/// `<dir>/<name>_gps.jpg` next to the picker's own temp file.
String _stampedPath(String original) {
  final f = File(original);
  final base = f.uri.pathSegments.last;
  final dot = base.lastIndexOf('.');
  final stem = dot > 0 ? base.substring(0, dot) : base;
  final ts = DateTime.now().millisecondsSinceEpoch;
  return '${f.parent.path}${Platform.pathSeparator}${stem}_gps_$ts.jpg';
}

/// A GPS fix started early. Never throws. Does not prompt for permission —
/// the app's permission gate owns that, and a dialog racing the camera
/// launch would be worse than no stamp.
class _FixRequest {
  _FixRequest._(this._current, this._lastKnown);

  final Future<Position?> _current;
  final Future<Position?> _lastKnown;

  static _FixRequest start() {
    final allowed = _allowed();
    final current = allowed.then<Position?>((ok) async {
      if (!ok) return null;
      try {
        return await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 45),
        );
      } catch (_) {
        return null;
      }
    });
    final last = allowed.then<Position?>((ok) async {
      if (!ok) return null;
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    });
    return _FixRequest._(current, last);
  }

  static Future<bool> _allowed() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      final perm = await Geolocator.checkPermission();
      return perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse;
    } catch (_) {
      return false;
    }
  }

  /// The live fix if it lands within the grace period, else last-known.
  Future<Position?> result() async {
    final cur = await _current.timeout(_kFixGrace, onTimeout: () => null);
    if (cur != null) return cur;
    return _lastKnown.timeout(_kLastKnownWait, onTimeout: () => null);
  }
}

Future<({String? title, String? address})?> _reverseGeocode(
    double lat, double lng) async {
  try {
    final marks =
        await placemarkFromCoordinates(lat, lng).timeout(_kGeocodeTimeout);
    if (marks.isEmpty) return null;
    final p = marks.first;
    final title = _joinUnique([
      p.locality?.isNotEmpty == true ? p.locality : p.subAdministrativeArea,
      p.administrativeArea,
      p.country,
    ]);
    final region = _joinUnique([p.administrativeArea, p.postalCode], sep: ' ');
    final address = _joinUnique([
      p.name,
      p.street,
      p.subLocality,
      p.locality,
      region,
      p.country,
    ]);
    if (title == null && address == null) return null;
    return (title: title, address: address);
  } catch (_) {
    return null; // no geocoder / offline → coordinates are shown instead
  }
}

String? _joinUnique(List<String?> parts, {String sep = ', '}) {
  final seen = <String>{};
  final out = <String>[];
  for (final raw in parts) {
    final s = raw?.trim();
    if (s == null || s.isEmpty) continue;
    final key = s.toLowerCase();
    // Skip exact repeats and parts already contained in an earlier one
    // (Android often returns name == street).
    if (seen.contains(key) || out.any((o) => o.toLowerCase().contains(key))) {
      continue;
    }
    seen.add(key);
    out.add(s);
  }
  return out.isEmpty ? null : out.join(sep);
}

Future<Uint8List?> _fetchMap(double lat, double lng) async {
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 3)
    ..userAgent = kStampTileUserAgent;
  try {
    final keys = stampTilesFor(lat, lng);
    final bodies = await Future.wait(keys.map((k) async {
      final req = await client.getUrl(Uri.parse(stampTileUrl(k)));
      final res = await req.close();
      if (res.statusCode != 200) {
        await res.drain<void>();
        throw HttpException('tile ${res.statusCode}');
      }
      final b = BytesBuilder(copy: false);
      await for (final chunk in res) {
        b.add(chunk);
      }
      return b.takeBytes();
    })).timeout(_kTileTimeout);
    return await composeStampMap(
        lat, lng, {for (var i = 0; i < keys.length; i++) keys[i]: bodies[i]});
  } catch (_) {
    return null; // offline / slow → band without a thumbnail
  } finally {
    client.close(force: true);
  }
}
