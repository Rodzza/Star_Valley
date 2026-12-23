import 'package:flutter/widgets.dart';

import '../data/notes.dart';
import '../state/app_state.dart';
import '../theme/styles.dart';
import '../ui/cards.dart';
import '../ui/components.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, required this.onNote});

  /// Abre o editor, com uma nota da lista ou uma nova.
  final ValueChanged<Note> onNote;

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  /// Nulo mostra todas.
  NoteKind? _kind;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final notes = AppScope.of(context).notes;
    final list = sortAndFilterNotes(notes, _query, _kind);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ScreenTitle('Minhas notas'),
        Paragraph('Planos, metas e lembretes da sua fazenda. Ficam salvos só neste celular.', style: AppText.muted),
        const SizedBox(height: 4),
        AppButton('+ Nova nota', onTap: () => widget.onNote(Note.create(_kind ?? NoteKind.plano))),
        const SizedBox(height: 10),
        if (notes.isEmpty)
          const Notice(
            title: 'Nenhuma nota ainda',
            text: 'Que tal anotar o plano da estação, quem você quer presentear ou a próxima meta do Centro Comunitário?',
          )
        else ...[
          SearchField(label: 'Buscar nas notas', hint: 'Buscar nas notas', onChanged: (q) => setState(() => _query = q)),
          ChoiceChips<NoteKind?>(
            label: 'Filtrar por tipo',
            options: [(null, 'Todas'), for (final k in NoteKind.values) (k, '${k.emoji} ${k.label}')],
            value: _kind,
            onChanged: (k) => setState(() => _kind = k),
          ),
          if (list.isEmpty) Paragraph('Nenhuma nota encontrada.', style: AppText.muted),
        ],
        for (final n in list) _NoteCard(n, key: ValueKey(n.id), onTap: () => widget.onNote(n)),
      ],
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard(this.note, {super.key, required this.onTap});

  final Note note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InfoCard(
    onTap: onTap,
    faded: note.done,
    children: [
      CardHead(
        emoji: note.kind.emoji,
        emojiSize: 16,
        title: note.title.isEmpty ? 'Sem título' : note.title,
        done: note.done,
        trailing: note.pinned ? const Text('📌', semanticsLabel: 'Fixada', style: AppText.body) : null,
      ),
      if (note.body.isNotEmpty) ...[const SizedBox(height: 4), Text(note.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: AppText.body)],
      const SizedBox(height: 4),
      Text('${note.kind.label}${note.done ? ' · concluída' : ''} · ${noteDate(note.updatedAt)}', style: AppText.small),
    ],
  );
}
