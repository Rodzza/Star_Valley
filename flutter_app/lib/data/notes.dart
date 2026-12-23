import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import 'text.dart';

enum NoteKind {
  plano('🗺️', 'Plano'),
  meta('🎯', 'Meta'),
  lembrete('⏰', 'Lembrete');

  const NoteKind(this.emoji, this.label);

  final String emoji;
  final String label;
}

const maxNoteTitle = 80;
const maxNoteBody = 4000;

@immutable
class Note {
  const Note({required this.id, required this.kind, this.title = '', this.body = '', this.pinned = false, this.done = false, this.updatedAt = 0});

  factory Note.create(NoteKind kind) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return Note(id: '${now.toRadixString(36)}-${Random().nextInt(1 << 31).toRadixString(36)}', kind: kind, updatedAt: now);
  }

  /// Nulo quando a nota gravada está estragada.
  static Note? tryParse(Object? j) {
    if (j is! Map || j['id'] is! String) return null;
    String text(Object? v, int max) => (v?.toString() ?? '').characters.take(max).toString();
    final at = j['updatedAt'];
    return Note(
      id: j['id'] as String,
      title: text(j['title'], maxNoteTitle),
      body: text(j['body'], maxNoteBody),
      kind: NoteKind.values.where((k) => k.name == j['kind']).firstOrNull ?? NoteKind.plano,
      pinned: j['pinned'] == true,
      done: j['done'] == true,
      updatedAt: at is num && at.isFinite ? at.toInt() : 0,
    );
  }

  final String id;
  final String title;
  final String body;
  final NoteKind kind;
  final bool pinned;
  final bool done;
  final int updatedAt;

  bool get isEmpty => title.trim().isEmpty && body.trim().isEmpty;

  Note copyWith({String? title, String? body, NoteKind? kind, bool? pinned, bool? done, int? updatedAt}) => Note(
    id: id,
    title: title ?? this.title,
    body: body ?? this.body,
    kind: kind ?? this.kind,
    pinned: pinned ?? this.pinned,
    done: done ?? this.done,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object> toJson() => {'id': id, 'title': title, 'body': body, 'kind': kind.name, 'pinned': pinned, 'done': done, 'updatedAt': updatedAt};
}

int _flag(bool b) => b ? 1 : 0;

/// Fixadas primeiro, depois as não concluídas, depois as mais recentes; filtra por tipo e busca.
List<Note> sortAndFilterNotes(List<Note> list, String query, NoteKind? kind) {
  final q = normalize(query.trim());
  return list.where((n) => (kind == null || n.kind == kind) && (q.isEmpty || normalize('${n.title} ${n.body}').contains(q))).toList()..sort((a, b) {
    final pinned = _flag(b.pinned) - _flag(a.pinned);
    if (pinned != 0) return pinned;
    final done = _flag(a.done) - _flag(b.done);
    return done != 0 ? done : b.updatedAt.compareTo(a.updatedAt);
  });
}

const _months = ['jan.', 'fev.', 'mar.', 'abr.', 'mai.', 'jun.', 'jul.', 'ago.', 'set.', 'out.', 'nov.', 'dez.'];

/// "22 de dez., 09:05".
String noteDate(int millis) {
  if (millis == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(d.day)} de ${_months[d.month - 1]}, ${two(d.hour)}:${two(d.minute)}';
}
