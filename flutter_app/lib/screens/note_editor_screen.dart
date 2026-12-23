import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/notes.dart';
import '../state/app_state.dart';
import '../theme/palette.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';
import '../ui/pressable.dart';

/// Edita uma nota. Salva sozinho enquanto a pessoa escreve, ao sair da tela e ao sair do app.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({super.key, required this.note, required this.onClose});

  final Note note;
  final VoidCallback onClose;

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late Note _draft = widget.note;
  late final _title = TextEditingController(text: _draft.title);
  late final _body = TextEditingController(text: _draft.body);
  late final AppLifecycleListener _lifecycle;
  late AppState _state;
  Timer? _pending;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _saveNow);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppScope.of(context);
  }

  @override
  void dispose() {
    // Avisar as outras telas no meio da desmontagem não é permitido: salva logo em seguida.
    if (_pending != null) scheduleMicrotask(_saveNow);
    _lifecycle.dispose();
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _change(Note note) {
    setState(() => _draft = note.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch));
    _pending?.cancel();
    _pending = Timer(const Duration(milliseconds: 500), _saveNow);
  }

  void _saveNow() {
    if (_pending == null) return;
    _pending!.cancel();
    _pending = null;
    _state.saveNote(_draft);
  }

  void _delete() {
    _pending?.cancel();
    _pending = null;
    _state.deleteNote(widget.note.id);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ChoiceChips(
        label: 'Tipo de nota',
        options: [for (final k in NoteKind.values) (k, '${k.emoji} ${k.label}')],
        value: _draft.kind,
        onChanged: (k) => _change(_draft.copyWith(kind: k)),
      ),
      Semantics(
        label: 'Título da nota',
        child: TextField(
          controller: _title,
          autofocus: widget.note.isEmpty,
          maxLength: maxNoteTitle,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          onChanged: (t) => _change(_draft.copyWith(title: t)),
          style: AppText.heavy.copyWith(fontSize: 20.8),
          decoration: paperInput(hint: 'Título').copyWith(hintStyle: AppText.heavy.copyWith(fontSize: 20.8, color: Palette.textMuted)),
        ),
      ),
      const SizedBox(height: 10),
      Semantics(
        label: 'Texto da nota',
        child: TextField(
          controller: _body,
          maxLength: maxNoteBody,
          minLines: 12,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (t) => _change(_draft.copyWith(body: t)),
          style: AppText.body.copyWith(height: 1.45),
          decoration: paperInput(
            hint: 'Escreva aqui: o que plantar, quem presentear, metas da estação…',
            padding: const EdgeInsets.all(12),
          ).copyWith(hintStyle: AppText.muted.copyWith(height: 1.45), hintMaxLines: 4),
        ),
      ),
      const SizedBox(height: 10),
      CheckLine(
        'Fixar no topo',
        value: _draft.pinned,
        onChanged: (v) => _change(_draft.copyWith(pinned: v)),
      ),
      CheckLine(
        'Concluída',
        value: _draft.done,
        onChanged: (v) => _change(_draft.copyWith(done: v)),
      ),
      if (_confirming)
        Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Apagar esta nota?', style: AppText.body),
                AppButton('Apagar', kind: AppButtonKind.danger, padding: 16, onTap: _delete),
                AppButton('Cancelar', kind: AppButtonKind.secondary, padding: 16, onTap: () => setState(() => _confirming = false)),
              ],
            ),
          ),
        )
      else
        Align(
          alignment: Alignment.centerLeft,
          child: Pressable(
            onTap: () => setState(() => _confirming = true),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Text(
                'Apagar nota',
                style: AppText.link.copyWith(color: Palette.danger, decorationColor: Palette.danger),
              ),
            ),
          ),
        ),
    ],
  );
}
