const fs = require('node:fs');
const path = require('node:path');

const [corePath, ...roots] = process.argv.slice(2);
if (!corePath || !roots.length) {
  throw new Error('Usage: node preview_cosart_components.cjs <Codixel core/pixel.js> <asset directories...>');
}

const P = require(path.resolve(corePath));
for (const root of roots) {
  const recipe = JSON.parse(fs.readFileSync(path.join(root, 'recipe.json'), 'utf8'));
  const items = recipe.components.map((component) => ({
    buf: P.load(path.join(root, '贴图', component.id + '.png')),
    label: component.id.replaceAll('_', ' '),
    scale: recipe.previewScale ?? 3,
  }));
  const preview = P.sheet(items, {
    cols: recipe.previewColumns ?? 2,
    gap: 12,
    check: [[54, 59, 67], [47, 52, 59]],
    bg: [25, 29, 36],
  });
  const output = path.join(root, '预览');
  fs.mkdirSync(output, { recursive: true });
  P.save(preview, path.join(output, 'Codixel像素.png'));
}
