import 'package:flutter/material.dart';

import '../../core/api_client.dart';

/// One Kannada option for the chat "ಕ" button (machine translation, no AI).
class KannadaOption {
  KannadaOption({required this.key, required this.label, this.kannada, this.error});
  final String key;
  final String label;
  final String? kannada;
  final String? error;

  factory KannadaOption.fromJson(Map<String, dynamic> j) => KannadaOption(
        key: (j['key'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        kannada: j['kannada'] as String?,
        error: j['error'] as String?,
      );
}

/// What the sender picked: sent under the English as "English\nKannada".
class KannadaPick {
  const KannadaPick({required this.forText, required this.kannada, required this.label});
  final String forText;
  final String kannada;
  final String label;
}

const kannadaMaxChars = 500;

Future<List<KannadaOption>> fetchKannadaOptions(ApiClient api, String text) {
  return api.post<List<KannadaOption>>(
    '/api/lang/kannada',
    body: {'text': text},
    parse: (d) => ((d as Map<String, dynamic>)['options'] as List)
        .map((e) => KannadaOption.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

const _hints = {
  'translate': 'Google translation',
  'alternative': 'a second translation to compare',
  'kanglish': 'for Kannada typed in English letters',
};

/// Bottom sheet with the three Kannada options. Returns the chosen one, or null.
Future<KannadaPick?> showKannadaPicker(BuildContext context, ApiClient api, String text) {
  return showModalBottomSheet<KannadaPick>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _KannadaSheet(api: api, text: text),
  );
}

class _KannadaSheet extends StatefulWidget {
  const _KannadaSheet({required this.api, required this.text});
  final ApiClient api;
  final String text;

  @override
  State<_KannadaSheet> createState() => _KannadaSheetState();
}

class _KannadaSheetState extends State<_KannadaSheet> {
  late final Future<List<KannadaOption>> _future = fetchKannadaOptions(widget.api, widget.text);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: mq.size.height * 0.8),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, mq.padding.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pick a Kannada version',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('“${widget.text}”',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Color(0xFF667781))),
            const SizedBox(height: 12),
            Flexible(
              child: FutureBuilder<List<KannadaOption>>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text("Couldn't get Kannada right now: ${snap.error}",
                          style: const TextStyle(color: Colors.red)),
                    );
                  }
                  final all = snap.data ?? const <KannadaOption>[];
                  final seen = <String>{};
                  return ListView(
                    shrinkWrap: true,
                    children: [
                      for (var i = 0; i < all.length; i++)
                        _optionTile(context, i, all[i],
                            duplicate: all[i].kannada != null && !seen.add(all[i].kannada!)),
                      const SizedBox(height: 6),
                      const Text(
                        'Machine translation. It can be wrong, so read it before sending. '
                        'The message goes as English + Kannada.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Color(0xFF667781)),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionTile(BuildContext context, int i, KannadaOption o, {required bool duplicate}) {
    final usable = o.kannada != null && !duplicate;
    final hint = _hints[o.key];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFDDE5E8)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: usable
              ? () => Navigator.of(context).pop(
                  KannadaPick(forText: widget.text, kannada: o.kannada!, label: o.label))
              : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: '${i + 1}. ${o.label.toUpperCase()}',
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF008069))),
                  if (hint != null)
                    TextSpan(
                        text: '  · $hint',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF667781))),
                ])),
                const SizedBox(height: 4),
                Text(
                  usable ? o.kannada! : (duplicate ? 'Same as above' : (o.error ?? 'Not available')),
                  style: usable
                      ? const TextStyle(fontSize: 17, height: 1.45, color: Color(0xFF111B21))
                      : const TextStyle(fontSize: 13, color: Color(0xFF8696A0)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Strip above the input bar showing the picked Kannada, with a remove button.
class KannadaComposerBar extends StatelessWidget {
  const KannadaComposerBar({super.key, required this.pick, required this.onRemove});
  final KannadaPick pick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: Color(0xFF008069),
                borderRadius: BorderRadius.horizontal(left: Radius.circular(10)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kannada · ${pick.label} · sent under your English',
                        style: const TextStyle(
                            fontSize: 11.5, fontWeight: FontWeight.w600, color: Color(0xFF008069))),
                    const SizedBox(height: 2),
                    Text(pick.kannada,
                        style: const TextStyle(fontSize: 14, color: Color(0xFF111B21))),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF8696A0)),
              tooltip: 'Remove Kannada',
              onPressed: onRemove,
            ),
          ],
        ),
      ),
    );
  }
}
