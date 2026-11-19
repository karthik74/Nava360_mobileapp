import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/download_saver.dart';
import '../../core/pro_ui.dart';
import '../../core/theme.dart';
import '../tasks/form_renderer.dart' show absoluteFileUrl;
import 'training_team_models.dart';

export '../tasks/form_renderer.dart' show absoluteFileUrl;

final _df = DateFormat('d MMM yyyy');
final _dtf = DateFormat('d MMM yyyy, h:mm a');

String ttDate(DateTime? d) => d == null ? '—' : _df.format(d.toLocal());
String ttDateTime(DateTime? d) => d == null ? '—' : _dtf.format(d.toLocal());

String ttPercent(double? p) {
  if (p == null) return '—';
  return p == p.roundToDouble() ? '${p.toInt()}%' : '${p.toStringAsFixed(1)}%';
}

IconData ttKindIcon(String kind) {
  switch (kind) {
    case 'VIDEO':
      return Icons.play_circle_rounded;
    case 'PDF':
      return Icons.picture_as_pdf_rounded;
    case 'IMAGE':
      return Icons.image_rounded;
    default:
      return Icons.insert_drive_file_rounded;
  }
}

Color ttKindColor(String kind) {
  switch (kind) {
    case 'VIDEO':
      return AppColors.primary;
    case 'PDF':
      return AppColors.danger;
    case 'IMAGE':
      return AppColors.pink;
    default:
      return AppColors.accent;
  }
}

Widget ttStatusPill(TtContentCard c) {
  if (c.isCompleted) {
    if (c.hasQuiz && c.quizPassed == false) return ProPill.warn('Quiz pending');
    return ProPill.ok(c.isVideo ? 'Watched' : 'Completed');
  }
  if (c.isStarted) return ProPill.info('In progress');
  return ProPill.neutral('New');
}

/// One Knowledge Hub item in a list group.
class TtContentRow extends StatelessWidget {
  const TtContentRow({super.key, required this.card, required this.onTap});
  final TtContentCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = [
      if (card.subcategory != null) card.subcategory!,
      if (card.language != null) card.language!,
      if (card.hasQuiz) '${card.questionCount} quiz ${card.questionCount == 1 ? 'question' : 'questions'}',
    ].join(' · ');
    return ProListRow(
      leading: ProIconWell(icon: ttKindIcon(card.kind), color: ttKindColor(card.kind)),
      title: card.title,
      titleMaxLines: 2,
      subtitle: meta.isEmpty ? (card.description ?? _kindLabel(card.kind)) : meta,
      pill: ttStatusPill(card),
      onTap: onTap,
    );
  }

  static String _kindLabel(String k) =>
      k.isEmpty ? k : k[0] + k.substring(1).toLowerCase();
}

/// Bordered answer option with a letter badge (single choice).
class TtOptionTile extends StatelessWidget {
  const TtOptionTile({
    super.key,
    required this.index,
    required this.label,
    required this.selected,
    this.onTap,
    this.tone,
  });
  final int index;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  /// Review colouring: true = correct answer, false = wrong pick, null = none.
  final bool? tone;

  static const _letters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';

  @override
  Widget build(BuildContext context) {
    final primary = AppColors.primary;
    final Color edge = tone == true
        ? AppColors.success
        : tone == false
            ? AppColors.danger
            : selected
                ? primary
                : const Color(0xFFDBE3E5);
    final Color fill = tone == true
        ? AppColors.successTint
        : tone == false
            ? AppColors.dangerTint
            : selected
                ? const Color(0xFFF2F8F9)
                : AppColors.surface;
    final badge = tone == true
        ? AppColors.success
        : tone == false
            ? AppColors.danger
            : selected
                ? primary
                : AppColors.neutralTint;
    final onBadge = (tone != null || selected) ? Colors.white : const Color(0xFF43585D);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: edge, width: selected || tone != null ? 1.5 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(11, 10, 14, 10),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: badge, borderRadius: BorderRadius.circular(9)),
                    child: Text(
                      index < _letters.length ? _letters[index] : '${index + 1}',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: onBadge),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.4,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (tone == true)
                    const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20)
                  else if (tone == false)
                    const Icon(Icons.cancel_rounded, color: AppColors.danger, size: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A numbered question with its options, for quizzes and tests.
class TtQuestionCard extends StatelessWidget {
  const TtQuestionCard({
    super.key,
    required this.number,
    required this.total,
    required this.question,
    required this.selected,
    required this.onSelect,
  });
  final int number;
  final int total;
  final TtQuestion question;
  final int? selected;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Question $number of $total',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            question.question,
            style: const TextStyle(
              fontSize: 16.5,
              height: 1.4,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 12),
          for (final (i, o) in question.options.indexed)
            TtOptionTile(
              index: i,
              label: o,
              selected: selected == i,
              onTap: onSelect == null ? null : () => onSelect!(i),
            ),
        ],
      ),
    );
  }
}

/// Big score summary for a quiz or test result.
class TtResultCard extends StatelessWidget {
  const TtResultCard({
    super.key,
    required this.passed,
    required this.headline,
    this.lines = const [],
  });
  final bool passed;
  final String headline;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      child: Column(
        children: [
          ProIconWell(
            icon: passed ? Icons.emoji_events_rounded : Icons.replay_rounded,
            color: passed ? AppColors.success : AppColors.warning,
            size: 64,
          ),
          const SizedBox(height: 14),
          passed ? ProPill.ok('Passed') : ProPill.warn('Not passed'),
          const SizedBox(height: 12),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: AppColors.ink,
            ),
          ),
          for (final l in lines) ...[
            const SizedBox(height: 6),
            Text(l,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.inkSoft)),
          ],
        ],
      ),
    );
  }
}

String ttSafeFileName(String s) {
  final cleaned = s
      .trim()
      .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return cleaned.isEmpty ? 'certificate' : cleaned;
}

/// Downloads a certificate PDF and saves it to Downloads / Files (or shares it).
Future<void> ttHandleCertificate(
  BuildContext context, {
  required String title,
  required Future<Uint8List> Function() fetch,
  bool share = false,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  messenger.showSnackBar(const SnackBar(
    content: Text('Preparing certificate…'),
    duration: Duration(seconds: 2),
  ));
  try {
    final bytes = await fetch();
    final fileName = 'Certificate_${ttSafeFileName(title)}.pdf';
    if (share) {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);
      messenger.hideCurrentSnackBar();
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'Certificate — $title',
      );
      return;
    }
    final saved = await DownloadSaver.savePdf(fileName, bytes);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Saved to ${saved.locationLabel}'),
        duration: const Duration(seconds: 5),
        action: saved.canOpen ? SnackBarAction(label: 'OPEN', onPressed: saved.open) : null,
      ));
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        backgroundColor: AppColors.danger,
        content: Text('Certificate download failed: $e'),
      ));
  }
}

/// Network image for a signed FileRef url.
Widget ttNetworkImage(TtFileRef f, {BoxFit fit = BoxFit.cover, double? height}) {
  return Image.network(
    absoluteFileUrl(f.url),
    fit: fit,
    height: height,
    errorBuilder: (_, __, ___) => Container(
      height: height ?? 120,
      color: AppColors.surfaceAlt,
      alignment: Alignment.center,
      child: const Icon(Icons.broken_image_outlined, color: AppColors.faint),
    ),
    loadingBuilder: (_, child, progress) => progress == null
        ? child
        : Container(
            height: height ?? 120,
            color: AppColors.surfaceAlt,
            alignment: Alignment.center,
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
  );
}
