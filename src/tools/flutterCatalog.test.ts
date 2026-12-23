import { readFileSync } from 'node:fs';
import { expect, it } from 'vitest';
import { buildCatalog } from './flutterCatalog';

it('o catálogo do Flutter está em dia (rode: npx tsx tools/exportFlutterData.ts)', () => {
  const saved: unknown = JSON.parse(readFileSync('flutter_app/assets/dados/catalogo.json', 'utf8'));
  expect(saved).toEqual(JSON.parse(JSON.stringify(buildCatalog())));
});
