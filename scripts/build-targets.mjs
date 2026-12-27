// Offline maintainer tool. Normal installs and CI use the checked-in result.
import { readFileSync, writeFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { gunzipSync } from 'node:zlib';
import { join } from 'node:path';

const revision = 'c68b2b7a3a97381fc28310549fcd1949fffc32a9';
const root = process.argv[2];
const archive = readFileSync(join(root, 'Full_DB/ClassicDB_1_12_1_z2815.sql.gz'));
if (createHash('sha256').update(archive).digest('hex') !==
    '4f92db520868ab4e566726f68b5b2e380ae781209beaf22237b4f7f04600d0c0') {
  throw new Error('Unexpected Classic DB snapshot. Review schema before updating.');
}
const sql = gunzipSync(archive).toString('utf8');

// Read the pinned mysqldump as data only. Quoted fields can contain commas and parentheses.
function* rows(table) {
  const prefix = 'INSERT INTO ' + String.fromCharCode(96) + table + String.fromCharCode(96) + ' VALUES ';
  const field = /(?:'((?:[^'\\]|\\.)*)'|([^,)]*))([,)])/y;
  let start = 0;
  while ((start = sql.indexOf(prefix, start)) !== -1) {
    start += prefix.length;
    while (sql[start] === '(') {
      const row = [];
      field.lastIndex = start + 1;
      for (;;) {
        const match = field.exec(sql);
        if (!match) throw new Error('Malformed row in ' + table);
        row.push(match[1] === undefined ? Number(match[2]) : match[1].replace(/\\(['\\])/g, '$1'));
        if (match[3] === ')') break;
      }
      yield row;
      start = field.lastIndex + 1;
    }
  }
}

function append(map, key, value) {
  if (!map.has(key)) map.set(key, new Set());
  map.get(key).add(value);
}

const items = new Map();
for (const row of rows('item_template')) items.set(row[0], { name: row[3], quest: row[1] === 12 });
const creatures = new Map();
const lootOwners = new Map();
for (const row of rows('creature_template')) {
  const [id, name] = row;
  if (!name || /[\d[\]/;|:\\\x00-\x1f]|dummy|invisible|trigger|credit|bunny|placeholder/i.test(name)) continue;
  creatures.set(id, name);
  if (row[56]) append(lootOwners, row[56], name);
}
const drops = new Map();
const questDrops = new Map();
for (const [loot, item, chance, , count] of rows('creature_loot_template')) {
  if (!item || count < 1) continue; // No inferred drops from shared world loot pools.
  for (const npc of lootOwners.get(loot) ?? []) {
    append(chance < 0 ? questDrops : drops, item, npc);
  }
}

const output = [];
let objectives = 0;
for (const row of rows('quest_template')) {
  const targets = new Map();
  const add = (key, npc) => {
    if (key && npc && !/[\x00-\x1f\\|]/.test(key)) append(targets, key, npc);
  };
  for (let i = 0; i < 4; i++) {
    const item = row[40 + i];
    const sources = questDrops.get(item) ?? drops.get(item);
    // Exclude broad trade goods and world drops that would flood the picker.
    const limit = questDrops.has(item) || items.get(item)?.quest ? 32 : 8;
    if (sources && items.has(item) && sources.size <= limit && row[44 + i]) {
      for (const npc of sources) {
        add('item:' + items.get(item).name, npc);
      }
    }
    const npc = creatures.get(row[56 + i]);
    const label = row[36 + i];
    // Many event credits are invisible proxies. Only use matching, named objectives.
    if (npc && label && row[60 + i] && label.includes(npc)) {
      add('npc:' + label.replace(/\.$/, ''), npc);
    }
  }
  if (!targets.size) continue;
  const entries = [];
  for (const [key, names] of targets) {
    entries.push('[' + JSON.stringify(key) + ']={' + [...names].sort().map(n => JSON.stringify(n)).join(',') + '}');
  }
  objectives += entries.length;
  output.push('    [' + row[0] + ']={' + entries.join(',') + '},');
}
if (output.length < 800) throw new Error('Incomplete database');
const notices = ['AUTHORS', 'COPYRIGHT.md', 'LICENSE.md'].map(file => readFileSync(join(root, file), 'utf8')).join('\n').replace(/[ \t]+$/gm, '');
if (notices.includes(']==]')) throw new Error('Invalid notice delimiter');
writeFileSync(new URL('../QuestTargets.lua', import.meta.url), [
  '--[==[', 'Generated 2026-12-27 by scripts/build-targets.mjs. Data only, GPL-3.0.',
  'Derived quest, item and NPC associations from Classic DB contributors.',
  'https://github.com/cmangos/classic-db/tree/' + revision, notices, ']==]',
  'local _, namespace = ...', 'namespace.QuestTargets = {', ...output, '}', '',
].join('\n'));
console.log(output.length, 'quests,', objectives, 'objective labels');
