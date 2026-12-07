// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Run with `flutter run -d web-server --target tool/previewer_js_smoke.dart`
// in another terminal. Requires Node.js and Playwright.
const { chromium } = require('playwright');

const baseUrl = process.env.ANKI_PREVIEWER_SMOKE_URL || 'http://127.0.0.1:8787';
const executablePath = process.env.CHROMIUM_EXECUTABLE_PATH;
const launchOptions = { headless: true, args: ['--no-sandbox'] };
if (executablePath) launchOptions.executablePath = executablePath;

(async () => {
  const browser = await chromium.launch(launchOptions);
  try {
    const page = await browser.newPage();
    await page.goto(baseUrl, { waitUntil: 'domcontentloaded' });
    await page.waitForFunction(
      () => document.title === 'signal:show_answer',
      null,
      { timeout: 30000 },
    );
    let cardFrame;
    for (const frame of page.frames().slice(1)) {
      if (await frame.locator('#question').count()) {
        cardFrame = frame;
        break;
      }
    }
    if (!cardFrame) throw new Error('card script iframe was not created');
    await cardFrame.waitForFunction(
      () => document.querySelectorAll('mjx-container').length === 2,
      null,
      { timeout: 30000 },
    );
    const renderedQuestion = await cardFrame.locator('#question').textContent();
    if (renderedQuestion !== 'after') {
      throw new Error(`card DOM script did not run: ${renderedQuestion}`);
    }
    console.log(JSON.stringify({
      scriptExecuted: true,
      domChanged: true,
      mathJaxRendered: true,
      showAnswerCommand: await page.title(),
    }));
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
