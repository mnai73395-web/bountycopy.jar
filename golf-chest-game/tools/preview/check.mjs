// Compiles every .luau file under src/ (syntax and compile errors only; nothing runs).
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { LuauState } from 'luau-web';
const src = join(dirname(fileURLToPath(import.meta.url)), '..', '..', 'src');
const state = await LuauState.createAsync({});
let bad = 0, n = 0;
function walk(d) { for (const f of readdirSync(d)) { const p = join(d, f); if (statSync(p).isDirectory()) walk(p); else if (f.endsWith('.luau')) {
  n++; const r = state.loadstring('return function(script, require) ' + readFileSync(p, 'utf8').replace(/^--!\w+\s*\n/, '') + '\nend', relative(src, p), false);
  if (typeof r === 'string') { bad++; console.log('FAIL', r); } } } }
walk(src);
console.log(`${n} files, ${bad} failed`);
process.exit(bad ? 1 : 0);
