// Drives the real app in a phone-sized browser, for the end-to-end agent and for
// looking at a change without a phone. It is the web build of the same Dart code:
// everything except Android itself (installer, back gesture, real phone speed).
//
//   flutter build web --release --no-web-resources-cdn
//   node tool/e2e/drive.js --out /tmp/e2e --fresh <<'STEPS'
//   tap No
//   tap Next
//   shot second-question
//   STEPS
//
// Options: --out DIR   where screenshots and the saved profile go (default /tmp/e2e)
//          --fresh     forget the saved profile first, like a new install
//          --dark      system dark mode
//          --size WxH  screen size (default 412x915)
//          --text N    the app's text size, 0.85 to 1.5 (saved, like in Settings > Reading)
//          --arabic N  the app's Arabic size, 0.8 to 1.6 (saved)
//          --build DIR the web build (default build/web in the current folder)
//          --days N    move the app's clock N days ahead, to see tomorrow's review
//          --port N    another address, for two agents at once (default 8787). The saved
//                      profile belongs to the address: keep one port per --out folder
// Each run opens the app anew, so a second run without --fresh is a restart.
//
// Steps, one per line ("#" starts a comment):
//   tap TEXT      tap what has this text (exact match first, then containing it)
//   see TEXT      fail unless the text is on the screen
//   notsee TEXT   fail if the text is on the screen
//   find TEXT     scroll down until the text is on the screen
//   type TEXT     type into the focused field
//   scroll N      scroll N pixels (negative goes up)
//   back          the app's own back arrow
//   click X Y     tap a position, for what has no text (see it with shot first)
//   shot NAME     save NAME.png
//   read          print every text on the screen
//
// Known limit: after "Check yourself" shows a quote, texts below it are reported too low,
// so "find Next question" can fail while the button is visible. Use shot, then click. Only the
// browser version does this: the app itself reports the right places to screen readers.
//
// Prints one line per step and exits with 1 at the first failure (after a screenshot).
// Needs Playwright with Chromium, which Claude's cloud container has.
const fs = require('fs');
const http = require('http');
const path = require('path');
const { chromium } = require('playwright');

const args = process.argv.slice(2);
const flag = (name) => args.includes(name);
const option = (name, fallback) =>
  flag(name) ? args[args.indexOf(name) + 1] : fallback;

const out = path.resolve(option('--out', '/tmp/e2e'));
const build = path.resolve(option('--build', 'build/web'));
const [width, height] = option('--size', '412x915').split('x').map(Number);
const profile = path.join(out, 'profile');
// The browser stores the profile per address, so a restart needs the same port.
const PORT = Number(option('--port', '8787'));
const DAYS = Number(option('--days', '0'));

const TYPES = {
  '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json',
  '.wasm': 'application/wasm', '.png': 'image/png',
};

function serve() {
  const server = http.createServer((req, res) => {
    const name = decodeURIComponent(req.url.split('?')[0]);
    const file = path.join(build, name === '/' ? 'index.html' : name);
    if (!file.startsWith(build + path.sep) || !fs.existsSync(file)) {
      res.writeHead(404).end();
      return;
    }
    res.writeHead(200, {
      'Content-Type': TYPES[path.extname(file)] || 'application/octet-stream',
    });
    fs.createReadStream(file).pipe(res);
  });
  return new Promise((resolve, reject) => {
    server.on('error', reject);
    server.listen(PORT, '127.0.0.1', () => resolve(server));
  });
}

/** Everything a screen reader would find on the screen, with its position. */
const nodesOnScreen = (page) => page.evaluate(() => {
  const nodes = [];
  for (const el of document.querySelectorAll('flt-semantics')) {
    const own = [...el.childNodes]
      .filter((n) => n.nodeName === 'SPAN' || n.nodeName === '#text')
      .map((n) => n.textContent).join('');
    const field = el.querySelector(':scope > input, :scope > textarea');
    const text = (el.getAttribute('aria-label') || own ||
      (field && (field.getAttribute('aria-label') || field.value)) || '').trim();
    if (!text) continue;
    const box = el.getBoundingClientRect();
    const x = box.x + box.width / 2;
    const y = box.y + box.height / 2;
    if (x < 0 || y < 0 || x > innerWidth || y > innerHeight) continue;
    nodes.push({ text, x, y, tappable: el.hasAttribute('flt-tappable') });
  }
  return nodes;
});

function match(nodes, wanted) {
  const w = wanted.toLowerCase();
  const exact = nodes.filter((n) => n.text.toLowerCase() === w);
  const found = exact.length ? exact
    : nodes.filter((n) => n.text.toLowerCase().includes(w));
  // Prefer what reacts to a tap over a heading with the same words.
  return found.find((n) => n.tappable) || found[0];
}

