/**
 * Uso: npx tsx tools/exportFlutterData.ts
 * Gera flutter_app/assets/dados/catalogo.json a partir dos dados em src/, que continuam sendo a única
 * fonte. O teste src/tools/flutterCatalog.test.ts falha se o arquivo ficar desatualizado.
 */
import { writeFileSync } from 'node:fs';
import { buildCatalog } from '../src/tools/flutterCatalog';

writeFileSync('flutter_app/assets/dados/catalogo.json', `${JSON.stringify(buildCatalog(), null, 1)}\n`);
console.log('Catálogo do Flutter gerado.');
