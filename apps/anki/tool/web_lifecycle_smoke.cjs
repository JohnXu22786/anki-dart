// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Run against a served `flutter build web` output. Requires Node.js and Playwright.
const { chromium } = require('playwright');

const baseUrl = process.env.ANKI_WEB_BASE_URL || 'http://127.0.0.1:8099';
const executablePath = process.env.CHROMIUM_EXECUTABLE_PATH;
const launchOptions = {
  headless: true,
  args: ['--no-sandbox'],
};
if (executablePath) launchOptions.executablePath = executablePath;

(async () => {
  const browser = await chromium.launch(launchOptions);
  const context = await browser.newContext();
  const consoleMessages = [];
  const pageErrors = [];
  const requests = [];
  const responses = [];
  let page;
  try {
    page = await context.newPage();
    page.on('pageerror', (error) => {
      pageErrors.push(error.stack || error.message);
    });
    page.on('console', (message) => {
      consoleMessages.push({ type: message.type(), text: message.text() });
    });
    page.on('request', (request) => {
      requests.push({ method: request.method(), url: request.url() });
    });
    page.on('response', (response) => {
      responses.push({ status: response.status(), url: response.url() });
    });
    page.on('requestfailed', (request) => {
      requests.push({
        method: request.method(),
        url: request.url(),
        failure: request.failure()?.errorText,
      });
    });
    await page.goto(baseUrl, { waitUntil: 'networkidle' });
    // Flutter's placeholder exists before the Dart app has painted. Sending
    // Enter at that point is ignored and leaves the canvas inaccessible to
    // the semantic locators used below.
    await waitForFlutterFirstFrame(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Welcome to Anki').waitFor({ timeout: 30000 });
    await page.getByRole('button', { name: 'Set up Anki' }).click();
    await page.getByText('Active profile: Default').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));

    await page.getByRole('button', { name: 'Profiles' }).click();
    await page.getByRole('button', { name: /Add profile/ }).click();
    await page.getByLabel('Profile name').fill('Web Work');
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    await page.getByRole('button', { name: /Web Work/ }).first().click();
    await page.getByRole('button', { name: 'Close' }).click();
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));

    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterFirstFrame(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    const databases = await page.evaluate(() => indexedDB.databases());
    assertCollectionDatabase(databases);
    await page.addInitScript(() => {
      const nativeIndexedDb = window.indexedDB;
      Object.defineProperty(window, 'indexedDB', {
        configurable: true,
        get() {
          if (sessionStorage.getItem('block-indexeddb') === 'true') {
            throw new Error('IndexedDB blocked by lifecycle smoke');
          }
          return nativeIndexedDb;
        },
      });
    });
    await page.evaluate(() => sessionStorage.setItem('block-indexeddb', 'true'));
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterFirstFrame(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Collection could not be opened').waitFor({
      timeout: 60000,
    });
    await page.evaluate(() => sessionStorage.removeItem('block-indexeddb'));
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterFirstFrame(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    console.log(JSON.stringify({
      firstRunCreated: true,
      switchedProfile: true,
      reopenedAfterReload: true,
      failureReportedAndRecovered: true,
      databases,
    }));
  } catch (error) {
    if (page) {
      const dom = await page.evaluate(async () => {
        const canvas = document
          .querySelector('flutter-view flt-glass-pane')
          ?.shadowRoot?.querySelector('canvas');
        return {
          url: location.href,
          title: document.title,
          bodyText: document.body.innerText,
          bodyHtml: document.body.innerHTML,
          semantics: [...document.querySelectorAll('flt-semantics')].map(
            (element) => ({
              role: element.getAttribute('role'),
              label: element.getAttribute('aria-label'),
              text: element.innerText,
              html: element.outerHTML,
            }),
          ),
          placeholder: document.querySelector('flt-semantics-placeholder')
            ?.outerHTML,
          canvas: canvas && {
            width: canvas.width,
            height: canvas.height,
            dataUrlLength: canvas.toDataURL().length,
          },
          indexedDb: await (async () => {
            try {
              return indexedDB.databases
                ? await indexedDB.databases()
                : 'indexedDB.databases() unavailable';
            } catch (error) {
              return String(error);
            }
          })(),
        };
      });
      console.error('WEB LIFECYCLE FAILURE DIAGNOSTICS', JSON.stringify({
        consoleMessages,
        pageErrors,
        requests,
        responses,
        dom,
      }));
    }
    throw error;
  } finally {
    await context.close();
    await browser.close();
  }
})().catch((error) => {
  console.error(error);
  process.exit(1);
});

async function waitForFlutterFirstFrame(page) {
  await page.waitForFunction(() => {
    const canvas = document
      .querySelector('flutter-view flt-glass-pane')
      ?.shadowRoot?.querySelector('canvas');
    if (!canvas || canvas.width === 0 || canvas.height === 0) return false;

    // A newly allocated Flutter canvas also has dimensions. Sample its
    // rendered pixels so semantics are enabled only after the first frame.
    const sample = document.createElement('canvas');
    sample.width = 32;
    sample.height = 18;
    const context = sample.getContext('2d', { willReadFrequently: true });
    if (!context) return false;
    context.drawImage(canvas, 0, 0, sample.width, sample.height);
    const pixels = context.getImageData(0, 0, sample.width, sample.height).data;
    const colors = new Set();
    for (let index = 0; index < pixels.length; index += 4) {
      if (pixels[index + 3] > 0) {
        colors.add(`${pixels[index]},${pixels[index + 1]},${pixels[index + 2]}`);
        if (colors.size > 1) return true;
      }
    }
    return false;
  }, { timeout: 60000 });
}

function assertCollectionDatabase(databases) {
  if (!databases.some((database) => database.name === 'anki.collection.sqlite.v1')) {
    throw new Error(`missing collection IndexedDB: ${JSON.stringify(databases)}`);
  }
}
