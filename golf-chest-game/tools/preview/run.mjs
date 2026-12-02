// Runs Luau game code outside Studio with the Roblox stand-in (roblox_mock.luau),
// then writes whatever the driver dumps to a JSON file for the Blender preview.
//
//   node run.mjs <driver.luau> <out.json>
//
// Needs the npm package luau-web (npm i luau-web@1.5.1 in this folder).
import { readFileSync, writeFileSync, readdirSync, statSync } from 'node:fs';
import { join, relative, dirname, basename } from 'node:path';
import { fileURLToPath } from 'node:url';
import { LuauState } from 'luau-web';

const here = dirname(fileURLToPath(import.meta.url));
const root = join(here, '..', '..');
const src = join(root, 'src');
const [driverPath, outPath] = process.argv.slice(2);
if (!driverPath || !outPath) {
  console.error('usage: node run.mjs <driver.luau> <out.json>');
  process.exit(2);
}

// Map src/ files to Roblox paths the way Rojo does (init.luau = the folder's module).
const modules = [];
function walk(dir) {
  for (const name of readdirSync(dir).sort()) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) { walk(p); continue; }
    if (!name.endsWith('.luau')) continue;
    let rel = relative(src, p).replace(/\\/g, '/').replace(/\.luau$/, '');
    let cls = 'ModuleScript';
    if (rel.endsWith('.server')) { cls = 'Script'; rel = rel.slice(0, -7); }
    else if (rel.endsWith('.client')) { cls = 'LocalScript'; rel = rel.slice(0, -7); }
    if (basename(rel) === 'init') rel = dirname(rel);
    modules.push({ path: rel, cls, source: readFileSync(p, 'utf8') });
  }
}
walk(src);

const mock = readFileSync(join(here, 'roblox_mock.luau'), 'utf8');
const driver = readFileSync(driverPath, 'utf8');

const globals = ['Vector3','Vector2','CFrame','Color3','UDim','UDim2','NumberRange','NumberSequence',
  'NumberSequenceKeypoint','ColorSequence','ColorSequenceKeypoint','TweenInfo','Rect','PhysicalProperties',
  'Font','BrickColor','Enum','Instance','game','workspace','task','typeof','tick','time','wait','delay','spawn','Random'];

let bundle = `local __mock = (function()\n${mock}\nend)()\n`;
bundle += globals.map(g => `local ${g} = __mock.env.${g}`).join('\n') + '\n';
bundle += `local __modules = {}\nlocal __cache = {}\nlocal require\n`;
for (const m of modules) {
  if (m.cls !== 'ModuleScript') continue;
  // strip a leading --!strict style directive line so it is not mid-file
  const body = m.source.replace(/^--!\w+\s*\n/, '');
  bundle += `__modules[${JSON.stringify(m.path)}] = function(script)\n${body}\nend\n`;
}
bundle += `
require = function(inst)
  local path = rawget(inst, "__path")
  if not path then error("require: not a module instance: " .. tostring(inst)) end
  if __cache[path] == nil then
    local fn = __modules[path]
    if not fn then error("require: no module at " .. path) end
    __cache[path] = fn(inst)
  end
  return __cache[path]
end
local function __ensure(path, cls)
  local parts = string.split(path, "/")
  local node = game:GetService(parts[1])
  for i = 2, #parts do
    local child = node:FindFirstChild(parts[i])
    if not child then
      child = Instance.new(i == #parts and cls or "Folder")
      child.Name = parts[i]
      child.Parent = node
    elseif i == #parts and child.ClassName ~= cls then
      -- a folder created earlier for children turns into the module itself
      rawset(child, "ClassName", cls)
    end
    node = child
  end
  rawset(node, "__path", path)
  return node
end
`;
for (const m of modules) bundle += `__ensure(${JSON.stringify(m.path)}, ${JSON.stringify(m.cls)})\n`;
bundle += readFileSync(join(here, 'dump.luau'), 'utf8') + '\n';
bundle += `do\n${driver}\nend\n`;

let out = [];
const state = await LuauState.createAsync({
  print: (...a) => console.log(...a),
  warn: (...a) => console.warn('WARN', ...a),
  __emit: (s) => { out.push(s); },
});
const fn = state.loadstring(bundle, 'bundle', false);
if (typeof fn === 'string') {
  // compile error: map the line back to a module
  const m = fn.match(/:(\d+):/);
  if (m) {
    const lines = bundle.split('\n');
    const ln = +m[1];
    console.error(fn);
    let owner = '?';
    for (let i = ln - 1; i >= 0; i--) {
      const mm = lines[i].match(/^__modules\["(.+)"\] = function/);
      if (mm) { owner = mm[1] + ' (line ' + (ln - i - 1) + ')'; break; }
    }
    console.error('in', owner, ':', lines[ln - 1]);
  } else console.error(fn);
  process.exit(1);
}
try {
  await fn();
} catch (e) {
  const msg = String(e && e.message || e);
  console.error('RUNTIME ERROR:', msg);
  const m = msg.match(/bundle"?\]?:(\d+):/);
  if (m) {
    const lines = bundle.split('\n');
    const ln = +m[1];
    for (let i = ln - 1; i >= 0; i--) {
      const mm = lines[i].match(/^__modules\["(.+)"\] = function/);
      if (mm) { console.error('in', mm[1], 'line', ln - i - 1, ':', lines[ln - 1].trim()); break; }
      if (lines[i].startsWith('do')) { console.error('in driver line', ln - i - 1, ':', lines[ln - 1].trim()); break; }
    }
  }
  process.exit(1);
}
writeFileSync(outPath, out.join(''));
console.log('wrote', outPath, out.join('').length, 'bytes');
