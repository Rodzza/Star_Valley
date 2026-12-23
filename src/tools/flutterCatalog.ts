/**
 * Dados e traduções que a versão em Flutter usa, já resolvidos (nome em português, ícone, rótulo),
 * para as regras de tradução existirem só aqui na versão web.
 */
import { ANIMALS, STRATEGIES } from '../data/animals';
import { BIOS } from '../data/bios';
import { BUILDINGS, GROUP_LABEL } from '../data/buildings';
import cropsJson from '../data/crops.json';
import giftsJson from '../data/gifts.json';
import { PET_KINDS } from '../data/pets';
import { MASTERY_COST, SKILLS, XP_TABLE } from '../data/skills';
import villagersJson from '../data/villagers.json';
import { cropLabel } from '../utils/cropNames';
import type { Crop } from '../utils/crops';
import type { GiftData, GiftEntry } from '../utils/gifts';
import { itemEmoji, itemLabel, noteLabel } from '../utils/items';
import { RECIPES } from '../utils/recipes';
import { addressLabel, locationLabel, roleLabel, type VillagerData } from '../utils/villagers';

const mapOf = <T,>(keys: Iterable<string>, f: (k: string) => T): Record<string, T> =>
  Object.fromEntries([...new Set(keys)].sort((a, b) => a.localeCompare(b, 'en')).map((k) => [k, f(k)]));

export function buildCatalog() {
  const gifts = giftsJson as unknown as GiftData;
  const { villagers } = villagersJson as unknown as VillagerData;
  const crops = cropsJson.crops as Crop[];
  const entries: GiftEntry[] = [gifts.universal, ...gifts.villagers.map((v) => v.tastes)].flatMap((t) => Object.values(t).flat());
  const items = [
    ...entries.map((e) => e.name),
    ...RECIPES.flatMap((r) => [r.name, ...r.ingredients.map((i) => i.item)]),
    ...BUILDINGS.flatMap((b) => b.materials.map((m) => m.item)),
  ];
  return {
    items: mapOf(items, (n) => ({ label: itemLabel(n), emoji: itemEmoji(n) })),
    notes: mapOf(entries.flatMap((e) => (e.note ? [e.note] : [])), noteLabel),
    crops: mapOf(crops.map((c) => c.name), cropLabel),
    locations: mapOf(villagers.map((v) => v.location), locationLabel),
    addresses: mapOf(villagers.map((v) => v.address), addressLabel),
    roles: mapOf(villagers.flatMap((v) => v.family.flatMap((r) => (r.role ? [r.role] : []))), roleLabel),
    bios: BIOS,
    recipes: RECIPES,
    skills: SKILLS,
    xpTable: XP_TABLE,
    masteryCost: MASTERY_COST,
    animals: ANIMALS,
    strategies: STRATEGIES,
    pets: PET_KINDS,
    buildings: BUILDINGS,
    buildingGroups: GROUP_LABEL,
  };
}
