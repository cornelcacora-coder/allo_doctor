import fs from 'fs';
import path from 'path';

const collections = new Set();
function walk(dir) {
  for (const f of fs.readdirSync(dir)) {
    const full = path.join(dir, f);
    if (fs.statSync(full).isDirectory()) walk(full);
    else if (full.endsWith('.dart')) {
      const text = fs.readFileSync(full, 'utf8');
      const matches = text.matchAll(/collection\(['"]([a-zA-Z0-9_\-]+)['"]\)/g);
      for (const m of matches) collections.add(m[1]);
    }
  }
}
walk('c:/Users/PC/Documents/allo_doctor (1)/lib');
console.log(Array.from(collections).sort());

