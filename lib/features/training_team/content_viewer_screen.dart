import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/pro_ui.dart';
import '../../core/secure_storage.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'content_quiz_screen.dart';
import 'training_team_models.dart';
import 'training_team_providers.dart';
import 'training_team_repository.dart';
import 'training_team_ui.dart';

/// A Knowledge Hub item: video (with chapters, key points and the watch rule),
/// PDF, image or other file — then its quiz.
class ContentViewerScreen extends ConsumerWidget {
  const ContentViewerScreen({super.key, required this.contentId});
  final int contentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(ttContentDetailProvider(contentId));
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: proLightAppBar(
        context,
        title: async.valueOrNull?.card.title ?? 'Knowledge Hub',
        subtitle: async.valueOrNull?.card.subcategory ?? async.valueOrNull?.card.category,
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AppErrorPanel(
              message: e.toString(),
              onRetry: () => ref.invalidate(ttContentDetailProvider(contentId)),
            ),
          ],
        ),
        data: (d) => _ContentBody(detail: d),
      ),
    );
  }
}

class _ContentBody extends ConsumerStatefulWidget {
  const _ContentBody({required this.detail});
  final TtContentDetail detail;

  @override
  ConsumerState<_ContentBody> createState() => _ContentBodyState();
}

class _ContentBodyState extends ConsumerState<_ContentBody> {
  late TtContentCard _card = widget.detail.card;
  bool _sending = false;
  final GlobalKey<_VideoPanelState> _videoKey = GlobalKey();

  TtContentDetail get d => widget.detail;
  bool get _quizUnlocked => !_card.isVideo || _card.isCompleted;
  bool get _hasQuiz => d.questions.isNotEmpty;

