// Render every SVG of a folder to PNG with resvg. Usage: node render.js <folder>
const { Resvg } = require('@resvg/resvg-js');
const fs = require('fs'), path = require('path');
const dir = process.argv[2];
for (const f of fs.readdirSync(dir).filter(f => f.endsWith('.svg'))) {
  const png = new Resvg(fs.readFileSync(path.join(dir, f)), { fitTo: { mode: 'original' } }).render().asPng();
  fs.writeFileSync(path.join(dir, f.replace(/\.svg$/, '.png')), png);
  console.log(f);
}
