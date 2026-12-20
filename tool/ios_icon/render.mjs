// يولّد أيقونات iOS وشعار شاشة الإقلاع من icon.svg: node tool/ios_icon/render.mjs
import { execFileSync } from 'node:child_process';
import { readFileSync, rmSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
const here = dirname(fileURLToPath(import.meta.url));
const assets = resolve(here, '../../ios/Runner/Assets.xcassets');
const chrome = process.env.CHROME ?? 'C:/Program Files/Google/Chrome/Application/chrome.exe';
const big = join(here, 'icon_1024.png');
execFileSync(chrome, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--window-size=1024,1024',
  `--screenshot=${big}`, pathToFileURL(join(here, 'icon.svg')).href], { stdio: 'ignore' });
// Apple يرفض الأيقونات ذات الشفافية، لذلك rgb24.
const scale = (size, out, extra = '') => execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', big, '-vf',
  `scale=${size}:${size}:flags=lanczos${extra}`, '-frames:v', '1', out]);
const set = join(assets, 'AppIcon.appiconset');
for (const i of JSON.parse(readFileSync(join(set, 'Contents.json'), 'utf8')).images) {
  const px = Math.round(parseFloat(i.size) * parseFloat(i.scale));
  scale(px, join(set, i.filename), ',format=rgb24');
}
for (const [s, n] of [[1, ''], [2, '@2x'], [3, '@3x']]) {
  const r = 28 * s, w = 128 * s;
  const corner = `,format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lte(hypot(max(${r}-X,max(X-${w - 1 - r},0)),max(${r}-Y,max(Y-${w - 1 - r},0))),${r})'`;
  scale(w, join(assets, `LaunchImage.imageset/LaunchImage${n}.png`), corner);
}
rmSync(big);