  @override
  void initState() {
    super.initState();
    // Opening a PDF / image / file is what counts as "seen" for non-videos;
    // the PDF panel reports once it has the file, the others report here.
    if (_card.kind == 'IMAGE') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _mark('COMPLETED'));
    }
  }

  Future<void> _mark(String status) async {
    if (status == 'STARTED' && _card.status != 'NEW') return;
    if (status == 'COMPLETED' && _card.isCompleted) return;
    if (_sending && status == 'STARTED') return;
    _sending = true;
    try {
      final updated =
          await ref.read(trainingTeamRepositoryProvider).progress(_card.id, status);
      if (!mounted) return;
      setState(() => _card = updated.id == 0 ? _card.copyWith(status: status) : updated);
      invalidateTrainingTeamProgress(ref);
      if (status == 'COMPLETED' && _card.isVideo && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(_hasQuiz
              ? 'Video watched to the end. The quiz is now unlocked.'
              : 'Video watched to the end.'),
        ));
      }
    } catch (e) {
      if (!mounted) return;
      // Keep the local state so the learner can carry on; tell them it failed.
      if (status == 'COMPLETED') setState(() => _card = _card.copyWith(status: status));
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your progress: $e')));
    } finally {
      _sending = false;
    }
  }

  Future<void> _openQuiz() async {
    _videoKey.currentState?.pause();
    final result = await Navigator.of(context).push<TtQuizResult>(MaterialPageRoute(
      builder: (_) => ContentQuizScreen(card: _card, questions: d.questions),
    ));
    if (result != null && mounted) {
      setState(() => _card = _card.copyWith(quizPassed: _card.quizPassed == true || result.passed));
      invalidateTrainingTeamProgress(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    final file = _card.file;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        if (file == null)
          const ProNote('This item has no file attached.', tone: ProNoteTone.warn)
        else
          switch (_card.kind) {
            'VIDEO' => _VideoPanel(
                key: _videoKey,
                url: file.url,
                alreadyWatched: _card.isCompleted,
                chapters: d.chapters,
                onStarted: () => _mark('STARTED'),
                onCompleted: () => _mark('COMPLETED'),
              ),
            'PDF' => _PdfPanel(file: file, onOpened: () => _mark('COMPLETED')),
            'IMAGE' => ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.lg),
                child: InteractiveViewer(maxScale: 5, child: ttNetworkImage(file, fit: BoxFit.contain)),
              ),
            _ => _FilePanel(file: file, onOpened: () => _mark('COMPLETED')),
          },
        const SizedBox(height: 14),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(_card.title,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  ),
                  const SizedBox(width: 8),
                  ttStatusPill(_card),
                ],
              ),
              if (_card.language != null) ...[
                const SizedBox(height: 4),
                Text(_card.language!, style: AppText.caption),
              ],
              if ((_card.description ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(_card.description!,
                    style: const TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.inkSoft)),
              ],
            ],
          ),
        ),
        if (d.chapters.isNotEmpty && _card.isVideo) ...[
          const SizedBox(height: 14),
          const ProSectionHeader(title: 'Chapters', small: true),
          const SizedBox(height: 8),
          ProListGroup(children: [
            for (final c in d.chapters)
              ProListRow(
                dense: true,
                leading: ProPill.neutral(_clock(Duration(seconds: c.at))),
                title: c.title,
                chevron: false,
                trailing: const Icon(Icons.play_arrow_rounded, color: AppColors.faint),
                onTap: () => _videoKey.currentState?.seekTo(Duration(seconds: c.at)),
              ),
          ]),
        ],
        if (d.keyPoints.isNotEmpty) ...[
          const SizedBox(height: 14),
          const ProSectionHeader(title: 'Key points', small: true),
          const SizedBox(height: 8),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final k in d.keyPoints)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Icon(Icons.check_circle_rounded, size: 16, color: AppColors.primary),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(k,
                              style: const TextStyle(
                                  fontSize: 14.5, height: 1.4, color: AppColors.inkSoft)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (_hasQuiz) ...[
          const SizedBox(height: 14),
          const ProSectionHeader(title: 'Quiz', small: true),
          const SizedBox(height: 8),
          if (!_quizUnlocked)
            const ProNote(
              'Watch the video to the end to unlock the quiz.',
              tone: ProNoteTone.info,
              icon: Icons.lock_rounded,
            )
          else ...[
            if (_card.quizPassed == true)
              const ProNote('You passed this quiz.', tone: ProNoteTone.ok, icon: Icons.verified_rounded)
            else if (_card.quizPassed == false)
              const ProNote('Not passed yet — you need 75% to pass. Try again.',
                  tone: ProNoteTone.warn),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _openQuiz,
              icon: const Icon(Icons.quiz_rounded, size: 18),
              label: Text(_card.quizPassed == null
                  ? 'Take quiz · ${d.questions.length} questions'
                  : 'Retake quiz'),
            ),
          ],
        ],
        if (_card.isVideo && _card.isCompleted) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => ttHandleCertificate(
              context,
              title: _card.title,
              fetch: () =>
                  ref.read(trainingTeamRepositoryProvider).contentCertificatePdf(_card.id),
            ),
            icon: const Icon(Icons.card_membership_rounded, size: 18),
            label: const Text('Download certificate'),
          ),
        ],
      ],
    );
  }
}

