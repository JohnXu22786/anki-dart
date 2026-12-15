// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Runs the Dart Web SQLite persistence smoke in a real browser origin.
const { chromium, firefox, webkit } = require('playwright');
const browserType = ({ chromium, firefox, webkit })[process.env.ANKI_WEB_BROWSER || 'chromium'];
if (!browserType) throw new Error(`Unsupported ANKI_WEB_BROWSER: ${process.env.ANKI_WEB_BROWSER}`);

const baseUrl = process.env.ANKI_WEB_BASE_URL || 'http://127.0.0.1:8099';
const executablePath = process.env.CHROMIUM_EXECUTABLE_PATH;
const launchOptions = { headless: true, args: browserType === chromium ? ['--no-sandbox'] : [] };
if (browserType === chromium && executablePath) launchOptions.executablePath = executablePath;

(async () => {
  const browser = await browserType.launch(launchOptions);
  try {
    const page = await browser.newPage();
    const pageErrors = [];
    page.on('pageerror', (error) => pageErrors.push(error.stack || error.message));
    const blankPageUrl = baseUrl.endsWith('/') ? baseUrl : `${baseUrl}/`;
    // Keep Flutter's asynchronous bootstrap out of this page while preserving
    // the same HTTP origin required for IndexedDB.
    await page.route(blankPageUrl, (route) => route.fulfill({
      contentType: 'text/html',
      body: '<!doctype html><html><body>RUNNING</body></html>',
    }));
    await page.goto(blankPageUrl, { waitUntil: 'domcontentloaded' });
    await page.unroute(blankPageUrl);
    await page.addScriptTag({
      url: new URL('/web_persistence_smoke.js', baseUrl).href,
    });
    await page.waitForFunction(
      () => document.body.textContent === 'PASS' ||
        document.body.textContent.startsWith('FAIL'),
      null,
      { timeout: 120000 },
    );
    const result = await page.evaluate(() => document.body.textContent);
    if (result !== 'PASS' || pageErrors.length > 0) {
      throw new Error(JSON.stringify({ result, pageErrors }));
    }
    if (process.env.CHECK_DART_APKG) {
      const encoded = await page.locator('body').getAttribute('data-apkg');
      require('node:fs').writeFileSync(process.env.CHECK_DART_APKG, Buffer.from(encoded, 'base64'), {flag:'wx'});
    }
    console.log(JSON.stringify({
      webSqlite: true,
      csvImportAndRollback: true,
      profileIsolation: true,
      mediaPersistenceAndExport: true,
      apkgImport: true,
      textExport: true,
      reviewPersistence: true,
      search: true,
      pageErrors,
    }));
  } finally {
    await browser.close();
  }
})().catch((error) => {
  console.error(error);
  process.exit(1);
});