async function waitFor(page, wanted, ms = 4000) {
  for (const end = Date.now() + ms; ;) {
    const hit = match(await nodesOnScreen(page), wanted);
    if (hit || Date.now() > end) return hit;
    await page.waitForTimeout(150);
  }
}

async function scroll(page, pixels) {
  await page.mouse.move(width / 2, height / 2);
  await page.mouse.wheel(0, pixels);
  await page.waitForTimeout(350);
}

async function run(page, line) {
  const [, verb, arg] = line.match(/^(\S+)\s*(.*)$/);
  const missing = () => new Error(`"${arg}" is not on the screen`);
  switch (verb) {
    case 'tap': {
      const hit = await waitFor(page, arg);
      if (!hit) throw missing();
      await page.mouse.click(hit.x, hit.y);
      return page.waitForTimeout(700);
    }
    case 'see':
      if (!await waitFor(page, arg)) throw missing();
      return;
    case 'notsee':
      if (match(await nodesOnScreen(page), arg)) {
        throw new Error(`"${arg}" is on the screen`);
      }
      return;
    case 'find':
      for (let i = 0; i < 80; i++) {
        if (await waitFor(page, arg, 0)) return;
        await scroll(page, 500);
      }
      throw missing();
    case 'type':
      await page.keyboard.type(arg);
      return page.waitForTimeout(500);
    case 'scroll':
      return scroll(page, Number(arg));
    case 'back':
      return run(page, 'tap Back');
    case 'click': {
      const [x, y] = arg.split(/\s+/).map(Number);
      await page.mouse.click(x, y);
      return page.waitForTimeout(700);
    }
    case 'shot':
      // A resting pointer would show a tooltip over the picture.
      await page.mouse.move(0, height - 1);
      await page.waitForTimeout(300);
      return page.screenshot({ path: path.join(out, `${arg}.png`) });
    case 'read':
      for (const n of await nodesOnScreen(page)) {
        console.log(`  ${n.tappable ? '[tap] ' : ''}${n.text}`);
      }
      return;
    default:
      throw new Error(`unknown step "${verb}"`);
  }
}

async function main() {
  if (!fs.existsSync(path.join(build, 'index.html'))) {
    throw new Error(`no web build in ${build}: run "flutter build web --release --no-web-resources-cdn"`);
  }
  const steps = fs.readFileSync(0, 'utf8').split('\n').map((l) => l.trim())
    .filter((l) => l && !l.startsWith('#'));
  if (flag('--fresh')) fs.rmSync(profile, { recursive: true, force: true });
  fs.mkdirSync(profile, { recursive: true });

  const server = await serve();
  const browser = await chromium.launchPersistentContext(profile, {
    viewport: { width, height },
    colorScheme: flag('--dark') ? 'dark' : 'light',
  });
  let failed = false;
  try {
    const page = browser.pages()[0] || await browser.newPage();
    await page.addInitScript((sizes) => {
      for (const [key, value] of Object.entries(sizes)) {
        if (value) localStorage.setItem(`flutter.reading.${key}`, value);
      }
    }, { textScale: option('--text'), arabicScale: option('--arabic') });
    await page.addInitScript((ahead) => {
      if (!ahead) return;
      const Real = Date;
      window.Date = class extends Real {
        constructor(...parts) {
          super(...(parts.length ? parts : [Real.now() + ahead]));
        }

        static now() {
          return Real.now() + ahead;
        }
      };
    }, DAYS * 24 * 60 * 60 * 1000);
    page.on('pageerror', (e) => {
      failed = true;
      console.log(`APP ERROR ${e.message}`);
    });
    await page.goto(`http://127.0.0.1:${PORT}/`);
    const enable = 'flt-semantics-placeholder';
    await page.waitForSelector(enable, { state: 'attached', timeout: 60000 });
    await page.evaluate((s) => document.querySelector(s).click(), enable);
    for (const end = Date.now() + 30000; !(await nodesOnScreen(page)).length;) {
      if (Date.now() > end) throw new Error('the app shows nothing after 30 seconds');
      await page.waitForTimeout(200);
    }
    for (const line of steps) {
      try {
        await run(page, line);
        console.log(`ok    ${line}`);
      } catch (e) {
        failed = true;
        await page.screenshot({ path: path.join(out, 'failure.png') });
        console.log(`FAIL  ${line}: ${e.message} (see ${out}/failure.png)`);
        await run(page, 'read');
        break;
      }
    }
  } finally {
    await browser.close();
    server.close();
  }
  process.exitCode = failed ? 1 : 0;
}

main().catch((e) => {
  console.error(e.message);
  process.exitCode = 1;
});