String _clock(Duration d) {
  final s = d.inSeconds.clamp(0, 1 << 30);
  final h = s ~/ 3600;
  final m = (s % 3600) ~/ 60;
  final sec = (s % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$sec' : '$m:$sec';
}

// ───────────────────────────── video ─────────────────────────────

class _VideoPanel extends StatefulWidget {
  const _VideoPanel({
    super.key,
    required this.url,
    required this.alreadyWatched,
    required this.chapters,
    required this.onStarted,
    required this.onCompleted,
  });
  final String url;
  final bool alreadyWatched;
  final List<TtChapter> chapters;
  final VoidCallback onStarted;
  final VoidCallback onCompleted;

  @override
  State<_VideoPanel> createState() => _VideoPanelState();
}

class _VideoPanelState extends State<_VideoPanel> {
  VideoPlayerController? _c;
  bool _failed = false;
  late final TtWatchTracker _t = TtWatchTracker(alreadyWatched: widget.alreadyWatched);
  bool _startedSent = false;
  bool _wasCompleted = false;
  bool _warned = false;
  String? _status;
  double? _drag;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final token = await SecureStorage.readToken();
    final c = VideoPlayerController.networkUrl(
      Uri.parse(absoluteFileUrl(widget.url)),
      httpHeaders: {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    try {
      await c.initialize();
    } catch (_) {
      await c.dispose();
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (!mounted) {
      await c.dispose();
      return;
    }
    c.addListener(_tick);
    setState(() => _c = c);
  }

  void _tick() {
    final c = _c;
    if (c == null || !mounted) return;
    final v = c.value;
    _t.observe(v.position, v.duration, playing: v.isPlaying);
    if (v.isPlaying && !_startedSent) {
      _startedSent = true;
      widget.onStarted();
    }
    final completed = v.isCompleted;
    if (completed && !_wasCompleted) {
      if (_t.isRealEnd()) {
        if (!_t.alreadyWatched) {
          _t.alreadyWatched = true;
          _status = 'You have watched this video to the end.';
          widget.onCompleted();
        }
      } else {
        _status = 'The video did not play through. Tap play to try again.';
      }
    }
    _wasCompleted = completed;
    setState(() {});
  }

  void pause() => _c?.pause();

  void _warnSkip() {
    if (_warned) return;
    _warned = true;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('You can skip ahead after watching the whole video once.'),
    ));
  }

  Future<void> seekTo(Duration target) async {
    final c = _c;
    if (c == null) return;
    final to = _t.clampSeek(target, c.value.position);
    if (to < target) _warnSkip();
    await c.seekTo(to);
    if (!c.value.isPlaying) await c.play();
  }

  void _toggle() {
    final c = _c;
    if (c == null) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      if (c.value.isCompleted || c.value.position >= c.value.duration) {
        c.seekTo(Duration.zero);
      }
      _status = null;
      c.play();
    }
  }

  @override
  void dispose() {
    _c?.removeListener(_tick);
    _c?.pause();
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const ProNote('This video could not be played on this device. Check your connection and try again.',
          tone: ProNoteTone.bad, icon: Icons.videocam_off_outlined);
    }
    final c = _c;
    if (c == null || !c.value.isInitialized) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }
    final v = c.value;
    final total = v.duration;
    final pos = v.position > total ? total : v.position;
    final maxMs = total.inMilliseconds.toDouble().clamp(1, double.infinity).toDouble();
    final watchedMs = (_t.freeSeek ? total : _t.furthest).inMilliseconds.toDouble().clamp(0, maxMs).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: ColoredBox(
            color: Colors.black,
            child: AspectRatio(
              aspectRatio: v.aspectRatio == 0 ? 16 / 9 : v.aspectRatio,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  VideoPlayer(c),
                  if (v.isBuffering) const CircularProgressIndicator(color: Colors.white),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggle,
                    child: AnimatedOpacity(
                      opacity: v.isPlaying ? 0 : 1,
                      duration: const Duration(milliseconds: 200),
                      child: const SizedBox.expand(
                        child: Center(
                          child: Icon(Icons.play_circle_fill_rounded, size: 64, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            secondaryActiveTrackColor: AppColors.primary.withValues(alpha: 0.3),
          ),
          child: Slider(
            min: 0,
            max: maxMs,
            value: (_drag ?? pos.inMilliseconds.toDouble()).clamp(0, maxMs).toDouble(),
            secondaryTrackValue: watchedMs,
            onChanged: (x) => setState(() => _drag = x),
            onChangeEnd: (x) {
              setState(() => _drag = null);
              seekTo(Duration(milliseconds: x.round()));
            },
          ),
        ),
        Row(
          children: [
            IconButton(
              tooltip: 'Back 10 seconds',
              icon: const Icon(Icons.replay_10_rounded),
              onPressed: () => seekTo(pos - const Duration(seconds: 10)),
            ),
            IconButton(
              tooltip: v.isPlaying ? 'Pause' : 'Play',
              icon: Icon(v.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
              onPressed: _toggle,
            ),
            IconButton(
              tooltip: 'Forward 10 seconds',
              icon: const Icon(Icons.forward_10_rounded),
              onPressed: () => seekTo(pos + const Duration(seconds: 10)),
            ),
            const Spacer(),
            Text('${_clock(pos)} / ${_clock(total)}',
                style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSoft,
                    fontFeatures: [FontFeature.tabularFigures()])),
            const SizedBox(width: 10),
            Text(_t.freeSeek ? 'Watched' : '${(_t.watchedFraction * 100).round()}% watched',
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _t.freeSeek ? AppColors.success : AppColors.primary)),
            const SizedBox(width: 4),
          ],
        ),
        if (_status != null) ...[
          const SizedBox(height: 4),
          ProNote(_status!,
              tone: _t.alreadyWatched ? ProNoteTone.ok : ProNoteTone.warn),
        ] else if (!_t.freeSeek) ...[
          const SizedBox(height: 4),
          const ProNote('Watch to the end to complete this video. Skipping ahead unlocks after the first full watch.',
              icon: Icons.info_outline_rounded),
        ],
      ],
    );
  }
}

