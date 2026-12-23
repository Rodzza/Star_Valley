import 'package:flutter_test/flutter_test.dart';
import 'package:stardew_notes/backup/backup.dart';
import 'package:stardew_notes/state/storage.dart';

void main() {
  const entries = {'notas-v1': '[]', 'retrato-v1:Abigail': 'data:image/webp;base64,AAA', 'retratos-v1': '["Abigail"]'};
  final now = DateTime.utc(2026, 11, 17, 12);

  test('deixa os retratos de fora, a não ser que peça', () async {
    expect((await Backup.create(MemoryStorage(entries), includePortraits: false, now: now)).data.keys, ['notas-v1']);
    expect((await Backup.create(MemoryStorage(entries), includePortraits: true, now: now)).data, entries);
  });

  test('ida e volta, sem apagar o que não está no arquivo', () async {
    final file = (await Backup.create(MemoryStorage(entries), includePortraits: true, now: now)).encode();
    final phone = MemoryStorage({'notas-v1': '["antiga"]', 'outra': 'fica'});
    final backup = Backup.parse(file);
    expect(backup.exportedAt, now);
    await backup.restore(phone);
    expect(phone.values, {...entries, 'outra': 'fica'});
  });

  test('abre o arquivo feito pela versão web', () {
    final b = Backup.parse('{"app":"stardew-notes","version":1,"exportedAt":"2026-11-17T12:00:00.000Z","data":{"dia-do-jogo-v1":"{}"}}');
    expect(b.exportedAt, now);
    expect(b.data, {'dia-do-jogo-v1': '{}'});
  });

  test('recusa arquivos que não são backup', () {
    for (final text in [
      'oi',
      'null',
      '{"app":"outro","version":1,"data":{}}',
      '{"app":"stardew-notes","version":2,"data":{}}',
      '{"app":"stardew-notes","version":1}',
      '{"app":"stardew-notes","version":1,"data":{"x":1}}',
      '{"app":"stardew-notes","version":1,"data":{"chave com espaço":"a"}}',
    ]) {
      expect(() => Backup.parse(text), throwsA(isA<InvalidBackup>()), reason: text);
    }
  });

  test('nome do arquivo com a data', () => expect(backupFileName(now), 'stardew-notes-backup-2026-11-17.json'));
}
