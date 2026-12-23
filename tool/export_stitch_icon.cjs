// Export the canonical inline SVG authored by Stitch, without redrawing it.
// Pass a Sharp module path when using the bundled Codex workspace runtime.
const fs = require('node:fs');
const sharp = require(process.argv[2] || 'sharp');

async function main() {
  const html = fs.readFileSync('.stitch/designs/minhas-compras-icon.html', 'utf8');
  const match = html.match(/<svg\b(?=[^>]*\bid="app-launcher-master")[\s\S]*?<\/svg>/);
  if (!match) throw new Error('SVG canônico do Stitch não encontrado.');
  const master = match[0].replace(/\sclass="[^"]*"/g, '');
  const foreground = master.replace(/<rect\b(?=[^>]*\bid="app-icon-background")[^>]*\/>/, '');
  const symbol = foreground.match(/<g id="app-icon-symbol">[\s\S]*?<\/g>/)?.[0];
  if (!symbol) throw new Error('Símbolo separável do Stitch não encontrado.');
  // Preserve the ivory checklist as holes in the Android themed silhouette.
  const maskSymbol = symbol.replace(/#F7F5EF/gi, '#000000')
    .replace(/#(?:1F3D2B|2A4B37)/gi, '#ffffff');
  const monochrome = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024"><defs><mask id="mark" maskUnits="userSpaceOnUse" x="0" y="0" width="1024" height="1024"><rect width="1024" height="1024" fill="black"/>${maskSymbol}</mask></defs><rect width="1024" height="1024" fill="white" mask="url(#mark)"/></svg>`;

  fs.mkdirSync('assets/app_icons', { recursive: true });
  for (const [name, svg, opaque] of [
    ['app_icon', master, true],
    ['app_icon_foreground', foreground, false],
    ['app_icon_monochrome', monochrome, false],
  ]) {
    fs.writeFileSync(`assets/app_icons/${name}.svg`, svg);
    let render = sharp(Buffer.from(svg)).resize(1024, 1024);
    if (opaque) render = render.removeAlpha();
    await render.png().toFile(`assets/app_icons/${name}.png`);
  }
  await sharp('assets/app_icons/app_icon.png').resize(256, 256)
    .png().toFile('design/app-icon-preview.png');
  const { data, info } = await sharp('assets/app_icons/app_icon_foreground.png')
    .ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  if (info.channels !== 4 || data[3] !== 0) {
    throw new Error('O foreground adaptativo deve ter fundo transparente.');
  }
  console.log('Ícones 1024px exportados do SVG do Stitch; foreground transparente confirmado.');
}
main().catch((error) => { console.error(error.message); process.exitCode = 1; });