// ───────────────────────────── PDF / files ─────────────────────────────

class _PdfPanel extends ConsumerStatefulWidget {
  const _PdfPanel({required this.file, required this.onOpened});
  final TtFileRef file;
  final VoidCallback onOpened;

  @override
  ConsumerState<_PdfPanel> createState() => _PdfPanelState();
}

class _PdfPanelState extends ConsumerState<_PdfPanel> {
  String? _path;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _path = null;
    });
    try {
      final bytes = await ref.read(trainingTeamRepositoryProvider).fileBytes(widget.file.url);
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}tt_${widget.file.id}.pdf');
      await f.writeAsBytes(bytes, flush: true);
      if (!mounted) return;
      setState(() => _path = f.path);
      widget.onOpened();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.sizeOf(context).height * 0.62;
    return Container(
      height: h,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.hairline),
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(6),
      child: _error != null
          ? Center(child: AppErrorPanel(message: _error!, onRetry: _load))
          : _path == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    Expanded(
                      child: PDFView(
                        filePath: _path,
                        enableSwipe: true,
                        swipeHorizontal: false,
                        autoSpacing: true,
                        pageFling: true,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => OpenFilex.open(_path!),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: const Text('Open in another app'),
                    ),
                  ],
                ),
    );
  }
}

class _FilePanel extends ConsumerStatefulWidget {
  const _FilePanel({required this.file, required this.onOpened});
  final TtFileRef file;
  final VoidCallback onOpened;

  @override
  ConsumerState<_FilePanel> createState() => _FilePanelState();
}

class _FilePanelState extends ConsumerState<_FilePanel> {
  bool _busy = false;

  Future<void> _open() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await ref.read(trainingTeamRepositoryProvider).fileBytes(widget.file.url);
      final dir = await getTemporaryDirectory();
      final name = widget.file.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final f = File('${dir.path}${Platform.pathSeparator}${widget.file.id}_$name');
      await f.writeAsBytes(bytes, flush: true);
      widget.onOpened();
      final res = await OpenFilex.open(f.path, type: widget.file.contentType);
      if (res.type != ResultType.done) {
        messenger.showSnackBar(SnackBar(content: Text('No app could open this file: ${res.message}')));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Download failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.file.sizeBytes;
    return GlassCard(
      child: Row(
        children: [
          const ProIconWell(icon: Icons.insert_drive_file_rounded, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.file.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink)),
                if (size != null)
                  Text(_size(size), style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _busy ? null : _open,
            child: Text(_busy ? 'Opening…' : 'Open'),
          ),
        ],
      ),
    );
  }

  static String _size(int b) {
    if (b < 1024) return '$b B';
    if (b < 1024 * 1024) return '${(b / 1024).toStringAsFixed(0)} KB';
    return '${(b / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
