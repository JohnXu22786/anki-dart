// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later
//
// Run against a served `flutter build web` output. Requires Node.js and Playwright.
const { chromium, firefox, webkit } = require('playwright');
const browserType = ({ chromium, firefox, webkit })[process.env.ANKI_WEB_BROWSER || 'chromium'];
if (!browserType) throw new Error(`Unsupported ANKI_WEB_BROWSER: ${process.env.ANKI_WEB_BROWSER}`);

const baseUrl = process.env.ANKI_WEB_BASE_URL || 'http://127.0.0.1:8099';
const executablePath = process.env.CHROMIUM_EXECUTABLE_PATH;
const launchOptions = {
  headless: true,
  args: browserType === chromium ? ['--no-sandbox'] : [],
};
if (browserType === chromium && executablePath) launchOptions.executablePath = executablePath;

// Keep the real browser wall clock away from the scheduler's 04:00 rollover.
// Use the same timezone for every fixture and subsequent reload in this run.
const utcHour = new Date().getUTCHours();
const smokeTimezone = utcHour >= 8 && utcHour <= 19 ? 'UTC' : 'Etc/GMT+12';

async function flutterContext(browser) {
  const context = await browser.newContext({ timezoneId: smokeTimezone });
  await context.addInitScript(() => {
    window.addEventListener('flutter-first-frame', () => {
      window.flutterFrameReady = true;
    }, { once: true });
  });
  return context;
}

(async () => {
  const browser = await browserType.launch(launchOptions);
  const context = await flutterContext(browser);
  const consoleMessages = [];
  const pageErrors = [];
  const requests = [];
  const responses = [];
  let page;
  try {
    const insecureContext = await flutterContext(browser);
    const insecurePage = await insecureContext.newPage();
    await insecurePage.addInitScript(() => {
      Object.defineProperty(window, 'isSecureContext', { value: false });
    });
    await insecurePage.goto(baseUrl, { waitUntil: 'networkidle' });
    await waitForFlutterReady(insecurePage);
    await insecurePage.locator('flt-semantics-placeholder').press('Enter');
    await insecurePage.getByText('Welcome to Anki').waitFor({ timeout: 30000 });
    await insecurePage.getByRole('button', { name: 'Set up Anki' }).click();
    await insecurePage.getByText('Anki Web needs a secure browser origin').waitFor({
      timeout: 60000,
    });
    await insecureContext.close();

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
    await page.evaluate(() => {
      const dataTransfer = new DataTransfer();
      dataTransfer.setData('text/plain', 'selected text');
      const drop = new DragEvent('drop', { dataTransfer, bubbles: true, cancelable: true });
      document.body.dispatchEvent(drop);
      if (!drop.defaultPrevented) throw new Error('Unhandled text drop');
      const files = new DataTransfer();
      files.items.add(new File(['a'], 'a.txt'));
      files.items.add(new File(['b'], 'b.txt'));
      let rejected = false;
      window.addEventListener('anki-file-drop', event => {
        rejected = event.detail === null;
      }, { once: true });
      document.body.dispatchEvent(new DragEvent('drop', {
        dataTransfer: files, bubbles: true, cancelable: true,
      }));
      if (!rejected) throw new Error('Unhandled multi-file drop');
    });

    // Flutter's placeholder exists before the Dart app has painted. Sending
    // Enter at that point is ignored and leaves the canvas inaccessible to
    // the semantic locators used below.
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Welcome to Anki').waitFor({ timeout: 30000 });
    await page.getByRole('button', { name: 'Set up Anki' }).click();
    await page.getByText('Active profile: Default').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));

    const alternateOriginUrl = new URL(baseUrl);
    alternateOriginUrl.hostname = alternateOriginUrl.hostname === 'localhost'
      ? '127.0.0.1'
      : 'localhost';
    const alternateOriginPage = await context.newPage();
    await alternateOriginPage.goto(alternateOriginUrl.toString(), {
      waitUntil: 'networkidle',
    });
    await waitForFlutterReady(alternateOriginPage);
    await alternateOriginPage.locator('flt-semantics-placeholder').press('Enter');
    await alternateOriginPage.getByText('Welcome to Anki').waitFor({
      timeout: 30000,
    });
    const alternateOriginDatabases = await alternateOriginPage.evaluate(() =>
      indexedDB.databases(),
    );
    if (alternateOriginDatabases.some((database) =>
      database.name === 'anki.collection.sqlite.v1')) {
      throw new Error('Collection storage crossed into a different origin');
    }
    await alternateOriginPage.close();

    const secondTab = await context.newPage();
    await secondTab.goto(baseUrl, { waitUntil: 'networkidle' });
    await waitForFlutterReady(secondTab);
    await secondTab.locator('flt-semantics-placeholder').press('Enter');
    await secondTab.getByText('This profile is already open in another browser tab.').waitFor({
      timeout: 60000,
    });
    await secondTab.close();

    await page.getByRole('button', { name: 'Profiles' }).click();
    await page.getByRole('button', { name: /Add profile/ }).click();
    await page.getByLabel('Profile name').fill('Web Work');
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    await page.getByRole('button', { name: /Web Work/ }).first().click();
    await page.getByRole('button', { name: 'Close' }).click();
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));

    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    const databases = await page.evaluate(() => indexedDB.databases());
    assertCollectionDatabase(databases);
    await page.getByRole('button', { name: 'Open decks' }).click();
    await exerciseDeckSearchJourney(browser);
    await exerciseRapidCollapseJourney(browser);
    await exerciseSavedSearchJourney(browser);
    await exerciseDraftImageJourney(browser);
    // The isolated feature context may have taken browser focus, especially on WebKit.
    await page.bringToFront();
    await exerciseStudyJourney(page);
    await exerciseMixedCsvNoteTypes(browser);
    await page.bringToFront();
    await createDeck(page, 'Before snapshot');
    await page.getByRole('button', { name: 'Preferences' }).click();
    await page.getByText('Browser-local collection snapshots').waitFor();
    await page
      .getByRole('button', { name: /Browser-local collection snapshots/ })
      .press('Enter');
    await page
      .getByRole('group', { name: /Snapshots stay in this browser profile/ })
      .waitFor();
    await page.screenshot({ path: '/tmp/anki-web-backup-history.png' });
    await verifyPortableBackup(page, browser);
    await page.getByRole('button', { name: 'Create backup now' }).press('Enter');
    const localBackup = page.getByText(/^Browser snapshot /).first();
    await localBackup.waitFor({ timeout: 60000 });
    await localBackup.press('Enter');
    await page.getByText('Restore backup?', { exact: true }).waitFor();
    await page.getByRole('button', { name: 'Cancel', exact: true }).press('Enter');
    await backToDeckPicker(page);
    await createDeck(page, 'After snapshot');
    await page.getByRole('button', { name: 'Preferences' }).click();
    await page
      .getByRole('button', { name: /Browser-local collection snapshots/ })
      .press('Enter');
    const mutatedCollectionBackup = page.getByText(/^Browser snapshot /).first();
    await mutatedCollectionBackup.waitFor();
    await mutatedCollectionBackup.press('Enter');
    await page.getByText('Restore backup?', { exact: true }).waitFor();
    await page.getByRole('button', { name: 'Restore', exact: true }).press('Enter');
    await page.waitForFunction(
      () => Object.keys(localStorage).some((key) =>
        key.startsWith('anki.collection.active.') &&
        localStorage.getItem(key)?.startsWith('anki.collection.restore.')),
      { timeout: 60000 },
    );
    const restoredWorkSelection = await page.evaluate(() => {
      const prefix = 'anki.collection.active.';
      const keys = Object.keys(localStorage).filter(key => key.startsWith(prefix));
      const restored = keys.filter(key =>
        localStorage.getItem(key)?.startsWith('anki.collection.restore.'));
      if (restored.length !== 1) {
        throw new Error('Expected exactly one fresh restored-profile selector');
      }
      const result = {
        profileKey: restored[0].slice(prefix.length),
        generation: localStorage.getItem(restored[0]),
      };
      for (const key of keys) localStorage.removeItem(key);
      return result;
    });
    await page.waitForFunction(() => {
      const button = [...document.querySelectorAll('[role="button"]')].find(
        (element) => element.textContent?.includes('Create backup now'),
      );
      return button && button.getAttribute('aria-disabled') !== 'true';
    }, { timeout: 60000 });
    await page.getByText('Backup restored', { exact: true }).last().waitFor({
      state: 'hidden',
      timeout: 30000,
    });
    await backToDeckPicker(page);
    await page.getByRole('button', { name: /Before snapshot/ }).first().waitFor();
    if (await page.getByRole('button', { name: /After snapshot/ }).count()) {
      throw new Error('Restored collection was not active before reload');
    }
    await page.getByRole('button', { name: 'Preferences' }).click();
    await page
      .getByRole('button', { name: /Browser-local collection snapshots/ })
      .press('Enter');
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));
    await page.getByRole('button', { name: 'Open decks' }).click();
    await page.getByRole('button', { name: /Before snapshot/ }).first().waitFor();
    if (await page.getByRole('button', { name: /After snapshot/ }).count()) {
      throw new Error('Restored collection changed after reload');
    }
    await page.getByRole('button', { name: 'Preferences' }).click();
    await page
      .getByRole('button', { name: /Browser-local collection snapshots/ })
      .press('Enter');
    await page.getByText(/^Browser snapshot /).waitFor();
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
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Collection could not be opened').waitFor({
      timeout: 60000,
    });
    await page.getByText(
      'The collection is closed. Reload when browser storage is available to reopen it.',
    ).waitFor({ state: 'hidden' });
    await page.evaluate(() => sessionStorage.removeItem('block-indexeddb'));
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    await exerciseMissingSelectedCollection(page, restoredWorkSelection);
    console.log(JSON.stringify({
      persistedGradeAndCsvImport: true,
      editedNoteExportVerified: true,
      firstRunCreated: true,
      insecureOriginExplained: true,
      collectionStorageIsOriginScoped: true,
      blockedConcurrentProfileTab: true,
      switchedProfile: true,
      reopenedAfterReload: true,
      failureReportedAndRecovered: true,
      restoredCollectionActiveBeforeReload: true,
      restoredGenerationSurvivedLocalStoragePointerRemoval: true,
      missingSelectedGenerationFailsVisibly: true,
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

async function waitForFlutterReady(page) {
  if (browserType !== chromium) {
    // Canvas readback varies by engine. Enable semantics after Flutter paints,
    // then assert the specific screen expected by the caller on each reload.
    await page.waitForFunction(() => window.flutterFrameReady === true,
      null, { timeout: 60000 });
    return;
  }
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

async function createDeck(page, name, { pointerAdd = false } = {}) {
  if (pointerAdd) {
    // Flutter may combine the Add semantics label and tooltip into "Add Add".
    const add = page.getByRole('button', { name: /^Add(?:\s+Add)?$/, disabled: false });
    await add.waitFor();
    if (await add.count() !== 1) throw new Error('Expected one enabled Deck Picker Add');
    await add.click();
  } else {
    await page.getByRole('button', { name: 'Add' }).press('Enter');
  }
  await page.getByRole('button', { name: 'Create deck', exact: true }).press('Enter');
  await page.getByLabel('Deck name').fill(name);
  await page.getByRole('button', { name: 'Create', exact: true }).press('Enter');
  await page.getByRole('button', { name: new RegExp(name) }).first().waitFor({
    timeout: 30000,
  });
}

async function backToDeckPicker(page) {
  await pressSemanticBack(page);
  await page.getByText('Browser-local collection snapshots').waitFor();
  await pressSemanticBack(page);
  await page.getByRole('button', { name: /^Add/ }).first().waitFor();
}

async function pressSemanticBack(page) {
  await page.getByText('Back', { exact: true }).first().evaluate((element) => {
    element.click();
  });
}

function assertCollectionDatabase(databases) {
  if (!databases.some((database) => database.name === 'anki.collection.sqlite.v1')) {
    throw new Error(`missing collection IndexedDB: ${JSON.stringify(databases)}`);
  }
}

// Exercise the actual Flutter semantics surface, including the temporary
// editing element that receives keyboard events only after focus.
async function exerciseStudyJourney(page) {
  const button = name => page.getByRole('button', { name, exact: true });
  const press = name => button(name).press('Enter');
  const typeField = async (name, value) => {
    const input = page.getByRole('textbox', { name, exact: true });
    await input.click();
    // Wait for Flutter to focus this field and process the pointer selection
    // before inserting the replacement as one browser input event.
    const focused = input.and(page.locator(':focus'));
    await focused.waitFor();
    await focused.evaluate(element => new Promise(resolve => {
      requestAnimationFrame(() => requestAnimationFrame(() => {
        element.select();
        resolve();
      }));
    }));
    await page.keyboard.insertText(value);
    await page.waitForFunction(expected => document.activeElement.value === expected, value);
  };
  await createDeck(page, 'Journey');
  await press(/^More actions for Journey/);
  await press('Add card');
  await typeField('Front', 'Journey question');
  await typeField('Back', 'Original answer');
  await button('Save').click();
  await page.getByRole('button', { name: 'Save', exact: true, disabled: false }).waitFor();
  await button('Cancel').last().click();
  await button(/^Journey New: 1/).waitFor();
  await press(/^More actions for Journey/);
  await press('Browse cards');
  // The deck already scopes this row. A second search can clear selection
  // asynchronously. The two-note flow below exercises search explicitly.
  await button(/^Sort field: Journey question/).waitFor();
  await press(/^Select all results/);
  await press(/^Edit selected/);
  console.log('V9 select all and edit selected');
  await page.getByRole('heading', { name: 'Edit note' }).waitFor();
  await typeField('Back', 'Revised answer');
  await button('Save').click();
  await button(/^Undo note edit/).waitFor();
  await press('Back');
  await press(/^Study Journey/);
  await page.getByText('Journey question', { exact: true }).waitFor();
  await button('Show answer').click();
  await page.getByText('Journey question Revised answer', { exact: true }).waitFor();
  const beforeGood = await button('Good').evaluate(element => {
    const now = new Date();
    const describe = node => ({
      role: node.getAttribute('role'),
      label: node.getAttribute('aria-label'),
      description: node.getAttribute('aria-describedby'),
      text: node.textContent.trim().slice(0, 500),
    });
    const grouping = [];
    for (let node = element, depth = 0; node && depth < 4; node = node.parentElement, depth++) {
      grouping.push({
        ...describe(node),
        children: [...node.children].slice(0, 16).map(describe),
      });
    }
    return {
      iso: now.toISOString(),
      hour: now.getHours(),
      offset: now.getTimezoneOffset(),
      timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
      ratingControl: grouping,
    };
  });
  console.log('Journey Good browser clock and rating control:', JSON.stringify(beforeGood));
  // Allow an hour of elapsed-run slack at either edge of the initial daytime
  // choice, while still rejecting a clock anywhere near the rollover.
  if (beforeGood.hour < 7 || beforeGood.hour > 20) {
    throw new Error('Journey Good expected daytime browser clock: ' + JSON.stringify(beforeGood));
  }
  await button('Good').click();
  await button('Good').waitFor({ state: 'hidden' });
  await press('Back');
  await button(/^Journey New: 0 Learning: 1 Due: 0/).waitFor();

  await page.bringToFront();
  await press(/^More actions for Journey/);
  await press('Export deck');
  const exportOptions = page.getByRole('alertdialog').filter({
    has: page.getByText('Export deck', { exact: true }),
  });
  await exportOptions.waitFor({ state: 'visible' });
  await press(/^Export format/);
  const plainTextOption = page.getByRole('menuitem', { name: /Notes in plain text/ });
  await plainTextOption.click();
  await plainTextOption.waitFor({ state: 'hidden' });
  const selectedFormat = exportOptions.getByRole('button', {
    name: /^Export format\s+Notes in plain text \(\.txt\)$/,
    expanded: false,
  });
  await selectedFormat.waitFor({ state: 'visible' });
  const exportButton = exportOptions.getByRole('button', {
    name: 'Export', exact: true, disabled: false,
  });
  await exportButton.waitFor({ state: 'visible' });
  await exportButton.click();
  await exportOptions.waitFor({ state: 'hidden' });
  const ready = page.getByRole('alertdialog').filter({
    has: page.getByText('Export ready', { exact: true }),
  });
  await ready.waitFor({ state: 'visible' });
  const saveButton = ready.getByRole('button', {
    name: 'Save', exact: true, disabled: false,
  });
  await saveButton.waitFor({ state: 'visible' });
  const [download] = await Promise.all([
    page.waitForEvent('download'),
    saveButton.click(),
  ]);
  const text = await require('node:fs/promises').readFile(await download.path(), 'utf8');
  if (!text.includes('Journey question\tRevised answer') || text.includes('Original answer')) {
    throw new Error('Downloaded notes did not contain the edited answer');
  }

  async function reopenDecks() {
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor();
    await button('Open decks').click();
  }
  // Inspect the actual revlog before importing another new card. A learning
  // count alone would also pass if the wrong rating had been recorded.
  await reopenDecks();
  await press(/^Study Journey/);
  await page.getByText('Journey question', { exact: true }).waitFor();
  await press('Card information actions');
  await page.getByRole('menuitem', { name: 'Card info', exact: true }).click();
  const history = page.getByText(/Rating:/);
  await history.first().waitFor();
  const ratings = (await history.allTextContents()).join(' ').match(/Rating: [0-9]+/g);
  if (ratings?.length !== 1 || ratings[0] !== 'Rating: 3') {
    throw new Error('Expected exactly one persisted Good rating, got ' + JSON.stringify(ratings));
  }
  await button('Back').click();
  await button('Show answer').waitFor();
  await button(/^Back/).click();
  await button(/^Journey New: 0 Learning: 1 Due: 0/).waitFor();

  await press(/^Add/);
  const [chooser] = await Promise.all([
    page.waitForEvent('filechooser'),
    button('Import').click(),
  ]);
  await chooser.setFiles({
    name: 'journey.csv', mimeType: 'text/csv',
    buffer: Buffer.from('Imported question,Imported answer\n'),
  });
  await button('Delimiter Comma').waitFor();
  await button('Import').click();
  await button(/^Journey New: 1 Learning: 1 Due: 0/).waitFor();
  await reopenDecks();
  await button(/^Journey New: 1 Learning: 1 Due: 0/).waitFor();
  await press(/^More actions for Journey/);
  await press('Browse cards');
  const imported = button(/^Sort field: Imported question/);
  await imported.waitFor();
  const edited = button(/^Sort field: Journey question/);
  await edited.waitFor();
  await typeField('Search cards', 'Imported');
  await button(/^Search( Search)?$/).click();
  await edited.waitFor({ state: 'hidden' });
  await imported.waitFor();
  await typeField('Search cards', 'question');
  await button(/^Search( Search)?$/).click();
  await edited.waitFor();
  await imported.waitFor();
  await typeField('Search cards', 'Revised');
  await page.keyboard.press('Enter');
  await imported.waitFor({ state: 'hidden' });
  await button(/^Sort field: Journey question/).waitFor();
  await press('Back');
  // The outgoing Browser also exposes Add. Wait for Deck Picker before
  // targeting the menu so Enter cannot open the Browser note editor.
  await button(/^Journey New: 1 Learning: 1 Due: 0/).waitFor();
}
// Real chooser → editor → persisted profile-local IndexedDB media.
// A01-03: isolated real Deck Picker, trusted rapid pointer inputs,
// observed IndexedDB transaction receipts, and independent portable copies.
async function exerciseRapidCollapseJourney(browser) {
  const context = await flutterContext(browser);
  const assert = require('node:assert/strict');
  const fs = require('node:fs/promises');
  const path = require('node:path');
  const { execFileSync } = require('node:child_process');
  const dir = await fs.mkdtemp(path.join(require('node:os').tmpdir(), 'anki-a01-03-'));
  const parent = 'A01 Rapid Parent';
  const middle = 'Rapid Middle';
  const leaf = 'Rapid Leaf';
  const control = 'A01 Rapid Control';
  const child = 'Rapid Control Leaf';
  const names = [parent, control];
  const errors = [];
  let page;
  await context.addInitScript(() => {
    // Transparent observation only. The original native write transaction is
    // returned unchanged, with no additional request or mutation in its scope.
    const transaction = IDBDatabase.prototype.transaction;
    const stats = { started: 0, complete: 0, aborted: 0, active: 0 };
    window.a0103Vfs = stats;
    let receipt = null;
    const tick = () => ++receipt.serial;
    const requestResult = request => new Promise((resolve, reject) => {
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const openExisting = name => new Promise((resolve, reject) => {
      const request = indexedDB.open(name);
      let failed = false;
      const timer = setTimeout(() => {
        failed = true;
        reject(new Error('A01-03 existing database timed out: ' + name));
      }, 10000);
      const fail = error => {
        clearTimeout(timer);
        failed = true;
        reject(error);
      };
      request.onupgradeneeded = () => request.transaction.abort();
      request.onblocked = () => fail(new Error('A01-03 existing database blocked: ' + name));
      request.onsuccess = () => {
        clearTimeout(timer);
        if (failed) request.result.close();
        else resolve(request.result);
      };
      request.onerror = () => fail(request.error);
    });
    const toBase64 = async value => {
      const raw = value instanceof Blob ? await value.arrayBuffer() : value;
      if (!(raw instanceof ArrayBuffer)) throw new Error('Non-binary actual VFS block');
      const bytes = new Uint8Array(raw);
      if (bytes.length !== 4096) throw new Error('Unexpected actual VFS block length');
      return btoa(String.fromCharCode(...bytes));
    };
    // All four requests are queued synchronously in ONE native readonly
    // transaction over both stores. The complete callback starts this before
    // returning to the app's later oncomplete listener (pinned sqlite3 VFS).
    function snapshot(database, record) {
      if (database.version !== 1 || database.objectStoreNames.length !== 2 ||
          !database.objectStoreNames.contains('files') ||
          !database.objectStoreNames.contains('blocks')) {
        throw new Error('Unexpected actual pinned VFS store schema');
      }
      const read = transaction.call(database, ['files', 'blocks'], 'readonly');
      record.snapshotCreated = tick();
      const files = read.objectStore('files'), blocks = read.objectStore('blocks');
      if (!files.autoIncrement || !files.indexNames.contains('fileName') ||
          files.index('fileName').keyPath !== 'name' || !files.index('fileName').unique ||
          blocks.keyPath !== null) {
        throw new Error('Unexpected actual pinned VFS file index/block key schema');
      }
      const requestFiles = files.getAll(), requestFileKeys = files.getAllKeys();
      const requestBlocks = blocks.getAll(), requestBlockKeys = blocks.getAllKeys();
      return new Promise((resolve, reject) => {
        const timer = setTimeout(() => {
          // Only the observer's own readonly transaction, never the app's.
          try { read.abort(); } catch (_) {}
          reject(new Error('Actual readonly snapshot timed out'));
        }, 10000);
        const fail = error => {
          clearTimeout(timer);
          reject(error);
        };
        read.addEventListener('abort', () => fail(read.error), { once: true });
        read.addEventListener('error', () => fail(read.error), { once: true });
        read.addEventListener('complete', () => {
          try {
            record.snapshotComplete = tick();
            const entries = requestFiles.result, fileKeys = requestFileKeys.result;
            const values = requestBlocks.result, blockKeys = requestBlockKeys.result;
            if (entries.length !== fileKeys.length || values.length !== blockKeys.length ||
                entries.length > 4 || values.length > 4 * 2048) {
              throw new Error('Actual VFS key/value cardinality or synthetic size mismatch');
            }
            // Conversion is after native snapshot completion, never before
            // creation; the results belong to that exact readonly tx.
            Promise.all(values.map(toBase64)).then(encoded => {
              clearTimeout(timer);
              resolve({
                files: entries.map((entry, i) => ({
                  id: fileKeys[i], name: entry.name, length: entry.length,
                })),
                blocks: encoded.map((value, i) => ({ key: blockKeys[i], value })),
              });
            }, fail);
          } catch (error) {
            fail(error);
          }
        }, { once: true });
      });
    }
    const defaultKey = 'ZGVmYXVsdA';
    const defaultDatabase = 'anki.collection.sqlite.v1';
    const backupName = 'anki.collection.backups.' + defaultKey;
    const legacyKey = 'anki.collection.active.' + defaultKey;
    async function selection() {
      const roster = (await indexedDB.databases()).map(entry => entry.name);
      let selected = null, selectedPresent = false, media = null;
      if (roster.includes(backupName)) {
        const database = await openExisting(backupName);
        try {
          const read = transaction.call(database, 'metadata', 'readonly');
          const done = new Promise((resolve, reject) => {
            read.addEventListener('complete', resolve, { once: true });
            read.addEventListener('abort', () => reject(read.error), { once: true });
            read.addEventListener('error', () => reject(read.error), { once: true });
          });
          const store = read.objectStore('metadata');
          const result = await Promise.all([
            requestResult(store.count('active-generation')),
            requestResult(store.get('active-generation')),
            requestResult(store.get('active-media')),
            done,
          ]);
          selectedPresent = result[0] === 1;
          if (result[0] > 1) throw new Error('Non-unique default generation');
          selected = result[1] ?? null;
          media = result[2] ?? null;
        } finally {
          database.close();
        }
      }
      const legacy = localStorage.getItem(legacyKey);
      // This is a freshly onboarded default profile, not a restore test.
      // Require its real selector and legacy mirror to point to the known
      // default database or be absent; never guess a restored generation.
      const active = selected ?? legacy ?? defaultDatabase;
      if (active !== defaultDatabase ||
          (legacy !== null && legacy !== defaultDatabase) ||
          !roster.includes(defaultDatabase)) {
        throw new Error('Unexpected active generation: ' + JSON.stringify({ selected, legacy, roster }));
      }
      const mediaName = media ?? 'anki.collection.media.v1.' + defaultKey;
      const mediaBase = 'anki.collection.media.v1.' + defaultKey;
      if (typeof mediaName !== 'string' ||
          (mediaName !== mediaBase && !mediaName.startsWith(mediaBase + '.'))) {
        throw new Error('Unexpected active media generation');
      }
      return { selectedPresent, selected, legacy, database: defaultDatabase, mediaName };
    }
    window.a0103Receipt = {
      async arm() {
        if (receipt?.armed || stats.active !== 0) throw new Error('Actual VFS not idle before receipt');
        const selected = await selection();
        receipt = { selected, armed: false, serial: 0, records: [], errors: [], pending: 0 };
        const before = { ...stats };
        const database = await openExisting(selected.database);
        try {
          const record = {};
          const baseline = await snapshot(database, record);
          if (stats.active !== 0 || stats.started !== before.started ||
              stats.complete !== before.complete || stats.aborted !== before.aborted) {
            throw new Error('Actual VFS changed while reading pre-burst baseline');
          }
          receipt.armed = true;
          return { selected, baseline, order: record };
        } finally {
          database.close();
        }
      },
      // Firefox's real native input transport can span a full reload between
      // pairs. Hold genuine overlapping IndexedDB readonly scope, not an app
      // callback, result, response or DOM timer. This is a storage-contention
      // control for the same real mouse gesture regression tested natively.
      async beginHold(mainFile) {
        if (!receipt?.armed || receipt.hold || stats.active !== 0 ||
            receipt.records.length !== 0) {
          throw new Error('Actual readonly contention admission not idle');
        }
        const group = receipt;
        const database = await openExisting(group.selected.database);
        let read;
        try {
          read = transaction.call(database, ['files', 'blocks'], 'readonly');
        } catch (error) {
          database.close();
          throw error;
        }
        const scopes = Array.from(read.objectStoreNames);
        const record = {
          opened: tick(), firstRead: null, lastRead: null, count: 0,
          released: null, completed: null, releaseReason: null,
          pointerSerials: [], scopes, mode: read.mode, file: mainFile,
          initialComplete: stats.complete,
        };
        let readyResolve, readyReject, doneResolve;
        const ready = new Promise((resolve, reject) => {
          readyResolve = resolve; readyReject = reject;
        });
        const done = new Promise(resolve => { doneResolve = resolve; });
        let stopped = false;
        let failed = false;
        const deadline = performance.now() + 8000;
        function fail(error) {
          if (failed) return;
          failed = true;
          stopped = true;
          group.errors.push('Actual readonly contention failed: ' + String(error));
          readyReject(error);
          // Abort only our own actual readonly transaction, never the app.
          try { read.abort(); } catch (_) {}
        }
        const timer = setTimeout(() => fail(new Error('Readonly hold deadline exceeded')), 8000);
        function complete(aborted) {
          clearTimeout(timer);
          record.completed = tick();
          record.aborted = aborted;
          database.close();
          if (record.released === null || aborted) {
            group.errors.push('Actual readonly contention ended before valid release or aborted');
            readyReject(new Error('Actual readonly hold did not settle normally'));
          }
          doneResolve(record);
        }
        group.hold = {
          record, done,
          release(reason, valid) {
            if (record.released !== null) return;
            record.released = tick();
            record.releaseReason = reason;
            stopped = true;
            if (!valid || record.completed !== null ||
                stats.complete !== record.initialComplete ||
                !group.records.some(write => write.registered > record.opened &&
                  write.registered < record.released && write.writeComplete === null)) {
              group.errors.push('No proven actual overlapping app write held through all pointer pairs');
            }
          },
        };
        read.addEventListener('complete', () => complete(false), { once: true });
        read.addEventListener('abort', () => complete(true), { once: true });
        read.addEventListener('error', () => fail(read.error), { once: true });
        if (read.mode !== 'readonly' || scopes.length !== 2 ||
            !scopes.includes('files') || !scopes.includes('blocks') ||
            !Number.isSafeInteger(mainFile.id) || mainFile.id <= 0 ||
            !['profiles/ZGVmYXVsdA/collection.anki2',
              '/profiles/ZGVmYXVsdA/collection.anki2'].includes(mainFile.name)) {
          fail(new Error('Actual exact file/readonly scope mismatch'));
        } else {
          const store = read.objectStore('files');
          function readAgain() {
            // The transaction stays active only through actual native read
            // requests queued in its own success handlers. No write request,
            // artificial app acknowledgement or deliberate sleep is used.
            if (stopped) return;
            if (performance.now() >= deadline || record.count >= 8192) {
              fail(new Error('Actual readonly request bound exceeded'));
              return;
            }
            try {
              const request = store.get(mainFile.id);
              request.onerror = () => fail(request.error);
              request.onsuccess = () => {
                const value = request.result;
                if (!value || value.name !== mainFile.name || value.length !== mainFile.length) {
                  fail(new Error('Actual readonly file identity changed'));
                  return;
                }
                record.count++;
                record.lastRead = tick();
                if (record.firstRead === null) {
                  record.firstRead = record.lastRead;
                  // The first real successful request proves this actual
                  // readonly transaction is active before input admission.
                  if (stats.active !== 0 || group.records.length !== 0) {
                    fail(new Error('Actual app write preceded held readonly admission'));
                    return;
                  }
                  readyResolve({ opened: record.opened, firstRead: record.firstRead });
                }
                readAgain();
              };
            } catch (error) {
              fail(error);
            }
          }
          readAgain();
        }
        return ready;
      },
      markHeldPointer(event) {
        const hold = receipt?.hold;
        if (!hold) throw new Error('No actual readonly hold for pointer');
        const serial = tick();
        hold.record.pointerSerials.push({
          serial, phase: event.phase, expected: event.expected, time: event.time,
          trusted: event.trusted, writeCompletions: stats.complete,
        });
        return serial;
      },
      releaseHold(reason, valid) { receipt?.hold?.release(reason, valid); },
      async finishHold() { return receipt?.hold ? receipt.hold.done : null; },
      status() {
        return { pending: receipt?.pending ?? 0, errors: receipt?.errors ?? [] };
      },
      async finish() {
        if (!receipt?.armed || receipt.pending !== 0 || stats.active !== 0) {
          throw new Error('Incomplete actual receipt queue');
        }
        receipt.armed = false;
        const stopped = { ...stats };
        const afterSelection = await selection();
        if (stats.active !== 0 || stats.started !== stopped.started ||
            stats.complete !== stopped.complete || stats.aborted !== stopped.aborted) {
          throw new Error('Actual VFS changed during final readonly owner observation');
        }
        return { selected: receipt.selected, afterSelection,
          records: receipt.records, errors: receipt.errors,
          hold: receipt.hold?.record ?? null };
      },
    };
    IDBDatabase.prototype.transaction = function(...args) {
      const result = transaction.apply(this, args);
      if (result.mode !== 'readwrite') return result;
      const names = Array.from(result.objectStoreNames);
      if (receipt?.armed &&
          (this.name === receipt.selected.mediaName || this.name === backupName)) {
        receipt.errors.push('Unexpected actual media/selector write during collapse burst: ' + this.name);
      }
      if (this.name === defaultDatabase && names.some(name => name === 'files' || name === 'blocks')) {
        stats.started++;
        stats.active++;
        const group = receipt?.armed ? receipt : null;
        let record = null;
        if (group) {
          const previous = group.records[group.records.length - 1];
          record = { registered: tick(), writeComplete: null, snapshotCreated: null,
            snapshotComplete: null, state: null, stores: names };
          if (names.length !== 2 || !names.includes('files') || !names.includes('blocks') ||
              (previous && previous.snapshotCreated === null)) {
            group.errors.push('Actual write registered before preceding atomic snapshot or wrong stores');
          }
          group.records.push(record);
        }
        const database = this;
        result.addEventListener('complete', () => {
          stats.complete++; stats.active--;
          if (!group) return;
          record.writeComplete = tick();
          group.pending++;
          try {
            // CRITICAL: create readonly transaction synchronously here,
            // before the app receives this actual write completion.
            snapshot(database, record).then(state => {
              record.state = state;
            }, error => {
              group.errors.push('Actual atomic snapshot failed: ' + String(error));
            }).finally(() => { group.pending--; });
          } catch (error) {
            group.errors.push('Actual atomic snapshot admission failed: ' + String(error));
            group.pending--;
          }
        }, { once: true });
        result.addEventListener('abort', () => {
          stats.aborted++; stats.active--;
          if (group) group.errors.push('Actual VFS write aborted');
        }, { once: true });
      }
      return result;
    };
  });
  const action = name => page.getByRole('button', {
    name: new RegExp('^' + name + '(?:\\s+' + name + ')?$'), disabled: false,
  });
  const study = name => action('Study ' + name);
  const toggle = (name, collapsed) =>
    action((collapsed ? 'Expand ' : 'Collapse ') + name);
  const sample = locator => locator.evaluateAll(nodes => ({
    count: nodes.length,
    visible: nodes.filter(node => {
      const r = node.getBoundingClientRect();
      const style = getComputedStyle(node);
      return node.isConnected && r.width > 0 && r.height > 0 &&
        style.display !== 'none' && style.visibility !== 'hidden' &&
        style.visibility !== 'collapse';
    }).length,
  }));
  const one = s => s.count === 1 && s.visible === 1;
  async function stable(observe, accept, label) {
    const deadline = Date.now() + 30000;
    let previous = null, last = null, timer;
    try {
      return await Promise.race([
        (async () => {
          while (Date.now() < deadline) {
            await page.evaluate(() => new Promise(resolve => requestAnimationFrame(resolve)));
            last = await observe();
            const signature = JSON.stringify(last);
            if (accept(last)) {
              if (signature === previous) return last;
              previous = signature;
            } else previous = null;
          }
          throw new Error(label + ': no stable actual semantics: ' + JSON.stringify(last));
        })(),
        new Promise((_, reject) => {
          timer = setTimeout(() => reject(new Error(
            label + ': no stable actual semantics: ' + JSON.stringify(last),
          )), 30000);
        }),
      ]);
    } finally { clearTimeout(timer); }
  }
  async function unique(locator, label) {
    await stable(() => sample(locator), one, label);
    return locator;
  }
  async function openPage(first) {
    page = await context.newPage();
    page.on('pageerror', error => errors.push(error.stack || error.message));
    await page.setViewportSize({ width: 1280, height: 1100 });
    await page.bringToFront();
    await page.goto(baseUrl, { waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    if (first) await (await unique(action('Set up Anki'), 'set up')).click();
    await unique(page.getByText('Active profile: Default', { exact: true }), 'isolated actual profile');
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));
    await (await unique(action('Open decks'), 'Open decks')).click();
    await unique(page.getByText('Decks', { exact: true }), 'actual Deck Picker');
  }
  async function ensureExpanded(name) {
    const state = await stable(async () => ({
      expand: await sample(toggle(name, true)),
      collapse: await sample(toggle(name, false)),
    }), s => (one(s.expand) && s.collapse.count === 0) ||
        (one(s.collapse) && s.expand.count === 0), 'exclusive action ' + name);
    if (one(state.expand)) await toggle(name, true).click();
    await unique(toggle(name, false), 'expanded ' + name);
  }
  async function add(full, leafName, ancestor = null) {
    await (await unique(action('Add'), 'add deck')).click();
    await (await unique(action('Create deck'), 'create deck')).press('Enter');
    await page.getByLabel('Deck name', { exact: true }).fill(full);
    const submit = await unique(action('Create'), 'confirm creation');
    await submit.press('Enter');
    await submit.waitFor({ state: 'hidden', timeout: 30000 });
    if (ancestor !== null) await ensureExpanded(ancestor);
    await unique(study(leafName), 'actual created deck ' + leafName);
  }
  async function verifyView(expected) {
    await stable(async () => ({
      parent: await sample(toggle(parent, expected[parent])),
      oppositeParent: await sample(toggle(parent, !expected[parent])),
      control: await sample(toggle(control, expected[control])),
      oppositeControl: await sample(toggle(control, !expected[control])),
      middle: await sample(study(middle)), leaf: await sample(study(leaf)),
      child: await sample(study(child)),
    }), s => one(s.parent) && s.oppositeParent.count === 0 &&
        one(s.control) && s.oppositeControl.count === 0 &&
        (expected[parent] ? s.middle.count === 0 && s.leaf.count === 0 :
          one(s.middle) && one(s.leaf)) &&
        (expected[control] ? s.child.count === 0 : one(s.child)),
    'actual exclusive collapse controls and children');
    if (!expected[parent]) {
      const boxes = await Promise.all([parent, middle, leaf].map(name => study(name).boundingBox()));
      assert(boxes.every(Boolean) && boxes[0].y < boxes[1].y && boxes[1].y < boxes[2].y);
    }
    if (!expected[control]) {
      const boxes = await Promise.all([control, child].map(name => study(name).boundingBox()));
      assert(boxes.every(Boolean) && boxes[0].y < boxes[1].y);
    }
  }
  async function rapidBurst(burst, expected, portableBaseline, burstIndex) {
    await verifyView(expected);
    const starting = { ...expected };
    const controls = [];
    for (const name of names) {
      const locator = await unique(toggle(name, expected[name]), 'actual enabled ' + name);
      const handle = await locator.elementHandle();
      const box = await handle.boundingBox();
      assert(box && box.width > 0 && box.height > 0);
      controls.push({ name, handle, box });
    }
    const before = await stable(() => page.evaluate(() => ({ ...window.a0103Vfs })),
      s => s.active === 0, 'previous actual VFS writes settled');
    const armed = await page.evaluate(() => window.a0103Receipt.arm());
    const holding = browserType === firefox && burst.length > 1;
    const observer = await page.evaluateHandle(({ controls, burst, holding }) => {
      const events = [];
      const bounds = element => {
        const r = element.getBoundingClientRect();
        return [r.left, r.top, r.width, r.height];
      };
      const sameBounds = (a, b) => a.every((value, i) => value === b[i]);
      const containsPoint = (rect, x, y) => rect[2] > 0 && rect[3] > 0 &&
        x >= rect[0] && x <= rect[0] + rect[2] &&
        y >= rect[1] && y <= rect[1] + rect[3];
      const labelOf = element => element.getAttribute('aria-label') ?? element.textContent;
      const initial = controls.map(({ name, handle, box }) => ({
        name, element: handle, label: labelOf(handle),
        rect: bounds(handle),
        view: handle.closest('flutter-view'),
        expectedPoint: [box.x + box.width / 2, box.y + box.height / 2],
      }));
      const view = initial[0].view;
      if (!view || !initial.every(c => c.view === view)) {
        throw new Error('Actual collapse controls do not share one Flutter view');
      }
      const glassPanes = Array.from(view.children).filter(
        element => element.localName === 'flt-glass-pane',
      );
      if (glassPanes.length !== 1) {
        throw new Error('Expected unique direct Flutter rendering host');
      }
      const glass = glassPanes[0];
      const isOriginal = (node, target) => node instanceof Element &&
        (node === target.element || target.element.contains(node));
      const isSurface = node => node instanceof Element &&
        (node === view || node === glass || glass.contains(node));
      const isCompetingControl = (node, target) => node instanceof Element &&
        !isOriginal(node, target) && node.getAttribute('aria-disabled') !== 'true' &&
        node.matches('button,[role="button"],[flt-tappable]');
      const describe = node => {
        if (!(node instanceof Element)) return { node: node?.constructor?.name ?? null };
        return {
          tag: node.localName, id: node.id || null,
          role: node.getAttribute('role'), label: node.getAttribute('aria-label'),
          tappable: node.hasAttribute('flt-tappable'),
          pointerEvents: getComputedStyle(node).pointerEvents,
          rect: bounds(node),
          text: (node.textContent ?? '').slice(0, 300),
          children: Array.from(node.children).slice(0, 12).map(child => ({
            tag: child.localName, id: child.id || null,
            role: child.getAttribute('role'),
            text: (child.textContent ?? '').slice(0, 160),
          })),
          attributes: Array.from(node.attributes).slice(0, 24).map(
            attr => [attr.name, attr.value.slice(0, 300)],
          ),
          overflow: [getComputedStyle(node).overflowX, getComputedStyle(node).overflowY],
        };
      };
      function onPointer(event) {
        const expected = burst[Math.floor(events.length / 2)];
        const target = initial.find(c => c.name === expected);
        const current = initial.every(({ element, label, rect, view: owner }) =>
          element.isConnected && element.closest('flutter-view') === owner &&
          labelOf(element) === label && element.getAttribute('aria-disabled') !== 'true' &&
          sameBounds(bounds(element), rect));
        const route = event.composedPath();
        const exactTarget = !!target && route.includes(target.element);
        const point = [event.clientX, event.clientY];
        const hitStack = document.elementsFromPoint(...point);
        const top = document.elementFromPoint(...point);
        const hit = !!target && containsPoint(target.rect, ...point) &&
          point.every((value, i) => Math.abs(value - target.expectedPoint[i]) <= 1) &&
          initial.filter(c => containsPoint(c.rect, ...point)).length === 1;
        const actualSurface = route[0] === view || route.includes(glass);
        const surfaceVisible = glass.isConnected && glass.parentElement === view &&
          containsPoint(bounds(glass), ...point) &&
          getComputedStyle(glass).visibility !== 'hidden' &&
          getComputedStyle(glass).display !== 'none';
        const topMatches = !!target && top === hitStack[0] &&
          (isOriginal(top, target) || isSurface(top));
        const competing = !!target && route.some(node => isCompetingControl(node, target));
        // Pinned Flutter PointerBinding receives coordinate pointer events at
        // this exact flutter-view root and forwards them to the framework;
        // the alternate exact semantic target routes via SemanticsAction.tap.
        // Neither an arbitrary node in the view nor geometry alone suffices.
        const rawViewTarget = !!target && !exactTarget && route.includes(view) &&
          actualSurface && surfaceVisible && topMatches && !competing;
        // Pinned semantics.dart gives a noninteractive defer leaf pointer
        // events:auto. PointerBinding forwards such a non-flt-tappable
        // native pointer to the same Flutter view's framework coordinate
        // route. Only the exact observed full-view, empty leaf shape is
        // eligible, and only with independent per-commit SQLite receipts.
        const noninteractiveOverlay = node => node instanceof Element &&
          !node.matches('button,a,input,select,textarea,[contenteditable],[role],[flt-tappable],[aria-modal="true"]') &&
          !node.querySelector('flt-semantics,button,a,input,select,textarea,[contenteditable],[role],[flt-tappable]') &&
          !['auto', 'scroll'].includes(getComputedStyle(node).overflowX) &&
          !['auto', 'scroll'].includes(getComputedStyle(node).overflowY);
        const semanticsHost = target?.element.closest('flt-semantics-host');
        const overlayPath = route.slice(0, route.indexOf(semanticsHost));
        // A Flutter host wrapper may have no own layout box. The pinned
        // DomManager listens on the owning flutter-view and places actual
        // rendering in the OPEN shadow root of its direct glass host. Prove
        // the visible current render leaf at the actual pointer coordinate,
        // not the layout box of a non-rendering wrapper.
        const currentGlasses = Array.from(view.children).filter(
          node => node.localName === 'flt-glass-pane',
        );
        const shadow = glass.shadowRoot;
        const sceneHosts = shadow ? Array.from(shadow.children).filter(
          node => node.localName === 'flt-scene-host',
        ) : [];
        const sceneHost = sceneHosts.length === 1 ? sceneHosts[0] : null;
        const scenes = sceneHost ? Array.from(sceneHost.children).filter(
          node => node.localName === 'flt-scene',
        ) : [];
        const scene = scenes.length === 1 ? scenes[0] : null;
        const cssVisible = node => {
          if (!(node instanceof Element) || !node.isConnected) return false;
          const css = getComputedStyle(node);
          return css.display !== 'none' && css.visibility === 'visible' &&
            Number(css.opacity) > 0;
        };
        const renderVisible = canvas => {
          if (!(canvas instanceof HTMLCanvasElement) || canvas.width <= 0 ||
              canvas.height <= 0 || !containsPoint(bounds(canvas), ...point)) return false;
          for (let node = canvas; node; node = node.parentElement) {
            if (!cssVisible(node)) return false;
            if (node === sceneHost) return true;
          }
          return false;
        };
        const canvases = scene ? Array.from(scene.querySelectorAll('canvas')) : [];
        const coveringCanvases = canvases.filter(renderVisible);
        const renderChecks = {
          owningView: cssVisible(view) && containsPoint(bounds(view), ...point),
          exactGlass: currentGlasses.length === 1 && currentGlasses[0] === glass &&
            glass.parentElement === view && cssVisible(glass),
          openShadow: !!shadow && shadow.host === glass && shadow.mode === 'open',
          exactSceneHost: !!sceneHost && sceneHost.parentNode === shadow && cssVisible(sceneHost),
          exactCurrentScene: !!scene && scene.parentElement === sceneHost && cssVisible(scene),
          coveringRenderLeaf: coveringCanvases.length > 0,
        };
        const describeRender = node => {
          if (!(node instanceof Element)) return null;
          const css = getComputedStyle(node);
          return { tag: node.localName, rect: bounds(node), connected: node.isConnected,
            display: css.display, visibility: css.visibility, opacity: css.opacity,
            position: css.position, pointerEvents: css.pointerEvents,
            children: Array.from(node.children).slice(0, 12).map(child => child.localName) };
        };
        const isElement = top instanceof Element;
        const topStyle = isElement ? getComputedStyle(top) : null;
        const fullLeafChecks = {
          targetAndHost: !!target && !!semanticsHost,
          originalCurrentAndHit: current && hit && !exactTarget && !rawViewTarget && !competing,
          sameActualRoot: route.includes(view) && route.includes(semanticsHost),
          actualTop: top === hitStack[0] && route[0] === top,
          exactLeaf: isElement && top.localName === 'flt-semantics' &&
            /^flt-semantic-node-\d+$/.test(top.id),
          exactOwner: isElement && top.closest('flutter-view') === view &&
            top.closest('flt-semantics-host') === semanticsHost &&
            semanticsHost?.parentElement === view,
          emptyLeaf: isElement && top.getAttribute('aria-label') === null &&
            top.textContent === '' && top.childElementCount === 0 &&
            Array.from(top.attributes).every(attr => attr.name === 'id' || attr.name === 'style'),
          fullViewRect: isElement && sameBounds(bounds(top), bounds(view)),
          exactLeafStyle: !!topStyle && topStyle.pointerEvents === 'auto' &&
            topStyle.position === 'absolute' && topStyle.zIndex === '2' &&
            topStyle.overflowX === 'visible' && topStyle.overflowY === 'visible',
          noninteractiveLeaf: isElement && noninteractiveOverlay(top),
          originalDirectlyBelow: !!target && hitStack[1] === target.element,
          exactAncestorPath: overlayPath.length === 3 &&
            overlayPath.slice(1).every(node => node instanceof Element &&
              node.localName === 'flt-semantics' &&
              sameBounds(bounds(node), bounds(view)) &&
              getComputedStyle(node).pointerEvents === 'none' &&
              !node.matches('button,a,input,select,textarea,[contenteditable],[role],[flt-tappable],[aria-modal="true"]') &&
              !['auto', 'scroll'].includes(getComputedStyle(node).overflowX) &&
              !['auto', 'scroll'].includes(getComputedStyle(node).overflowY)),
        };
        const fullViewRawTarget = Object.values(renderChecks).every(Boolean) &&
          Object.values(fullLeafChecks).every(Boolean);
        events.push({
          expected, phase: event.type, trusted: event.isTrusted,
          pointerId: event.pointerId, pointerType: event.pointerType,
          button: event.button, buttons: event.buttons, time: event.timeStamp,
          current, exactTarget, rawViewTarget, hit, topMatches, competing,
          fullViewRawTarget, fullLeafChecks, renderChecks,
          render: {
            legacySurfaceVisible: surfaceVisible,
            root: describeRender(view), glass: describeRender(glass),
            shadowMode: shadow?.mode ?? null,
            shadowChildren: shadow ? Array.from(shadow.children).slice(0, 12).map(node => node.localName) : [],
            sceneHost: describeRender(sceneHost), scene: describeRender(scene),
            canvasCount: canvases.length, coveringCanvasCount: coveringCanvases.length,
            canvases: canvases.slice(0, 16).map(canvas => ({
              ...describeRender(canvas), width: canvas.width, height: canvas.height,
              coversActualPoint: coveringCanvases.includes(canvas),
            })),
          },
          point, rect: target?.rect,
          target: describe(route[0]), top: describe(top),
          path: route.slice(0, 16).map(describe),
          hitStack: hitStack.slice(0, 12).map(describe),
          controls: initial.map(c => ({
            name: c.name, rect: bounds(c.element), connected: c.element.isConnected,
            label: labelOf(c.element), pointerEvents: getComputedStyle(c.element).pointerEvents,
          })),
          vfs: { ...window.a0103Vfs },
        });
        if (holding) {
          const observed = events[events.length - 1];
          observed.holdSerial = window.a0103Receipt.markHeldPointer(observed);
          if (events.length === burst.length * 2) {
            // Last genuine pointer-up has reached the actual owning document.
            // Stop extending our real readonly transaction now, without
            // delaying or intercepting this event's normal downstream route.
            const valid = burst.every((name, i) => {
              const down = events[2 * i], up = events[2 * i + 1];
              const validEvent = (event, phase, buttons) =>
                event.expected === name && event.phase === phase &&
                event.trusted && event.pointerType === 'mouse' && event.button === 0 &&
                event.buttons === buttons && event.current && event.hit &&
                ((event.topMatches && (event.exactTarget || event.rawViewTarget)) ||
                  event.fullViewRawTarget);
              return validEvent(down, 'pointerdown', 1) && validEvent(up, 'pointerup', 0) &&
                down.pointerId === up.pointerId && up.time >= down.time &&
                down.point.every((value, axis) => value === up.point[axis]) &&
                (i === 0 || down.time >= events[2 * i - 1].time);
            });
            window.a0103Receipt.releaseHold('actual complete trusted pointer pairs', valid);
          }
        }
      }
      document.addEventListener('pointerdown', onPointer, true);
      document.addEventListener('pointerup', onPointer, true);
      return { events, stop: () => {
        document.removeEventListener('pointerdown', onPointer, true);
        document.removeEventListener('pointerup', onPointer, true);
      } };
    }, { controls, burst, holding });
    const rawLeafRoutes = [];
    let heldReceipt = null;
    try {
      if (holding) {
        const actualFiles = armed.baseline.files.filter(file =>
          file.name === 'profiles/ZGVmYXVsdA/collection.anki2' ||
          file.name === '/profiles/ZGVmYXVsdA/collection.anki2');
        assert.equal(actualFiles.length, 1, 'exact actual selected main file before readonly hold');
        const admitted = await page.evaluate(file => window.a0103Receipt.beginHold(file),
          actualFiles[0]);
        console.log('A01-03 actual readonly contention admission', JSON.stringify(admitted));
      }
      // Each real input targets the same original enabled controls. Do not
      // wait for a prior click's reload or resolve a replacement locator.
      for (const name of burst) {
        const target = controls.find(c => c.name === name);
        await page.mouse.click(target.box.x + target.box.width / 2,
          target.box.y + target.box.height / 2);
        expected[name] = !expected[name];
      }
      const events = await observer.evaluate(o => o.events);
      console.log('A01-03 actual Web pointer routes', JSON.stringify(events));
      assert.equal(events.length, burst.length * 2, 'one real pointer pair per intended tap');
      for (let i = 0; i < burst.length; i++) {
        const down = events[2 * i], up = events[2 * i + 1];
        for (const [event, phase, buttons] of [
          [down, 'pointerdown', 1], [up, 'pointerup', 0],
        ]) {
          assert(event.expected === burst[i] && event.phase === phase &&
            event.trusted && event.pointerType === 'mouse' && event.button === 0 &&
            event.buttons === buttons && event.current && event.hit,
          'actual trusted rapid pointer identity and control geometry: ' + JSON.stringify(event));
          const strictRoute = event.topMatches && (event.exactTarget || event.rawViewTarget);
          if (!strictRoute) {
            assert(event.fullViewRawTarget,
              'real pointer route must be exact semantic, exact render surface or exact full-view empty raw leaf: ' +
                JSON.stringify(event));
            rawLeafRoutes.push(event);
          }
        }
        assert(down.pointerId === up.pointerId && up.time >= down.time,
          'actual matched pointer pair');
        assert.deepEqual(down.point, up.point, 'fixed actual control coordinate');
        if (i > 0) assert(down.time >= events[2 * i - 1].time, 'actual pointer order');
      }
    } finally {
      if (holding) {
        // Idempotent on a normal last pair; releases the genuine readonly
        // transaction on any early failure and observes its real completion.
        try {
          await page.evaluate(() => window.a0103Receipt.releaseHold('cleanup before all pairs', false));
          heldReceipt = await page.evaluate(() => window.a0103Receipt.finishHold());
          console.log('A01-03 actual readonly contention settled', JSON.stringify(heldReceipt));
        } catch (cleanup) {
          console.error('A01-03 readonly contention cleanup failed', String(cleanup));
        }
      }
      await observer.evaluate(o => o.stop());
      await observer.dispose();
      for (const c of controls) await c.handle.dispose();
    }
    if (holding) assert(heldReceipt, 'actual readonly hold completion missing');
    // A completed VFS transaction alone does not identify a SQL mutation.
    // Require every actual committed snapshot's independent SQLite row state
    // in order, with each named reversal proven exactly once.
    const after = await stable(() => page.evaluate(() => ({
      ...window.a0103Vfs, ...window.a0103Receipt.status(),
    })), s => s.complete > before.complete &&
        s.active === 0 && s.pending === 0 && s.aborted === before.aborted,
      'actual IndexedDB storage and atomic receipt snapshots settled');
    assert.deepEqual(after.errors, [], 'actual receipt observer errors');
    await verifyView(expected);
    const receipt = await page.evaluate(() => window.a0103Receipt.finish());
    assert.deepEqual(receipt.errors, [], 'no failed actual atomic receipt');
    assert.deepEqual(receipt.selected, armed.selected, 'exact actual owner at admission');
    assert.deepEqual(receipt.afterSelection, armed.selected, 'exact active generation unchanged');
    assert.equal(receipt.records.length, after.complete - before.complete,
      'every actual write completion has an independent snapshot');
    if (holding) {
      assert.deepEqual(receipt.hold, heldReceipt, 'exact actual held transaction receipt');
      const hold = receipt.hold;
      assert.equal(hold.mode, 'readonly');
      assert.deepEqual([...hold.scopes].sort(), ['blocks', 'files']);
      assert.equal(hold.aborted, false);
      assert.equal(hold.releaseReason, 'actual complete trusted pointer pairs');
      assert(hold.count > 0 && hold.count <= 8192 &&
        hold.opened < hold.firstRead && hold.firstRead <= hold.lastRead &&
        hold.lastRead < hold.completed && hold.released < hold.completed,
      'actual readonly request and completion order');
      assert.equal(hold.pointerSerials.length, burst.length * 2);
      assert(hold.pointerSerials.every((event, index) =>
        event.trusted && event.expected === burst[Math.floor(index / 2)] &&
        event.phase === (index % 2 === 0 ? 'pointerdown' : 'pointerup') &&
        event.writeCompletions === hold.initialComplete &&
        hold.firstRead < event.serial && event.serial < hold.released &&
        (index === 0 || event.serial > hold.pointerSerials[index - 1].serial)),
      'all actual matched trusted pairs delivered during genuine readonly contention');
      assert(receipt.records.some(write =>
        hold.opened < write.registered && write.registered < hold.released),
      'at least one actual overlapping app write was registered before release');
      assert(receipt.records.every(write => hold.completed < write.writeComplete),
        'actual app commits happen only after readonly release completion');
    } else {
      assert.equal(receipt.hold, null, 'no readonly contention in previously fast path');
    }
    await verifyCommittedTransitions(armed, receipt, portableBaseline, starting, burst, burstIndex);
    console.log('A01-03 actual Web burst', JSON.stringify({
      burst, expected, vfsTransactions: after.complete - before.complete,
      exactPhysicalTransitions: burst.length,
      fullViewRawPointerEvents: rawLeafRoutes.length,
    }));
  }

  async function inspect(label) {
    await (await unique(action('Preferences'), 'Preferences')).click();
    await (await unique(page.getByRole('button', {
      name: /Browser-local collection snapshots/, disabled: false,
    }), 'snapshot screen')).press('Enter');
    const exported = await unique(action('Download with media'), 'portable copy');
    const [download] = await Promise.all([
      page.waitForEvent('download', { timeout: 30000 }), exported.press('Enter'),
    ]);
    const bytes = await fs.readFile(await download.path());
    assert(bytes.length >= 48 && bytes.length < 4 * 1024 * 1024);
    const start = 48 + bytes.readUInt32BE(8);
    assert(start <= bytes.length);
    const manifest = JSON.parse(bytes.subarray(48, start));
    const end = start + manifest.database.length;
    assert(Number.isSafeInteger(end) && end > start && end <= bytes.length);
    const file = path.join(dir, label + '.anki2');
    await fs.writeFile(file, bytes.subarray(start, end), { flag: 'wx' });
    const snapshot = readPhysicalDatabase(file, false);
    snapshot.media = require('node:crypto').createHash('sha256')
      .update(bytes.subarray(end)).digest('hex');
    return snapshot;
  }
  function readPhysicalDatabase(file, raw) {
    const script = [
      'import sqlite3,json,sys,base64,pathlib',
      'raw=sys.argv[4]=="raw"',
      'db=sqlite3.connect(pathlib.Path(sys.argv[1]).as_uri()+("?mode=ro" if raw else "?mode=ro&immutable=1"),uri=True)',
      'def reject(a,b): raise RuntimeError("unexpected collation comparison")',
      'db.create_collation("unicase",reject)',
      'db.execute("PRAGMA query_only=ON")',
      'if raw: assert db.execute("PRAGMA quick_check").fetchall()==[("ok",)]',
      'def enc(v):',
      '    if isinstance(v,bytes): return {"bytes":base64.b64encode(v).decode()}',
      '    if isinstance(v,int): return {"int64":str(v)}',
      '    return v',
      'def varint(b,i):',
      '    value=0',
      '    for shift in range(0,70,7):',
      '        assert i<len(b)',
      '        x=b[i]; i+=1; value|=(x&127)<<shift',
      '        if x<128: return value,i',
      '    raise AssertionError("bad protobuf varint")',
      'def common(b):',
      '    i=0; rest=bytearray(); collapsed=False; seen=False',
      '    while i<len(b):',
      '        begin=i; key,i=varint(b,i); field=key>>3; kind=key&7',
      '        assert field>0',
      '        if kind==0: value,i=varint(b,i)',
      '        elif kind==1: i+=8',
      '        elif kind==2: length,i=varint(b,i); i+=length',
      '        elif kind==5: i+=4',
      '        else: raise AssertionError("invalid protobuf wire type")',
      '        assert i<=len(b)',
      '        if field==1:',
      '            assert kind==0 and value in (0,1) and not seen',
      '            collapsed=bool(value); seen=True',
      '        else: rest.extend(b[begin:i])',
      '    return collapsed,base64.b64encode(rest).decode()',
      'rows={}; selected={}; colmod=None; names=set(sys.argv[2:4])',
      'for table in ("notes","cards","revlog","graves","notetypes","fields","templates","decks","deck_config","tags","config","col"):',
      '    cursor=db.execute("SELECT * FROM "+table+" NOT INDEXED")',
      '    columns=[str(d[0]).lower() for d in cursor.description]',
      '    assert len(set(columns))==len(columns)',
      '    result=[]',
      '    for values in cursor:',
      '        row=dict(zip(columns,values))',
      '        if table=="decks" and row["name"] in names:',
      '            name=row["name"]; assert name not in selected',
      '            assert isinstance(row["id"],int) and isinstance(row["common"],bytes)',
      '            collapsed,rest=common(row.pop("common"))',
      '            mtime=row.pop("mtime_secs"); usn=row.pop("usn")',
      '            assert isinstance(mtime,int) and isinstance(usn,int)',
      '            selected[name]={"collapsed":collapsed,"rest":rest,"mtime":str(mtime),"usn":str(usn),"row":{k:enc(v) for k,v in row.items()}}',
      '        else:',
      '            if table=="col":',
      '                assert colmod is None and isinstance(row["mod"],int)',
      '                colmod=str(row.pop("mod"))',
      '            result.append({k:enc(v) for k,v in row.items()})',
      '    rows[table]=sorted(result,key=lambda r:json.dumps(r,sort_keys=True))',
      'assert set(selected)==names and colmod is not None',
      'print(json.dumps({"rows":rows,"decks":selected,"mod":colmod},sort_keys=True))',
      'db.close()',
    ].join('\n');
    return JSON.parse(execFileSync('python3', ['-c', script, file, parent, control, raw ? 'raw' : 'portable'], {
      encoding: 'utf8', timeout: 10000, maxBuffer: 16 * 1024 * 1024,
    }));
  }
  function comparePhysicalRows(baseline, actual, expected) {
    assert.deepEqual(actual.rows, baseline.rows, 'exact unrelated twelve-table rows');
    assert(BigInt(actual.mod) >= BigInt(baseline.mod), 'collection mod monotonic');
    for (const name of names) {
      const old = baseline.decks[name], now = actual.decks[name];
      assert.deepEqual(now.row, old.row, 'exact deck identity/other columns');
      assert.equal(now.rest, old.rest, 'exact common bytes except studyCollapsed');
      assert.equal(now.collapsed, expected[name], 'actual persisted collapse');
      assert(BigInt(now.mtime) >= BigInt(old.mtime), 'deck mtime monotonic');
      assert.equal(now.usn, '-1', 'client mutation USN');
    }
  }
  function comparePhysical(baseline, actual, expected) {
    comparePhysicalRows(baseline, actual, expected);
    assert.equal(actual.media, baseline.media, 'exact media bytes');
  }

  async function reconstructActualSnapshot(snapshot, burstIndex, ordinal) {
    const mainPath = 'profiles/ZGVmYXVsdA/collection.anki2';
    const allowed = new Set(['', '-wal', '-shm', '-journal']);
    const output = path.join(dir, 'physical-' + burstIndex + '-' + ordinal);
    await fs.mkdir(output);
    const physical = new Map();
    const ids = new Set();
    const fileRecords = new Map();
    for (const item of snapshot.files) {
      assert(Number.isSafeInteger(item.id) && item.id > 0 && !ids.has(item.id),
        'actual unique VFS file ID');
      assert(typeof item.name === 'string', 'actual VFS file name');
      const name = item.name.startsWith('/') ? item.name.slice(1) : item.name;
      assert(name.startsWith(mainPath) && allowed.has(name.slice(mainPath.length)),
        'unexpected active-generation VFS file: ' + item.name);
      const suffix = name.slice(mainPath.length);
      assert(!physical.has(suffix), 'unique exact main file or sidecar');
      assert(Number.isSafeInteger(item.length) && item.length >= 0 &&
        item.length <= 8 * 1024 * 1024, 'bounded actual VFS file length');
      const bytes = Buffer.alloc(item.length);
      const entry = { id: item.id, name: item.name, bytes, offsets: new Set() };
      ids.add(item.id);
      fileRecords.set(item.id, entry);
      physical.set(suffix, entry);
    }
    assert(physical.has(''), 'actual selected profile collection file exists');
    for (const block of snapshot.blocks) {
      assert(Array.isArray(block.key) && block.key.length === 2,
        'actual pinned VFS compound block key');
      const [id, offset] = block.key;
      const file = fileRecords.get(id);
      assert(file && Number.isSafeInteger(offset) && offset >= 0 && offset % 4096 === 0 &&
        !file.offsets.has(offset), 'actual unique aligned VFS block');
      file.offsets.add(offset);
      const bytes = Buffer.from(block.value, 'base64');
      assert(bytes.length === 4096 && bytes.toString('base64') === block.value,
        'exact pinned VFS 4096-byte block payload');
      // The pinned VFS treats missing blocks as zero bytes and ignores old
      // trailing blocks past file length. Reconstruct its actual semantics.
      if (offset < file.bytes.length) {
        bytes.copy(file.bytes, offset, 0, Math.min(4096, file.bytes.length - offset));
      }
    }
    const file = path.join(output, 'collection.anki2');
    const main = physical.get('');
    assert(main.bytes.length >= 4096 &&
      main.bytes.subarray(0, 16).equals(Buffer.from('SQLite format 3\0')),
      'actual SQLite database header');
    assert([1,2].includes(main.bytes[18]) && [1,2].includes(main.bytes[19]),
      'actual SQLite write/read file-format versions');
    const wal = physical.get('-wal');
    if (wal?.bytes.length) {
      assert(wal.bytes.length >= 32 &&
        [0x377f0682, 0x377f0683].includes(wal.bytes.readUInt32BE(0)) &&
        main.bytes[18] === 2 && main.bytes[19] === 2,
      'actual persisted WAL header and WAL-mode collection');
    }
    // Copy every actual main/sidecar file into a private disposable
    // directory. Read with SQLite mode=ro, NOT immutable: the actual WAL (if
    // present) must participate. A hot journal or unsupported state fails.
    for (const [suffix, entry] of physical) {
      await fs.writeFile(file + suffix, entry.bytes, { flag: 'wx' });
    }
    const state = readPhysicalDatabase(file, true);
    for (const [suffix, entry] of physical) {
      if (suffix === '-shm') continue; // SQLite may rebuild its local read index.
      assert((await fs.readFile(file + suffix)).equals(entry.bytes),
        'read-only SQLite must not alter actual reconstructed main/WAL/journal');
    }
    const sha256 = bytes => require('node:crypto').createHash('sha256').update(bytes).digest('hex');
    const files = Array.from(physical, ([suffix, entry]) => ({
      suffix, id: entry.id, name: entry.name, bytes: entry.bytes.length,
      sha256: sha256(entry.bytes), blocks: entry.offsets.size,
    }));
    console.log('A01-03 actual atomic physical snapshot', JSON.stringify({
      burstIndex, ordinal, files, readVersion: main.bytes[19], writeVersion: main.bytes[18],
      ids: Object.fromEntries(names.map(name => [name, state.decks[name].row.id])),
      bitmap: Object.fromEntries(names.map(name => [name, state.decks[name].collapsed])),
    }));
    return { mainId: main.id, mainName: main.name, state };
  }

  async function verifyCommittedTransitions(armed, receipt, baseline, starting, burst, burstIndex) {
    const original = await reconstructActualSnapshot(armed.baseline, burstIndex, 0);
    comparePhysicalRows(baseline, original.state, starting);
    let previous = original.state;
    let previousOrder = armed.order;
    let nextTap = 0;
    const expected = { ...starting };
    const exactTransitions = [];
    for (const [index, record] of receipt.records.entries()) {
      assert(record.state &&
        ['registered','writeComplete','snapshotCreated','snapshotComplete']
          .every(key => Number.isSafeInteger(record[key])),
      'every actual write has an exact completed atomic snapshot');
      assert(previousOrder.snapshotCreated < record.registered &&
        previousOrder.snapshotComplete < record.writeComplete &&
        record.registered < record.writeComplete &&
        record.writeComplete < record.snapshotCreated &&
        record.snapshotCreated < record.snapshotComplete,
      'actual prior readonly snapshot admitted before next write and read before next commit');
      const current = await reconstructActualSnapshot(record.state, burstIndex, index + 1);
      assert.equal(current.mainId, original.mainId, 'exact active VFS file ID unchanged');
      assert.equal(current.mainName, original.mainName, 'exact active VFS file name unchanged');
      const changed = names.filter(name =>
        current.state.decks[name].collapsed !== previous.decks[name].collapsed);
      if (changed.length === 0) {
        // A nonbusiness VFS commit is not counted as a tap. Its independently
        // reconstructed SQLite state must be byte-value identical to the
        // previous committed state, including all retained metadata.
        assert.deepEqual(current.state, previous, 'unexplained non-collapse VFS commit');
      } else {
        assert(nextTap < burst.length, 'unexpected extra physical collapse mutation');
        assert.deepEqual(changed, [burst[nextTap]], 'actual one exact target per physical transition');
        const target = burst[nextTap++];
        expected[target] = !expected[target];
        comparePhysicalRows(previous, current.state, expected);
        comparePhysicalRows(baseline, current.state, expected);
        for (const name of names.filter(name => name !== target)) {
          assert.deepEqual(current.state.decks[name], previous.decks[name],
            'other actual deck and metadata unchanged at this commit');
        }
        exactTransitions.push({
          target, collapsed: expected[target], writeComplete: record.writeComplete,
          snapshotCreated: record.snapshotCreated, snapshotComplete: record.snapshotComplete,
        });
      }
      previous = current.state;
      previousOrder = record;
    }
    assert.equal(nextTap, burst.length, 'one independent committed physical reversal per actual tap');
    assert.deepEqual(exactTransitions.map(step => step.target), burst);
    console.log('A01-03 actual ordered physical transition receipts', JSON.stringify(exactTransitions));
  }
  try {
    await openPage(true);
    await add(parent, parent);
    await add(parent + '::' + middle, middle, parent);
    await add(parent + '::' + middle + '::' + leaf, leaf, middle);
    await add(control, control);
    await add(control + '::' + child, child, control);
    await ensureExpanded(parent);
    await ensureExpanded(middle);
    await ensureExpanded(control);
    const expected = { [parent]: false, [control]: false };
    await verifyView(expected);
    const baseline = await inspect('before');
    for (const name of names) assert.equal(baseline.decks[name].collapsed, false);
    await page.close();
    await openPage(false);
    let index = 0;
    for (const burst of [
      [parent], [parent,parent], [parent,parent,parent], [control,parent,control],
    ]) {
      await rapidBurst(burst, expected, baseline, index + 1);
      // Independent actual portable copy after each rapid group, and cold
      // reopen from the same browser profile after each physical observation.
      comparePhysical(baseline, await inspect('burst-' + (++index)), expected);
      await page.close();
      await openPage(false);
      await verifyView(expected);
    }
    comparePhysical(baseline, await inspect('cold'), expected);
    assert.deepEqual(errors, [], 'isolated pageErrors[]');
    console.log('A01-03 actual Web rapid collapse and IndexedDB cold state passed');
  } catch (error) {
    if (page && !page.isClosed()) {
      console.error('A01-03 Web diagnostic', JSON.stringify({
        vfs: await page.evaluate(() => ({ ...window.a0103Vfs })).catch(() => null),
        semantics: await page.locator('flt-semantics-host flt-semantics[aria-label]')
          .evaluateAll(nodes => nodes.map(n => n.getAttribute('aria-label')).slice(0,80))
          .catch(() => []),
        pageErrors: errors,
      }));
    }
    throw error;
  } finally {
    await context.close();
    await fs.rm(dir, { recursive: true, force: true });
  }
}

// A01-09: actual browser profile/SQLite only; all fixture decks are created
// through the visible Deck Picker, and reload reopens the same IndexedDB.
async function exerciseDeckSearchJourney(browser) {
  const context = await flutterContext(browser);
  const page = await context.newPage();
  await page.setViewportSize({ width: 1280, height: 1100 });
  const parent = 'A01 A Parent';
  const middle = 'Middle Branch';
  const target = 'Exact Needle';
  const sibling = 'Sibling Decoy';
  const control = 'A01 B Control';
  const controlChild = 'Control Leaf';
  const fillers = ['A01 Filler One', 'A01 Filler Two', 'A01 Filler Three', 'A01 Filler Four'];
  const assert = require('node:assert/strict');
  // The real Flutter MergeSemantics label and tooltip may be repeated by
  // the browser engine. Scope to one enabled action and do not use .first().
  const exactAction = name => page.getByRole('button', {
    name: new RegExp('^' + name + '(?:\\s+' + name + ')?$'),
    disabled: false,
  });
  const study = name => exactAction('Study ' + name);
  const expand = name => exactAction('Expand ' + name);
  const collapse = name => exactAction('Collapse ' + name);
  const search = exactAction('Search decks');
  const clear = exactAction('Clear search');
  const close = exactAction('Close search');
  const input = page.getByRole('textbox', { name: 'Search decks', exact: true });
  // Flutter semantics can be rebuilt between Playwright's waitFor and
  // count calls. Observe the same exact locator's count and rendered
  // visibility together, freshly on consecutive actual browser frames.
  const observe = locator => locator.evaluateAll(nodes => ({
    count: nodes.length,
    visible: nodes.filter(node => {
      const bounds = node.getBoundingClientRect();
      const style = getComputedStyle(node);
      return node.isConnected && bounds.width > 0 && bounds.height > 0 &&
        style.display !== 'none' && style.visibility !== 'hidden' &&
        style.visibility !== 'collapse';
    }).length,
  }));
  const oneVisible = sample => sample.count === 1 && sample.visible === 1;
  async function stableFrames(observation, accept, label) {
    const deadline = Date.now() + 30000;
    let previous = null;
    let last = null;
    let timer;
    try {
      return await Promise.race([
        (async () => {
          while (Date.now() < deadline) {
            await page.evaluate(() => new Promise(resolve => requestAnimationFrame(resolve)));
            last = await observation();
            const signature = JSON.stringify(last);
            if (accept(last)) {
              if (signature === previous) return last;
              previous = signature;
            } else {
              previous = null;
            }
          }
          assert.fail(label + ': no stable exact semantics; last=' + JSON.stringify(last));
        })(),
        new Promise((_, reject) => {
          timer = setTimeout(() => reject(new Error(
            label + ': no stable exact semantics; last=' + JSON.stringify(last),
          )), 30000);
        }),
      ]);
    } finally {
      clearTimeout(timer);
    }
  }
  async function unique(locator, label) {
    const result = await stableFrames(() => observe(locator), oneVisible, label);
    assert.equal(result.count, 1, label);
    assert.equal(result.visible, 1, label);
  }
  async function click(locator, label) {
    await unique(locator, label);
    await locator.click();
  }
  async function absent(locator, label, anchor) {
    // An empty semantics tree during a route repaint is not evidence of
    // absence. Require the expected positive result in the very same frames.
    const result = await stableFrames(async () => {
      const [hidden, positive] = await Promise.all([observe(locator), observe(anchor)]);
      return {hidden, anchor: positive};
    }, sample => sample.hidden.count === 0 && oneVisible(sample.anchor), label);
    assert.equal(result.hidden.count, 0, label);
    assert.equal(result.anchor.count, 1, label + ' positive anchor');
    assert.equal(result.anchor.visible, 1, label + ' visible anchor');
  }
  async function ensureExpanded(name) {
    const expandedState = async () => {
      const [expandState, collapseState, row] = await Promise.all([
        observe(expand(name)), observe(collapse(name)), observe(study(name)),
      ]);
      return {expand: expandState, collapse: collapseState, row};
    };
    const isCollapsed = state => oneVisible(state.expand) && state.collapse.count === 0;
    const isExpanded = state => oneVisible(state.collapse) && state.expand.count === 0;
    // New parent state is determined from stable exclusive real actions.
    const state = await stableFrames(expandedState,
      sample => oneVisible(sample.row) && (isCollapsed(sample) || isExpanded(sample)),
      'exclusive parent expansion state ' + name);
    if (isCollapsed(state)) {
      // Exactly one mutation; do not retry a click based on later paint state.
      await click(expand(name), 'expand ' + name);
    }
    const result = await stableFrames(expandedState,
      sample => oneVisible(sample.row) && isExpanded(sample), 'expanded ' + name);
    assert.equal(result.collapse.count, 1, 'expanded ' + name);
    assert.equal(result.expand.count, 0, 'expanded parent has no Expand ' + name);
  }
  async function add(fullName, leaf, ancestor = null) {
    await click(exactAction('Add'), 'Deck Picker Add');
    const create = page.getByRole('button', { name: 'Create deck', exact: true });
    await unique(create, 'Create deck');
    await create.press('Enter');
    await page.getByLabel('Deck name').fill(fullName);
    const submit = page.getByRole('button', { name: 'Create', exact: true });
    await unique(submit, 'Create deck submit');
    await submit.press('Enter');
    await submit.waitFor({ state: 'hidden', timeout: 30000 });
    if (ancestor !== null) await ensureExpanded(ancestor);
    await unique(study(leaf), 'actual created deck ' + leaf);
  }
  async function restoredRows() {
    await unique(study(parent), 'restored parent');
    await unique(expand(parent), 'restored parent remains collapsed');
    await absent(collapse(parent), 'restored parent has no Collapse', expand(parent));
    await absent(study(middle), 'middle remains hidden', study(parent));
    await absent(study(target), 'target remains hidden', study(parent));
    await absent(study(sibling), 'sibling remains hidden', study(parent));
    await unique(study(control), 'restored control');
    await unique(collapse(control), 'control remains expanded');
    await absent(expand(control), 'restored control has no Expand', collapse(control));
    await unique(study(controlChild), 'restored control child');
  }
  async function typeSearch(value) {
    await unique(input, 'search input');
    await input.click();
    const focused = input.and(page.locator(':focus'));
    await focused.waitFor({ timeout: 30000 });
    await focused.evaluate(element => new Promise(resolve => {
      requestAnimationFrame(() => requestAnimationFrame(() => {
        element.select();
        resolve();
      }));
    }));
    await page.keyboard.insertText(value);
    await page.waitForFunction(expected => document.activeElement.value === expected, value);
  }
  async function directAndMissingHits() {
    const allDecks = [parent, middle, target, sibling, control, controlChild, 'Default', ...fillers];
    await typeSearch(parent);
    await unique(study(parent), 'direct collapsed parent hit');
    await unique(expand(parent), 'direct collapsed parent retains Expand');
    await absent(collapse(parent), 'direct collapsed parent has no Collapse', expand(parent));
    for (const name of allDecks.filter(name => name !== parent)) {
      await absent(study(name), 'collapsed parent search excludes ' + name, study(parent));
    }
    await typeSearch(control);
    await unique(study(control), 'direct expanded control hit');
    await unique(study(controlChild), 'expanded control child remains visible');
    await unique(collapse(control), 'expanded control retains Collapse');
    await absent(expand(control), 'expanded control has no Expand', collapse(control));
    const controlBounds = await Promise.all([control, controlChild].map(name => study(name).boundingBox()));
    assert(controlBounds.every(box => box !== null) && controlBounds[0].y < controlBounds[1].y,
      'expanded control parent precedes its visible child');
    for (const name of allDecks.filter(name => name !== control && name !== controlChild)) {
      await absent(study(name), 'expanded control search excludes ' + name, study(control));
    }
    const missingQuery = 'A01 no such deck xyz';
    await typeSearch(missingQuery);
    await page.waitForFunction(
      expected => document.activeElement.value === expected,
      missingQuery,
    );
    const missingLabel = 'No decks match this search';
    // Pinned Flutter 3.47.9 GenericRole/LabelAndValue represents a leaf
    // Text with a sized direct span, or a labeled container with aria-label.
    // Match either exact actual semantic node, never an arbitrary ancestor.
    const noMatches = page.locator(
      'flt-semantics-host flt-semantics[aria-label="No decks match this search"], ' +
      'flt-semantics-host flt-semantics > span:text-is("No decks match this search")',
    );
    await unique(noMatches, 'localized empty search result');
    for (const name of allDecks) {
      await absent(study(name), 'missing search excludes ' + name, noMatches);
      // Also reject the actual semantic deck-row group, even if its
      // Study action were disabled.
      await absent(page.getByRole('group', {
        name: new RegExp('^' + name + ', '),
      }), 'missing search excludes row ' + name, noMatches);
    }
    assert.equal(await noMatches.evaluate(node =>
      node.getAttribute('aria-label') ?? node.textContent), missingLabel);
    const missingBounds = await noMatches.boundingBox();
    assert(missingBounds && missingBounds.width > 0 && missingBounds.height > 0,
      'localized empty search label has rendered semantic geometry');
    await clearAndRestore();
    await absent(noMatches, 'empty search label dismissed', study(parent));
  }
  async function childHit() {
    await typeSearch(target);
    for (const name of [parent, middle, target]) {
      await unique(study(name), 'child match path ' + name);
    }
    for (const name of [sibling, control, controlChild, 'Default', ...fillers]) {
      await absent(study(name), 'nonmatching row ' + name, study(target));
    }
    for (const name of [parent, middle]) {
      await absent(expand(name), 'unmatched ancestor has no expand action ' + name, study(target));
      await absent(collapse(name), 'unmatched ancestor has no collapse action ' + name, study(target));
    }
    const bounds = await Promise.all([parent, middle, target].map(name => study(name).boundingBox()));
    assert(bounds.every(box => box !== null), 'path rows have actual rendered geometry');
    assert(bounds[0].y < bounds[1].y && bounds[1].y < bounds[2].y,
      'actual rendered ancestor path order parent, middle, target');
  }
  async function assertEmptySearch(label) {
    await unique(input, label);
    await input.click();
    await input.and(page.locator(':focus')).waitFor({ timeout: 30000 });
    await page.waitForFunction(() => document.activeElement.value === '');
  }
  async function clearAndRestore() {
    await click(clear, 'Clear search');
    await assertEmptySearch('Clear leaves search open and empty');
    await restoredRows();
  }
  try {
    await page.goto(baseUrl, { waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByRole('button', { name: 'Set up Anki' }).click();
    await page.getByText('Active profile: Default').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));
    await page.getByRole('button', { name: 'Open decks' }).click();
    await page.bringToFront();
    await page.getByText('Decks', { exact: true }).waitFor({ timeout: 30000 });
    await add(parent, parent);
    await add(parent + '::' + middle, middle, parent);
    await add(parent + '::' + middle + '::' + target, target, middle);
    await add(parent + '::' + sibling, sibling, parent);
    await add(control, control);
    await add(control + '::' + controlChild, controlChild, control);
    for (const name of fillers) await add(name, name);
    // Establish the two different actual states via the visible controls.
    await ensureExpanded(parent);
    await click(collapse(parent), 'collapse fixture parent');
    await restoredRows();

    await click(search, 'Open deck search');
    await directAndMissingHits();
    await childHit();
    await clearAndRestore();
    await childHit();
    await click(close, 'Close nonempty search');
    await absent(input, 'Close dismisses search input', study(parent));
    await restoredRows();
    await click(search, 'Reopen deck search');
    await assertEmptySearch('Close clears previous search');
    await restoredRows();
    await click(close, 'Close empty search');

    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    // The app intentionally returns to profile selection on reload.
    await page.getByText('Active profile: Default').waitFor({ timeout: 60000 });
    assertCollectionDatabase(await page.evaluate(() => indexedDB.databases()));
    await page.getByRole('button', { name: 'Open decks' }).click();
    await page.getByText('Decks', { exact: true }).waitFor({ timeout: 30000 });
    await restoredRows();
    await click(search, 'Open deck search after IndexedDB reopen');
    await childHit();
    await clearAndRestore();
    await click(close, 'Close search after IndexedDB reopen');
    await absent(input, 'close after reload', study(parent));
    console.log('A01-09 actual Web search ancestor path and IndexedDB collapse state passed');
  } catch (error) {
    // Observe the isolated A01-09 page before its context closes. The outer
    // lifecycle catch only sees the unrelated main route afterward.
    if (!page.isClosed()) {
      let timer;
      const observe = page.evaluate(() => {
        const clip = value => (value ?? '').trim().slice(0, 180);
        const describe = node => {
          const bounds = node.getBoundingClientRect();
          const style = getComputedStyle(node);
          return {
            role: node.getAttribute('role'),
            label: node.getAttribute('aria-label'),
            text: clip(node.textContent),
            value: typeof node.value === 'string' ? clip(node.value) : null,
            bounds: [bounds.x, bounds.y, bounds.width, bounds.height],
            display: style.display,
            visibility: style.visibility,
          };
        };
        return {
          active: document.activeElement ? describe(document.activeElement) : null,
          nodes: Array.from(document.querySelectorAll('flt-semantics-host flt-semantics'))
            .filter(node => node.matches('[role],[aria-label]') ||
              node.querySelector(':scope > span'))
            .slice(0, 80).map(describe),
        };
      }).catch(() => null);
      const diagnostic = await Promise.race([
        observe,
        new Promise(resolve => { timer = setTimeout(() => resolve(null), 1500); }),
      ]).finally(() => clearTimeout(timer));
      console.error('A01-09 isolated search semantics diagnostic', JSON.stringify(diagnostic));
    }
    throw error;
  } finally {
    await context.close();
  }
}

// A11-05 uses isolated real profiles and read-only portable SQLite copies.
// Never seed savedFilters through JavaScript or the database.
async function exerciseSavedSearchJourney(browser) {
  const context = await flutterContext(browser);
  const assert = require('node:assert/strict');
  const fs = require('node:fs/promises');
  const path = require('node:path');
  const { execFileSync } = require('node:child_process');
  const dir = await fs.mkdtemp(path.join(require('node:os').tmpdir(), 'anki-a11-'));
  const errors = [];
  let page;
  const control = 'A11 Control';
  const deck = 'A11 Saved Search Deck';
  const one = 'A11 Needle One';
  const two = 'A11 Needle Two';
  const q1 = 'One';
  const q2 = 'Two';
  const duplicatedIconLabels = new Set(['Preferences','Save search','Saved searches','Search with this query','Apply query for editing','Delete']);
  const btn = (name, scope = page) => scope.getByRole('button', {
    name: duplicatedIconLabels.has(name) ? new RegExp('^'+name+'(?:\\s+'+name+')?$') : name,
    exact: true,
  });
  async function unique(locator, label) {
    // Await the actual single attached visible semantics node. Never pick the
    // first match when outgoing and incoming Flutter routes overlap.
    const deadline = Date.now() + 15000;
    while (Date.now() < deadline) {
      if (await locator.count() === 1 && await locator.isVisible()) return locator;
      await page.evaluate(() => new Promise(resolve => requestAnimationFrame(resolve)));
    }
    throw new Error('A11 unique visible control missing: ' + label);
  }
  async function press(locator, label) {
    await (await unique(locator,label)).press('Enter');
  }
  async function searchInput() {
    // Flutter removes the hint/accessibility name when the real Search
    // field has a value. The visible Search action and sole textbox identify
    // this Browser route without matching an arbitrary input.
    await unique(page.getByRole('button',{name:/^Search(?:\s+Search)?$/}),'Browser search action');
    await page.getByRole('textbox',{name:'Search name',exact:true}).waitFor({state:'hidden'});
    return unique(page.getByRole('textbox'),'sole Browser query field');
  }
  async function type(label,value) {
    const input = label==='Search cards' ? await searchInput() :
      await unique(page.getByRole('textbox', {name:label,exact:true}),label);
    await input.click();
    const focused = input.and(page.locator(':focus'));
    await unique(focused,label+' focused');
    await focused.evaluate(el => new Promise(resolve => requestAnimationFrame(() =>
      requestAnimationFrame(() => {el.select();resolve();}))));
    await page.keyboard.insertText(value);
    await page.waitForFunction(expected => document.activeElement.value === expected,value);
  }
  const row = front => page.getByRole('button',{name:new RegExp('^Sort field: '+front)});
  async function openPage(first,wanted) {
    page = await context.newPage();
    page.on('pageerror', error => errors.push(error.stack || error.message));
    await page.bringToFront();
    await page.goto(baseUrl,{waitUntil:'networkidle'});
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    if (first) {
      await unique(page.getByText('Welcome to Anki',{exact:true}),'Welcome');
      await press(btn('Set up Anki'),'Set up');
    }
    await unique(page.getByText(/^Active profile: /),'active profile');
    const active = page.getByText('Active profile: '+wanted,{exact:true});
    if (!await active.isVisible()) {
      await press(btn('Profiles'),'Profiles');
      // Profile selection is an exact label inside its visible row.
      await press(btn(wanted[0]+' '+wanted),'select exact avatar/profile '+wanted);
      await press(btn('Close'),'Close profiles');
    }
    await unique(active,wanted);
    await press(btn('Open decks'),'Open decks');
    await unique(page.getByText('Decks',{exact:true}),'Decks');
  }
  async function seed() {
    await (await unique(page.getByRole('button',{name:/^Add(?:\s+Add)?$/}),'Deck Picker Add')).click();
    await press(btn('Create deck'),'Create deck');
    await page.getByLabel('Deck name',{exact:true}).fill(deck);
    await press(btn('Create'),'Confirm new deck');
    await unique(page.getByRole('button',{name:new RegExp('^'+deck+' New: 0(?: |$)')}),'created empty deck');
    const menu = () => page.getByRole('button',{name:new RegExp('^More actions for '+deck)});
    for (const front of [one,two]) {
      await press(menu(),'Deck menu');
      await press(btn('Add card'),'Add card');
      await type('Front',front);
      await type('Back','Answer '+front);
      await (await unique(page.getByRole('button',{name:'Save',exact:true,disabled:false}),'Save note')).click();
      // A persistent deck-creation Undo snackbar can queue the Add success
      // announcement. Instead prove the actual new nonsticky Basic draft
      // replaces both previously nonempty fields after _load completes.
      for (const field of ['Front','Back']) {
        const input=await unique(page.getByRole('textbox',{name:field,exact:true,disabled:false}),'new draft '+field);
        await input.click();
        const focused=input.and(page.locator(':focus'));
        await unique(focused,'new draft focused '+field);
        await page.waitForFunction(()=>document.activeElement.value==='');
        assert.equal(await focused.inputValue(),'','new draft field reset '+field);
      }
      const save = await unique(page.getByRole('button',{name:'Save',exact:true,disabled:false}),'note saved and editor reloaded');
      // Actual Flutter semantics contain a toolbar Cancel and a footer
      // Cancel. The footer action shares one parent with the exact Save.
      const cancel = btn('Cancel',save.locator('..')).and(page.getByRole('button',{disabled:false}));
      await (await unique(cancel,'Close Add footer enabled')).click();
      await unique(page.getByText('Decks',{exact:true}),'return deck picker');
      await unique(page.getByRole('button',{name:new RegExp('^'+deck+' New: '+(front===one?1:2)+'(?: |$)')}),'actual card count after Save');
    }
  }
  async function browse() {
    await press(page.getByRole('button',{name:new RegExp('^More actions for '+deck)}),'Deck menu');
    await press(btn('Browse cards'),'Browse');
    await unique(row(one),'first actual note');
    await unique(row(two),'second actual note');
  }
  function toolbar(name) {
    return btn(name).and(page.getByRole('button',{disabled:false}));
  }
  async function flowReady() {
    await page.getByRole('alertdialog').waitFor({state:'hidden'});
    await unique(toolbar('Save search'),'enabled saved-search Save');
    await unique(toolbar('Saved searches'),'enabled saved-search list');
  }
  async function openName(query) {
    await flowReady();
    await type('Search cards',query);
    await press(toolbar('Save search'),'Save search');
    await unique(page.getByRole('textbox',{name:'Search name',exact:true}),'Name');
    assert.equal(await btn('Save').isEnabled(),false,'blank Save must be disabled');
  }
  async function save(name,query) {
    await openName(query);
    await type('Search name',name);
    await press(page.getByRole('button',{name:'Save',exact:true,disabled:false}),'Named Save');
    await page.getByRole('textbox',{name:'Search name',exact:true}).waitFor({state:'hidden'});
    await flowReady();
  }
  async function list() {
    await flowReady();
    await press(toolbar('Saved searches'),'Saved searches');
    await unique(page.getByRole('alertdialog'),'saved search list modal');
  }
  async function listAfterSubmit() {
    // A WebKit run observed the correct filtered result and enabled toolbar
    // but no modal after implicit focus + Enter. Do not replay a key or
    // click: establish a stable actual focus target before one activation.
    const deadline=Date.now()+15000;
    const target=toolbar('Saved searches');
    const save=toolbar('Save search');
    const modal=page.getByRole('alertdialog');
    const frame=()=>page.evaluate(remaining=>new Promise((resolve,reject)=>{
      const timer=setTimeout(()=>reject(new Error('post-Submit real frame deadline')),remaining);
      requestAnimationFrame(()=>{clearTimeout(timer);resolve();});
    }),Math.max(1,deadline-Date.now()));
    async function ready() {
      return await modal.count()===0 && await row(one).count()===0 &&
        await row(two).count()===1 && await row(two).isVisible() &&
        await save.count()===1 && await save.isVisible() && await save.isEnabled() &&
        await target.count()===1 && await target.isVisible() && await target.isEnabled();
    }
    const observation=await page.evaluateHandle(()=>{
      const events=[];
      const describe=node=>node && ({
        tag:node.tagName,role:node.getAttribute('role'),
        label:node.getAttribute('aria-label'),disabled:node.getAttribute('aria-disabled'),
        text:node.textContent?.slice(0,120),html:node.outerHTML?.slice(0,300),
        connected:node.isConnected,
      });
      const record=event=>{
        if(events.length<40) events.push({type:event.type,key:event.key,
          target:describe(event.target),active:describe(document.activeElement)});
      };
      for(const type of ['focusin','keydown','keyup']) document.addEventListener(type,record,true);
      return {events,describe,dispose:()=>{
        for(const type of ['focusin','keydown','keyup']) document.removeEventListener(type,record,true);
      }};
    });
    try {
      let activated=false;
      while(Date.now()<deadline) {
        if(!await ready()){await frame();continue;}
        const node=await target.elementHandle({timeout:Math.max(1,deadline-Date.now())});
        try {
          const same=()=>target.count().then(async count=>count===1 &&
            await target.evaluate((element,expected)=>element===expected && element.isConnected,node));
          let stable=true;
          for(let i=0;i<2;i++){
            await frame();
            if(!await ready() || !await same()){stable=false;break;}
          }
          if(!stable) continue;
          try {await node.focus();}
          catch(error) {
            if(!await node.evaluate(element=>element.isConnected)) continue;
            throw error;
          }
          for(let i=0;i<2;i++){
            await frame();
            if(!await ready() || !await same() ||
                !await node.evaluate(element=>element===document.activeElement)){
              stable=false;break;
            }
          }
          if(!stable) continue;
          assert(await node.evaluate(element=>element.isConnected && element===document.activeElement),
            'post-Submit actual toolbar focus');
          await page.keyboard.press('Enter');
          activated=true;
          break;
        } finally {await node.dispose();}
      }
      assert(activated,'post-Submit stable enabled Saved searches focus missing');
      await unique(modal,'saved search list modal after Submit');
    } catch(error) {
      console.error('A11 post-Submit toolbar focus diagnostic',JSON.stringify({
        ready:await ready(),modalCount:await modal.count(),targetCount:await target.count(),
        observation:await observation.evaluate(o=>({events:o.events,active:o.describe(document.activeElement)})),
      }));
      throw error;
    } finally {
      await observation.evaluate(o=>o.dispose());
      await observation.dispose();
    }
  }
  async function closeList() {
    await press(btn('Close',page.getByRole('alertdialog')),'Close saved searches');
    await flowReady();
  }
  async function readback(expected) {
    await list();
    const modal=page.getByRole('alertdialog');
    // Each expected row is matched by exact name/query. Count the actual
    // Delete controls to disallow any unexpected additional named rows.
    for(const [label,query] of Object.entries(expected)) await entry(label,query);
    assert.equal(await btn('Delete',modal).count(),Object.keys(expected).length,'exact saved list size');
    if(!Object.keys(expected).length) await unique(modal.getByText('No saved searches',{exact:true}),'empty saved list');
    await closeList();
  }
  const entryLocator = (name,query) => page.getByRole('alertdialog').getByRole('group',{name:name+' '+query,exact:true});
  async function entry(name,query) {
    // Real Flutter merges ListTile title/subtitle into one group name.
    // Match the exact name-and-query pair in the actual modal, then ensure
    // all three actions are unique within that row.
    const scope=await unique(entryLocator(name,query),'saved entry '+name+' '+query);
    await unique(btn('Search with this query',scope),'Submit '+name);
    await unique(btn('Apply query for editing',scope),'Apply '+name);
    await unique(btn('Delete',scope),'Delete '+name);
    return scope;
  }
  async function remove(name,query,confirm) {
    await press(btn('Delete',await entry(name,query)),'Delete '+name);
    let scope = await unique(page.getByText(name,{exact:true}),'confirm exact name');
    let found = false;
    for (let depth=0;depth<8;depth++) {
      if (await scope.getByText(query,{exact:true}).count()===1 &&
          await btn('Delete',scope).count()===1 && await btn('Cancel',scope).count()===1) {
        found=true;break;
      }
      scope=scope.locator('..');
    }
    assert(found,'exact named delete confirmation scope');
    await press(btn(confirm?'Delete':'Cancel',scope),confirm?'Confirm delete':'Cancel delete');
    await unique(btn('Close'),'returned list');
  }
  async function inspect(label) {
    await press(btn('Preferences'),'Preferences');
    await press(page.getByRole('button',{name:/Browser-local collection snapshots/}),'snapshot screen');
    const exported = page.getByRole('button',{name:'Download with media',exact:true,disabled:false});
    const [download] = await Promise.all([page.waitForEvent('download'),press(exported,'portable download')]);
    const bytes = await fs.readFile(await download.path());
    assert(bytes.length>=48 && bytes.length<4*1024*1024);
    const start=48+bytes.readUInt32BE(8);
    assert(start<=bytes.length);
    const manifest=JSON.parse(bytes.subarray(48,start));
    const end=start+manifest.database.length;
    assert(Number.isSafeInteger(end) && end>start && end<=bytes.length);
    const file=path.join(dir,label+'.anki2');
    await fs.writeFile(file,bytes.subarray(start,end),{flag:'wx'});
    const snapshot=JSON.parse(execFileSync('python3',['-c',`
import sqlite3,json,sys,base64,pathlib
db=sqlite3.connect(pathlib.Path(sys.argv[1]).as_uri()+"?mode=ro&immutable=1",uri=True)
def reject(a,b): raise RuntimeError("unexpected collation comparison")
db.create_collation("unicase",reject)
db.execute("PRAGMA query_only=ON")
def enc(v):
    if isinstance(v, bytes): return {"bytes":base64.b64encode(v).decode()}
    if isinstance(v,int): return {"int64":str(v)}
    return v
rows={}
cur_deck=[]
deck_ids=[row[0] for row in db.execute("SELECT id,name FROM decks NOT INDEXED") if row[1]==sys.argv[2]]
assert len(deck_ids)==1 and isinstance(deck_ids[0],int)
assert [row[1].lower() for row in db.execute("PRAGMA table_info(config)")]==["key","usn","mtime_secs","val"]
for table in ("notes","cards","revlog","graves","notetypes","fields","templates","decks","deck_config","tags","config","col"):
    result=[]
    for row in db.execute("SELECT * FROM "+table+" NOT INDEXED"):
        if table=="config" and row[0]=="savedFilters": continue
        if table=="config" and row[0]=="curDeck":
            # Existing deck-picker Browse selects the current deck, rewriting
            # only this row's mtime when selecting the very same ID.
            assert len(row)==4 and row[1]==-1 and isinstance(row[2],int) and isinstance(row[3],bytes)
            assert row[3]==str(deck_ids[0]).encode("utf-8")
            cur_deck.append(row[2])
            result.append([enc(row[0]),enc(row[1]),enc(row[3])])
        else:
            result.append([enc(v) for v in row])
    rows[table]=sorted(result,key=lambda r:json.dumps(r,sort_keys=True))
saved=db.execute("SELECT val FROM config WHERE key='savedFilters'").fetchall()
assert len(saved)<=1
assert len(cur_deck)==1
print(json.dumps({"rows":rows,"curDeckMtime":str(cur_deck[0]),"saved":json.loads(saved[0][0]) if saved else {}},sort_keys=True))
db.close()
`,file,deck],{encoding:'utf8',timeout:10000,maxBuffer:16*1024*1024}));
    snapshot.mediaDigest=require('node:crypto').createHash('sha256').update(bytes.subarray(end)).digest('hex');
    return snapshot;
  }
  function compareUnrelated(before,after,label) {
    assert.deepEqual(after.rows,before.rows,label+' exact unrelated rows');
    assert(BigInt(after.curDeckMtime)>=BigInt(before.curDeckMtime),label+' current deck mtime must not regress');
    assert.equal(after.mediaDigest,before.mediaDigest,label+' media bytes');
  }
  try {
    await openPage(true,'Default');
    await seed();
    const before=await inspect('before');
    assert.deepEqual(before.saved,{});
    await page.close();
    await openPage(false,'Default');
    await browse();
    await openName(q1);
    await press(btn('Cancel'),'Cancel blank name');
    await readback({});
    await save('Alpha','  '+q1+'  ');
    await readback({Alpha:q1});
    await save('Alpha',q2);
    await unique(page.locator('flt-announcement-polite[aria-live="polite"]').filter({hasText:/^A saved search already has that name$/}),'duplicate rejected announcement');
    await readback({Alpha:q1});
    await save('alpha',q2);
    await readback({Alpha:q1,alpha:q2});
    await save('Renamed',q1);
    await readback({Alpha:q1,Renamed:q1,alpha:q2});
    await list();
    const alpha=await entry('Alpha',q1);
    const renamed=await entry('Renamed',q1);
    const lower=await entry('alpha',q2);
    assert((await alpha.boundingBox()).y<(await renamed.boundingBox()).y);
    assert((await renamed.boundingBox()).y<(await lower.boundingBox()).y);
    await press(btn('Apply query for editing',alpha),'Apply only');
    await unique(row(one),'apply retains One');
    await unique(row(two),'apply retains Two');
    const search=await searchInput();
    // Flutter's inactive semantics input can have an empty DOM value.
    // Focus the actual editor before reading the production text.
    await search.click();
    const focusedSearch=search.and(page.locator(':focus'));
    await unique(focusedSearch,'focused applied query');
    await page.waitForFunction(expected=>document.activeElement.value===expected,q1+' ');
    assert.equal(await focusedSearch.inputValue(),q1+' ');
    await list();
    await press(btn('Search with this query',await entry('alpha',q2)),'Submit');
    await row(one).waitFor({state:'hidden'});
    await unique(row(two),'submitted actual Two');
    await listAfterSubmit();
    await remove('Alpha',q1,false);
    await entry('Alpha',q1);
    await remove('Alpha',q1,true);
    await entryLocator('Alpha',q1).waitFor({state:'hidden'});
    await entry('Renamed',q1);
    await entry('alpha',q2);
    await closeList();
    await press(btn('Back'),'return deck picker');
    const after=await inspect('after');
    assert.deepEqual(after.saved,{Renamed:q1,alpha:q2});
    compareUnrelated(before,after,'named search operations');
    await page.close();
    await openPage(false,'Default');
    await browse();
    await list();
    await entry('Renamed',q1);
    await entry('alpha',q2);
    await closeList();
    await press(btn('Back'),'Back to decks');
    const cold=await inspect('cold');
    compareUnrelated(after,cold,'cold persistent physical snapshot');
    assert.deepEqual(cold.saved,after.saved);
    await page.close();
    // A real page can disappear with an unconfirmed named Save. This is a
    // disposal boundary, not a claim of invoking a callback on a dead page.
    await openPage(false,'Default');
    await browse();
    await openName(q1);
    await type('Search name','Stale unconfirmed');
    await unique(page.getByRole('button',{name:'Save',exact:true,disabled:false}),'unconfirmed stale Save');
    await page.close();
    // Create the other real profile through the onboarding UI. No direct
    // profile-store or database injection is used.
    page=await context.newPage();
    page.on('pageerror',error=>errors.push(error.stack||error.message));
    await page.goto(baseUrl,{waitUntil:'networkidle'});
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await unique(page.getByText('Active profile: Default',{exact:true}),'Default before control');
    await press(btn('Profiles'),'Profiles');
    await press(page.getByRole('button',{name:/Add profile/}),'Add profile');
    await page.getByLabel('Profile name').fill(control);
    await press(btn('Add'),'Add control profile');
    await press(btn('Close'),'Close profile dialog');
    await page.close();
    await openPage(false,control);
    await seed();
    await browse();
    await list();
    await unique(page.getByText('No saved searches',{exact:true}),'independent empty control');
    await closeList();
    await save('Control',q2);
    await readback({Control:q2});
    await press(btn('Back'),'Back control');
    const other=await inspect('control');
    assert.deepEqual(other.saved,{Control:q2});
    await page.close();
    await openPage(false,'Default');
    await browse();
    await list();
    await entry('Renamed',q1);
    await entry('alpha',q2);
    await closeList();
    await press(btn('Back'),'Back original');
    const final=await inspect('final');
    compareUnrelated(cold,final,'other profile cannot mutate original');
    assert.deepEqual(final.saved,after.saved);
    assert.deepEqual(errors,[],'A11 page errors');
    console.log('A11-05 actual Web named searches and IndexedDB cold profile persistence passed');
  } catch (error) {
    // Diagnostic only: preserve the original failure and actual semantics
    // before the isolated page/context is disposed.
    if (page && !page.isClosed()) {
      try {
        console.error('A11-05 isolated semantics diagnostic', JSON.stringify(
          await page.locator('flt-semantics[role]').evaluateAll(nodes => nodes.map(node => ({
            role: node.getAttribute('role'),
            label: node.getAttribute('aria-label'),
            disabled: node.getAttribute('aria-disabled'),
            text: node.textContent,
          }))),
        ));
      } catch (diagnosticError) {
        console.error('A11-05 semantics diagnostic unavailable', String(diagnosticError));
      }
    }
    throw error;
  } finally {
    await context.close();
    await fs.rm(dir,{recursive:true,force:true});
  }
}

async function exerciseDraftImageJourney(browser) {
  // Separate storage so this test cannot change the stock backup smoke's
  // exact single-file manifest and other journey fixtures.
  const testContext = await flutterContext(browser);
  let page;
  try {
    page = await testContext.newPage();
    const button = name => page.getByRole('button', { name, exact: true });
    await page.goto(baseUrl, { waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await button('Set up Anki').click();
    await page.getByText('Active profile: Default').waitFor();
    await button('Profiles').click();
    await button(/Add profile/).click();
    await page.getByLabel('Profile name').fill('Web Work');
    await button('Add').click();
    await button(/Web Work/).first().click();
    await button('Close').click();
    await page.getByText('Active profile: Web Work').waitFor();
    await button('Open decks').click();
    await page.bringToFront();
    // Wait for the Deck Picker instead of activating Add in a closing profile dialog.
    await page.getByText('Add profile', { exact: true }).waitFor({ state: 'hidden' });
    await page.getByText('Decks', { exact: true }).waitFor();
    await verifyDraftImageMedia(page);
  } catch (error) {
    // This isolated page is still open; the stock outer catch sees the
    // unrelated main-page route after this context is closed.
    if (page && !page.isClosed()) {
      let timer;
      const describePage = page.evaluate(() => {
        const clip = value => (value ?? '').trim().slice(0, 240);
        const describe = node => ({
          role: node.getAttribute('role') ?? node.tagName,
          name: clip(node.getAttribute('aria-label') ?? node.textContent),
          value: typeof node.value === 'string' ? clip(node.value) : null,
          disabled: node.getAttribute('aria-disabled') ?? node.disabled ?? null,
        });
        return {
          active: document.activeElement ? describe(document.activeElement) : null,
          controls: Array.from(document.querySelectorAll(
            'flt-semantics-host :is(h1,h2,h3,[role="heading"],[role="textbox"],' +
            '[role="button"],[role="dialog"],[aria-live]), ' +
            'flt-text-editing-host textarea, flt-text-editing-host input:not([type="file"])',
          )).slice(0, 36).map(describe),
        };
      }).catch(() => null);
      const labels = await Promise.race([
        describePage,
        new Promise(resolve => { timer = setTimeout(() => resolve(null), 1500); }),
      ]).finally(() => clearTimeout(timer));
      console.error('A19-15 isolated editor diagnostics', JSON.stringify({
        proof: error.a19EditorProof ?? null,
        labels,
      }));
      if (error.a19EditorProof?.persisted) {
        try {
          const physical = await probeDraftImagePersistedRow(page, error.a19EditorProof);
          console.error('A19-15 read-only persisted fixture diagnostic', JSON.stringify(physical));
        } catch (probeError) {
          console.error('A19-15 persisted fixture diagnostic unavailable:', String(
            probeError?.message ?? probeError,
          ).slice(0, 280));
        }
      }
    }
    throw error;
  } finally {
    await testContext.close();
  }
}

// Failure-only supplementary evidence for the one fixture row. This does
// not grant a pass: the live editor assertion always keeps its original error.
async function probeDraftImagePersistedRow(page, {noteFront, expectedBack}) {
  const fs = require('node:fs/promises');
  const path = require('node:path');
  const { DatabaseSync } = require('node:sqlite');
  const { createHash } = require('node:crypto');
  const deadline = Date.now() + 12000;
  let timer;
  const remaining = () => {
    const budget = deadline - Date.now();
    if (budget <= 0) throw new Error('Read-only portable evidence reached its deadline');
    return budget;
  };
  const button = name => page.getByRole('button', { name, exact: true, disabled: false });
  async function read() {
    // Reuse this isolated page; a new tab would compete for the profile lease.
    await page.bringToFront();
    await page.reload({ waitUntil: 'domcontentloaded', timeout: remaining() });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter', { timeout: remaining() });
    await page.getByText('Active profile: Web Work', { exact: true })
      .waitFor({ timeout: remaining() });
    await button('Open decks').click({ timeout: remaining() });
    await page.getByRole('button', { name: /Preferences/, disabled: false })
      .click({ timeout: remaining() });
    await page.getByRole('button', { name: /Browser-local collection snapshots/, disabled: false })
      .press('Enter', { timeout: remaining() });
    const [download] = await Promise.all([
      page.waitForEvent('download', { timeout: remaining() }),
      button('Download with media').press('Enter', { timeout: remaining() }),
    ]);
    const archive = await download.path();
    remaining();
    if ((await fs.stat(archive)).size > 4 * 1024 * 1024) {
      throw new Error('Unexpectedly large isolated fixture archive');
    }
    const bytes = await fs.readFile(archive);
    if (bytes.length < 48) throw new Error('Truncated portable fixture archive');
    const start = 48 + bytes.readUInt32BE(8);
    if (start > bytes.length) throw new Error('Truncated portable fixture manifest');
    const manifest = JSON.parse(bytes.subarray(48, start));
    const end = start + manifest.database.length;
    if (!Number.isSafeInteger(manifest.database.length) ||
        manifest.database.length <= 0 || end > bytes.length) {
      throw new Error('Invalid portable fixture database bounds');
    }
    const requestedFiles = new Set(Array.from(
      expectedBack.matchAll(/<img src="([^"]+)">/g),
      match => match[1].replaceAll('&amp;', '&'),
    ));
    const media = [];
    let offset = end;
    for (const entry of manifest.media) {
      if (!Number.isSafeInteger(entry.length) || entry.length < 0 ||
          offset + entry.length > bytes.length) throw new Error('Invalid media bounds');
      if (requestedFiles.has(entry.name)) {
        media.push({
          name: entry.name,
          sha256: createHash('sha256').update(bytes.subarray(offset, offset + entry.length)).digest('hex'),
        });
      }
      offset += entry.length;
    }
    remaining();
    const dir = await fs.mkdtemp(path.join(require('node:os').tmpdir(), 'anki-a19-fixture-probe-'));
    try {
      const filename = path.join(dir, 'readonly.anki2');
      await fs.writeFile(filename, bytes.subarray(start, end), { flag: 'wx' });
      const db = new DatabaseSync(filename, { readOnly: true });
      try {
        const matches = db.prepare(
          'SELECT CAST(id AS TEXT) AS id, flds FROM notes ' +
          'WHERE substr(flds, 1, instr(flds, char(31)) - 1) = ? LIMIT 2',
        ).all(noteFront);
        return {
          expectedFront: noteFront,
          namedMedia: media,
          rows: matches.map(({id, flds}) => {
            const [front, back] = flds.split('\u001f');
            return { id, front, back: (back ?? '').slice(0, 300), exactBack: back === expectedBack };
          }),
        };
      } finally {
        db.close();
      }
    } finally {
      await fs.rm(dir, { recursive: true, force: true });
    }
  }
  try {
    return await Promise.race([
      read(),
      new Promise((_, reject) => {
        timer = setTimeout(() => reject(new Error('Read-only portable evidence exceeded 12 s')), 12000);
      }),
    ]);
  } finally {
    clearTimeout(timer);
  }
}

async function verifyDraftImageMedia(page) {
  const assert = require('node:assert/strict');
  const button = name => page.getByRole('button', { name, exact: true });
  const press = name => button(name).press('Enter');
  const savedPng = Buffer.from(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jgdcAAAAASUVORK5CYII=',
    'base64',
  );
  const selectedPng = Buffer.concat([savedPng, Buffer.from([19, 41])]);
  const filename = 'draft & proof.png';
  const distinct = 'draft & proof_1.png';
  const mediaSnapshot = () => page.evaluate(async () => {
    // SharedPreferencesAsyncWeb stores the app's encoded String under the
    // literal key. Resolve the selected profile rather than guessing by DB names.
    const encoded = window.localStorage.getItem('anki.shared.runtime.v1');
    if (encoded == null) throw new Error('Profile record is missing');
    const state = JSON.parse(JSON.parse(encoded));
    if (state.version !== 1 || !Array.isArray(state.profiles)) {
      throw new Error('Unexpected profile record');
    }
    const selected = state.profiles.find(({ id }) => id === state.activeProfileId);
    const control = state.profiles.find(({ id }) => id === 'default');
    if (selected?.name !== 'Web Work' || !control || selected.id === control.id) {
      throw new Error('Expected active Web Work and unselected Default');
    }
    const openExisting = name => new Promise((resolve, reject) => {
      const request = indexedDB.open(name);
      // This assertion must not create the supposedly persisted store.
      request.onupgradeneeded = () => request.transaction.abort();
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
      request.onblocked = () => reject(new Error('Read probe blocked: ' + name));
    });
    const profileKey = id => btoa(String.fromCharCode(...new TextEncoder().encode(id)))
      .replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
    const files = {};
    async function capture(profile) {
      const key = profileKey(profile.id);
      const base = 'anki.collection.media.v1.' + key;
      const metadata = await openExisting('anki.collection.backups.' + key);
      let current;
      try {
        current = await new Promise((resolve, reject) => {
          const tx = metadata.transaction('metadata', 'readonly');
          const request = tx.objectStore('metadata').get('active-media');
          tx.oncomplete = () => resolve(request.result);
          tx.onabort = () => reject(tx.error ?? new Error('Media pointer read aborted'));
        });
      } finally {
        metadata.close();
      }
      const name = current ?? base;
      if (typeof name !== 'string' || (name !== base && !name.startsWith(base + '.'))) {
        throw new Error('Invalid active media pointer: ' + String(name));
      }
      const db = await openExisting(name);
      try {
        const rows = await new Promise((resolve, reject) => {
          const tx = db.transaction('anki_media_v1', 'readonly');
          const result = [];
          const cursor = tx.objectStore('anki_media_v1').openCursor();
          cursor.onsuccess = () => {
            const row = cursor.result;
            if (row == null) return;
            if (typeof row.key !== 'string') {
              tx.abort();
              return;
            }
            result.push([row.key, row.value]);
            row.continue();
          };
          tx.oncomplete = () => resolve(result);
          tx.onabort = () => reject(tx.error ?? new Error('Media snapshot aborted'));
        });
        if (rows.some(([key]) => key.startsWith('\u0000apkg-stage:'))) {
          throw new Error('Unexpected APKG staging keys: ' + name);
        }
        files[name] = Object.fromEntries(await Promise.all(rows
          .filter(([key]) => !key.startsWith('\u0000'))
          .map(async ([key, value]) => {
            if (value instanceof Blob) {
              return [key, Array.from(new Uint8Array(await value.arrayBuffer()))];
            }
            if (!(value instanceof Uint8Array)) throw new Error('Unexpected media bytes: ' + key);
            return [key, Array.from(value)];
          })));
      } finally {
        db.close();
      }
      return name;
    }
    const active = await capture(selected);
    const unselected = await capture(control);
    if (active === unselected) throw new Error('Two profiles resolve to one media store');
    return { active, unselected, files };
  });
  const media = async () => (await mediaSnapshot()).files;
  const activeField = async name => {
    const input = page.getByRole('textbox', { name, exact: true });
    await input.click();
    const focused = input.and(page.locator(':focus'));
    await focused.waitFor();
    return focused;
  };
  const type = async (name, value) => {
    const focused = await activeField(name);
    await focused.evaluate(element => new Promise(resolve => {
      requestAnimationFrame(() => requestAnimationFrame(() => {
        element.select();
        resolve();
      }));
    }));
    await page.keyboard.insertText(value);
    await page.waitForFunction(expected => document.activeElement.value === expected, value);
  };
  const read = async name => (await activeField(name)).evaluate(el => el.value);
  const phaseTimeout = 8000;
  const editorHeading = name => page.getByRole('heading', { name, exact: true });
  const browseRow = front => {
    // These controlled fixture sort fields are distinct and contain no regex
    // metacharacters. The editor's actual Front is checked again after open.
    assert.match(front, /^[A-Za-z ]+$/);
    return page.getByRole('button', {
      name: new RegExp('^Sort field: ' + front),
      disabled: false,
    });
  };
  async function requireEditorFields(phase, front, expectedBack, {
    title = 'Edit note',
    persisted = false,
  } = {}) {
    const other = title === 'Edit note' ? 'Add note' : 'Edit note';
    const proof = { phase, title, noteFront: front, expectedBack, persisted, samples: {} };
    try {
      await page.bringToFront();
      await editorHeading(title).waitFor({ state: 'visible', timeout: phaseTimeout });
      await editorHeading(other).waitFor({ state: 'hidden', timeout: phaseTimeout });
      await page.getByRole('button', { name: 'Save', exact: true, disabled: false })
        .waitFor({ state: 'visible', timeout: phaseTimeout });
      for (const [label, value] of [['Front', front], ['Back', expectedBack]]) {
        const field = page.getByRole('textbox', { name: label, exact: true, disabled: false });
        const focused = field.and(page.locator(':focus'));
        await field.waitFor({ state: 'visible', timeout: phaseTimeout });
        await field.click({ timeout: phaseTimeout });
        const until = Date.now() + phaseTimeout;
        let samples = 0;
        // Flutter can rebind the semantic textbox to a different HTML input.
        // Read the currently focused *labeled locator* on each poll; never
        // infer the field from document.activeElement or a previous handle.
        while (Date.now() < until && samples < 2) {
          if (await focused.count() === 1) {
            const observed = await focused.evaluate(element => element.value ?? null,
              undefined, { timeout: Math.max(1, until - Date.now()) })
              .catch(() => null);
            proof.samples[label] = observed;
            samples = observed === value ? samples + 1 : 0;
          } else {
            samples = 0;
            if (await field.isVisible()) {
              await field.click({ timeout: Math.max(1, until - Date.now()) });
            }
          }
          if (samples < 2) await page.waitForTimeout(32);
        }
        assert.equal(samples, 2, phase + ': ' + label + ' never bound its expected live value');
        assert.equal(proof.samples[label], value);
      }
      await editorHeading(title).waitFor({ state: 'visible', timeout: phaseTimeout });
      await editorHeading(other).waitFor({ state: 'hidden', timeout: phaseTimeout });
      return proof.samples;
    } catch (error) {
      error.a19EditorProof = proof;
      throw error;
    }
  }

  async function requireBrowserRow(front) {
    await page.bringToFront();
    await editorHeading('Edit note').waitFor({ state: 'hidden', timeout: phaseTimeout });
    await editorHeading('Add note').waitFor({ state: 'hidden', timeout: phaseTimeout });
    const row = browseRow(front);
    await row.waitFor({ state: 'visible', timeout: phaseTimeout });
    return row;
  }

  async function openFixtureEditor(front, back, phase) {
    const row = await requireBrowserRow(front);
    await row.press('Enter', { timeout: phaseTimeout });
    return requireEditorFields(phase, front, back, { persisted: true });
  }

  const discardAction = page.getByRole('button', {
    name: 'Discard changes', exact: true, disabled: false,
  });
  async function requireDiscardDialog() {
    await discardAction.waitFor({ state: 'visible', timeout: phaseTimeout });
    assert.equal(await discardAction.count(), 1, 'expected one enabled discard action');
    const dialog = page.getByRole('alertdialog').filter({ has: discardAction });
    await dialog.waitFor({ state: 'visible', timeout: phaseTimeout });
    assert.equal(await dialog.count(), 1, 'expected one current discard dialog');
    return dialog;
  }
  async function confirmDiscard() {
    await requireDiscardDialog();
    await discardAction.click({ timeout: phaseTimeout });
    await discardAction.waitFor({ state: 'hidden', timeout: phaseTimeout });
  }
  async function cancelFixtureEditor(front, { dirty = false } = {}) {
    await button('Cancel').last().click({ timeout: phaseTimeout });
    if (dirty) await confirmDiscard();
    return requireBrowserRow(front);
  }

  const add = async (front, back) => {
    await press(/^More actions for Draft media proof/);
    await press('Add card');
    await type('Front', front);
    await type('Back', back);
  };
  const insert = async (bytes, expected, pickedName = filename) => {
    const back = page.getByRole('textbox', {
      name: 'Back', exact: true, disabled: false,
    });
    try {
      await page.bringToFront();
      const frontBefore = await read('Front');
      const editable = await activeField('Back');
      await page.keyboard.press('Control+End');
      // End alone can stop at a wrapped visual line rather than the field end.
      await page.waitForFunction(() => {
        const field = document.activeElement;
        return typeof field?.value === 'string' &&
          field.selectionStart === field.value.length &&
          field.selectionEnd === field.value.length;
      });
      const before = await editable.evaluate(field => field.value);
      assert.ok(!before.includes(expected), 'test must insert previously absent markup');

      // Both accessible suffix buttons have the same name. Identify the one
      // aligned with Back when Flutter exposes usable bounds. The stock
      // two-field fixture can otherwise use its known Back button order.
      const buttons = page.getByRole('button', { name: 'Insert image', exact: true });
      await buttons.first().waitFor({ state: 'visible' });
      const count = await buttons.count();
      const backBounds = await editable.boundingBox();
      const aligned = [];
      if (backBounds) {
        for (let i = 0; i < count; i++) {
          const rect = await buttons.nth(i).boundingBox();
          const middle = rect && rect.y + rect.height / 2;
          if (middle !== null && middle >= backBounds.y &&
              middle <= backBounds.y + backBounds.height) aligned.push(i);
        }
      }
      assert.ok(aligned.length === 1 || count === 2, 'could not identify Back image button');
      const target = buttons.nth(aligned.length === 1 ? aligned[0] : 1);
      const [chooser] = await Promise.all([
        page.waitForEvent('filechooser'),
        target.click(),
      ]);
      await chooser.setFiles({ name: pickedName, mimeType: 'image/png', buffer: bytes });

      // The chooser may transiently move focus or rebuild Flutter's suffix
      // semantics. Completion is an exact change in the real Back input,
      // not the nth enabled button reappearing in the accessibility tree.
      await page.bringToFront();
      await back.click();
      const focused = back.and(page.locator(':focus'));
      await focused.waitFor();
      await page.waitForFunction(
        value => document.activeElement?.value === value,
        before + expected,
      );
      assert.equal(await focused.evaluate(field => field.value), before + expected);
      assert.equal(await read('Front'), frontBefore, 'image insertion changed the Front field');
    } catch (error) {
      const controls = await page.evaluate(() => {
        const clip = value => (value ?? '').trim().slice(0, 180);
        const describe = el => ({
          role: el.getAttribute('role') ?? el.tagName,
          label: clip(el.getAttribute('aria-label') ?? el.textContent),
          value: clip(typeof el.value === 'string' ? el.value : ''),
          disabled: el.getAttribute('aria-disabled') ?? el.disabled ?? null,
        });
        return {
          active: document.activeElement ? describe(document.activeElement) : null,
          controls: Array.from(document.querySelectorAll(
            'flt-semantics-host [role="textbox"], flt-semantics-host [role="button"], ' +
            'flt-semantics-host [role="dialog"], flt-semantics-host [aria-live], ' +
            'flt-text-editing-host input:not([type="file"]), flt-text-editing-host textarea',
          )).slice(0, 25).map(describe),
        };
      }).catch(() => null);
      console.error('A19-15 image insertion diagnostics', JSON.stringify({ pickedName, expected, controls }));
      throw error;
    }
  };
  const save = async () => {
    await button('Save').click();
    // Use a reset field to prove the actual Save finished, not just a button
    // that was already enabled when the click was sent.
    await page.getByRole('button', { name: 'Save', exact: true, disabled: false }).waitFor();
    await activeField('Front');
    await page.waitForFunction(() => document.activeElement?.value === '');
    await button('Cancel').last().click();
    await button(/^Draft media proof New: /).waitFor();
  };
  await createDeck(page, 'Draft media proof', { pointerAdd: true });
  const opened = await mediaSnapshot();
  const original = opened.files;
  const key = opened.active;
  assert.ok(Object.hasOwn(original, opened.unselected), 'expected actual Default control media');
  const firstMarkup = '<img src="draft &amp; proof.png">';
  const secondMarkup = '<img src="draft &amp; proof_1.png">';

  await add('Seed media card', 'Original attachment ');
  await insert(savedPng, firstMarkup);
  assert.deepEqual(await media(), original, 'first select published before save');
  await save();
  const seed = await media();
  assert.deepEqual(seed, {
    ...original, [key]: { ...original[key], [filename]: Array.from(savedPng) },
  });

  await add('Shared media card', 'Shared attachment ' + firstMarkup);
  await save();
  assert.deepEqual(await media(), seed, 'saving a second reference changed shared media');

  await add('Canceled media card', 'Canceled attachment ');
  await insert(selectedPng, secondMarkup);
  assert.deepEqual(await media(), seed, 'same-name selection wrote before cancel');
  await button('Cancel').last().click();
  const discardDialog = await requireDiscardDialog();
  const keepDraft = discardDialog.getByRole('button', {
    name: 'Cancel', exact: true, disabled: false,
  });
  await keepDraft.waitFor({ state: 'visible', timeout: phaseTimeout });
  assert.equal(await keepDraft.count(), 1, 'expected one current keep-draft action');
  await keepDraft.click({ timeout: phaseTimeout });
  await discardAction.waitFor({ state: 'hidden', timeout: phaseTimeout });
  await requireEditorFields('declined discard retains the exact draft',
    'Canceled media card', 'Canceled attachment ' + secondMarkup, { title: 'Add note' });
  assert.deepEqual(await media(), seed, 'declined discard published or changed media');
  await button('Cancel').last().click();
  await confirmDiscard();
  await button(/^Draft media proof New: 2/).waitFor();
  assert.deepEqual(await media(), seed, 'cancel changed the media database');

  await add('Removed media card', 'Removed attachment ');
  await insert(selectedPng, secondMarkup);
  await type('Back', 'Removed attachment, no image');
  await save();
  assert.deepEqual(await media(), seed, 'unreferenced draft image was published');

  await add('Saved media card', 'Saved attachment ');
  await insert(selectedPng, secondMarkup);
  assert.deepEqual(await media(), seed, 'later select published before save');
  await save();
  const expected = { ...seed, [key]: { ...seed[key], [distinct]: Array.from(selectedPng) } };
  assert.deepEqual(await media(), expected, 'save changed unrelated media or duplicated the image');

  await page.reload({ waitUntil: 'networkidle' });
  await waitForFlutterReady(page);
  await page.locator('flt-semantics-placeholder').press('Enter');
  await page.getByText('Active profile: Web Work').waitFor();
  await button('Open decks').click();
  assert.deepEqual(await media(), expected, 'media files/bytes/other profile changed after reload');
  await button(/^Draft media proof New: 4/).waitFor();
  await press(/^More actions for Draft media proof/);
  await press('Browse cards');
  const savedFront = 'Saved media card';
  const originalSavedBack = 'Saved attachment ' + secondMarkup;
  await openFixtureEditor(savedFront, originalSavedBack, 'first open after note reload');
  const thirdMarkup = '<img src="draft &amp; proof_2.png">';
  await insert(savedPng, thirdMarkup);
  assert.deepEqual(await media(), expected, 'edit staged image leaked before cancel');
  await cancelFixtureEditor(savedFront, { dirty: true });
  await openFixtureEditor(savedFront, originalSavedBack, 'reopen the same row after edit cancel');
  assert.deepEqual(await media(), expected, 'edit cancellation changed exact persisted media');
  await cancelFixtureEditor(savedFront);
  await press('Back');
  await button(/^Draft media proof New: 4/).waitFor();
  await press(/^More actions for Draft media proof/);
  await press('Browse cards');
  await openFixtureEditor(savedFront, originalSavedBack, 'open saved note for duplicate workflow');
  await insert(savedPng, thirdMarkup);
  const exactParentBack = originalSavedBack + thirdMarkup;

  await requireEditorFields('parent before duplicate', savedFront, exactParentBack);
  await button('Change selected text').click();
  await page.getByRole('menuitem', { name: 'Duplicate as new note' }).click();
  await requireEditorFields('independent child after duplicate', savedFront, exactParentBack, {
    title: 'Add note',
  });
  assert.deepEqual(await media(), expected, 'copy opened a published draft');
  // Prove the newly focused Child Back is an independent controller, not a
  // leftover parent textarea with the same copied value.
  await type('Back', exactParentBack + ' unsaved child-only text');
  await button('Cancel').last().click();
  await confirmDiscard();
  await requireEditorFields('parent restored after child cancel', savedFront, exactParentBack);
  await button('Save').click();
  await requireBrowserRow(savedFront);
  const afterCopy = {
    ...expected,
    [key]: { ...expected[key], ['draft & proof_2.png']: Array.from(savedPng) },
  };
  assert.deepEqual(await media(), afterCopy, 'canceling nested copy released the parent image');
  await press('Back');
  await button(/^Draft media proof New: 4/).waitFor();
  // An isolated fixture writer reserves one name after two actual chooser
  // selections. Both orderings are observed in the note field rather than
  // assumed. Nonconflicting-first catches naive sequential partial writes.
  const actorBytes = Array.from(Buffer.concat([savedPng, Buffer.from([77, 19])]));
  async function injectExactConflict(collision) {
    const beforeActor = await mediaSnapshot();
    assert.equal(beforeActor.active, key);
    await page.evaluate(async ({ name, collision, actorBytes }) => {
      const db = await new Promise((resolve, reject) => {
        const request = indexedDB.open(name);
        request.onupgradeneeded = () => request.transaction.abort();
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
        request.onblocked = () => reject(new Error('Collision fixture store is blocked'));
      });
      try {
        await new Promise((resolve, reject) => {
          const tx = db.transaction('anki_media_v1', 'readwrite');
          const store = tx.objectStore('anki_media_v1');
          store.add(new Uint8Array(actorBytes), collision);
          store.put('isolated-a19-15-fixture-' + collision, '\u0000media-version');
          tx.oncomplete = resolve;
          tx.onabort = () => reject(tx.error ?? new Error('Collision fixture aborted'));
        });
      } finally {
        db.close();
      }
    }, { name: beforeActor.active, collision, actorBytes });
  }
  let persistedRaceMedia = afterCopy;
  // Flutter also mirrors this message into its separate announcement host.
  const conflictNotice = page.locator('flt-semantics-host').getByText(
    'An image name is no longer available. Remove its image markup and insert the image again before saving.',
    { exact: true },
  );
  const activeSave = page.getByRole('button', { name: 'Save', exact: true, disabled: false });
  async function rejectCollision({ note, collision, extra, collisionFirst, recover }) {
    const conflictMarkup = '<img src="' + collision + '">';
    const freeMarkup = '<img src="' + extra + '">';
    await add(note, 'Collision attachment ');
    const choose = [
      [savedPng, freeMarkup, extra],
      [selectedPng, conflictMarkup, collision],
    ];
    if (collisionFirst) choose.reverse();
    for (const selection of choose) await insert(...selection);
    const expectedDraft = await read('Back');
    assert.equal(expectedDraft, 'Collision attachment ' + choose[0][1] + choose[1][1],
      'HTML order differs from the requested publication ordering');
    assert.deepEqual(await media(), persistedRaceMedia,
      'a candidate image was published before Save');
    await injectExactConflict(collision);
    persistedRaceMedia = {
      ...persistedRaceMedia,
      [key]: { ...persistedRaceMedia[key], [collision]: actorBytes },
    };
    assert.deepEqual(await media(), persistedRaceMedia,
      'isolated fixture changed more than its race file');
    // Prove the active Add belongs to this exact case, and that the notice
    // was not already rendered before the Save which should cause it.
    await requireEditorFields('active draft before collision Save', note, expectedDraft, {
      title: 'Add note',
    });
    await activeSave.waitFor({ state: 'visible', timeout: phaseTimeout });
    assert.equal(await conflictNotice.isVisible(), false, 'stale collision notice before Save');
    await activeSave.click({ timeout: phaseTimeout });
    await conflictNotice.waitFor({ state: 'visible', timeout: phaseTimeout });
    assert.equal(await read('Back'), expectedDraft,
      'conflict changed the user draft');
    assert.deepEqual(await media(), persistedRaceMedia,
      'batch conflict overwrote a file or partially published a free name');
    if (!recover) {
      await button('Cancel').last().click();
      await confirmDiscard();
      await editorHeading('Add note').waitFor({ state: 'hidden', timeout: phaseTimeout });
      await conflictNotice.waitFor({ state: 'hidden', timeout: phaseTimeout });
      await page.getByRole('button', {
        name: /^Draft media proof New: 4(?:\s|$)/, exact: true, disabled: false,
      }).waitFor({ state: 'visible', timeout: phaseTimeout });
      await page.getByRole('button', {
        name: /^More actions for Draft media proof/, exact: true, disabled: false,
      }).waitFor({ state: 'visible', timeout: phaseTimeout });
      return;
    }
    // Resolve the conflict in the actual editor by retaining only the other
    // image reference; do not delete or adopt the fixture's media by name.
    await type('Back', 'Recovered attachment ' + freeMarkup);
    await save();
    await conflictNotice.waitFor({ state: 'hidden', timeout: phaseTimeout });
    persistedRaceMedia = {
      ...persistedRaceMedia,
      [key]: { ...persistedRaceMedia[key], [extra]: Array.from(savedPng) },
    };
    assert.deepEqual(await media(), persistedRaceMedia,
      'legitimate retry did not publish exactly the remaining free image');
  }
  await rejectCollision({
    note: 'Collision editor card', collision: 'race-last.png',
    extra: 'free-first.png', collisionFirst: false, recover: false,
  });
  await rejectCollision({
    note: 'Recovered collision card', collision: 'race-first.png',
    extra: 'free-last.png', collisionFirst: true, recover: true,
  });

  await page.reload({ waitUntil: 'networkidle' });
  await waitForFlutterReady(page);
  await page.locator('flt-semantics-placeholder').press('Enter');
  await page.getByText('Active profile: Web Work').waitFor();
  await button('Open decks').click();
  await button(/^Draft media proof New: 5(?:\s|$)/).waitFor();
  assert.deepEqual(await media(), persistedRaceMedia,
    'collision or edit changed persistence across reload');
  await press(/^More actions for Draft media proof/);
  await press('Browse cards');
  await button(/^Sort field: Saved media card/).waitFor();
  assert.equal(await button(/^Sort field: Collision editor card/).count(), 0,
    'failed collision save created a note');
  const recoveredFront = 'Recovered collision card';
  await openFixtureEditor(recoveredFront, 'Recovered attachment <img src="free-last.png">',
    'resolved draft persisted the exact free reference');
  await cancelFixtureEditor(recoveredFront);
  await openFixtureEditor(savedFront, exactParentBack,
    'persisted edit retained existing and newly saved media references');
  await cancelFixtureEditor(savedFront);
  const seedFront = 'Seed media card';
  await openFixtureEditor(seedFront, 'Original attachment ' + firstMarkup,
    'unrelated note kept its original shared media reference');
  await cancelFixtureEditor(seedFront);
  const sharedFront = 'Shared media card';
  await openFixtureEditor(sharedFront, 'Shared attachment ' + firstMarkup,
    'second persisted note kept its shared media reference');
  await cancelFixtureEditor(sharedFront);
  await press('Back');
  console.log('A19-15 exact-name race did not overwrite or partially publish the batch');
  console.log('A19-15 real draft image chooser, cancel, save and reload preserved exact note and media');
  console.log('A19-15 canceling a nested copy did not release the parent draft image');

  // Use the actual picker and a canonically decomposed UTF-8 basename.
  const decomposed = 'Cafe\u0301 preuve.png';
  const canonical = 'Caf\u00e9 preuve.png';
  const unicodeMarkup = '<img src="' + canonical + '">';
  assert.notEqual(decomposed, canonical);
  assert.equal(decomposed.normalize('NFC'), canonical);
  await add('Unicode media card', 'Unicode attachment ');
  await insert(selectedPng, unicodeMarkup, decomposed);
  assert.equal(await read('Back'), 'Unicode attachment ' + unicodeMarkup);
  assert.deepEqual(await media(), persistedRaceMedia, 'Unicode selection published before Save');
  await save();
  await button(/^Draft media proof New: 6(?:\s|$)/).waitFor();
  const expectedUnicode = {
    ...persistedRaceMedia,
    [key]: { ...persistedRaceMedia[key], [canonical]: Array.from(selectedPng) },
  };
  assert.deepEqual(await media(), expectedUnicode, 'Unicode Save did not publish exact NFC name and bytes');

  await page.reload({ waitUntil: 'networkidle' });
  await waitForFlutterReady(page);
  await page.locator('flt-semantics-placeholder').press('Enter');
  await page.getByText('Active profile: Web Work').waitFor();
  await button('Open decks').click();
  assert.deepEqual(await media(), expectedUnicode, 'Unicode media or control profile changed on reload');
  await button(/^Draft media proof New: 6(?:\s|$)/).waitFor();
  await press(/^More actions for Draft media proof/);
  await press('Browse cards');
  const unicodeFront = 'Unicode media card';
  await openFixtureEditor(unicodeFront, 'Unicode attachment ' + unicodeMarkup,
    'reloaded Unicode note kept exact NFC reference');
  await cancelFixtureEditor(unicodeFront);
  await press('Back');
  console.log('A19-15 decomposed chooser filename saved and reopened with exact NFC note and media');
}


// Keep this after the ordinary profile/restore journey. It mutates only the
// disposable test origin's selector while checking real collection data.
async function exerciseMissingSelectedCollection(page, { profileKey, generation }) {
  const assert = require('node:assert/strict');
  const backup = 'anki.collection.backups.' + profileKey;
  const legacyKey = 'anki.collection.active.' + profileKey;
  const defaultMedia = 'anki.collection.media.v1.' + profileKey;
  const controlKey = 'ZGVmYXVsdA'; // collectionProfileKey(ProfileId.default)
  const controlDatabase = 'anki.collection.sqlite.v1';
  const missingAuthoritative = 'anki.collection.restore.' + profileKey + '.a21-missing-idb';
  const missingLegacy = 'anki.collection.restore.' + profileKey + '.a21-missing-legacy';
  const guidance =
    'The collection is closed. Reload when browser storage is available to reopen it.';
  assert.notEqual(profileKey, controlKey);
  assert.ok(generation.startsWith('anki.collection.restore.' + profileKey + '.'));

  await page.addInitScript((observedNames) => {
    const open = IDBFactory.prototype.open;
    window.a21StartupProbeCounts = Object.create(null);
    IDBFactory.prototype.open = function(name, ...args) {
      if (observedNames.includes(name)) {
        const counters = window.a21StartupProbeCounts;
        counters[name] = (counters[name] ?? 0) + 1;
      }
      return open.call(this, name, ...args);
    };
  }, [backup, missingAuthoritative, missingLegacy]);

  const browserRead = (action, args = {}) => page.evaluate(async ({
    action, args, backup, legacyKey,
  }) => {
    const requestResult = request => new Promise((resolve, reject) => {
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    const openExisting = name => new Promise((resolve, reject) => {
      const request = indexedDB.open(name);
      let abortedNew = false;
      let blocked = false;
      request.onupgradeneeded = event => {
        abortedNew = event.oldVersion === 0;
        request.transaction.abort();
      };
      request.onerror = () => {
        if (abortedNew && request.error?.name === 'AbortError') resolve(null);
        else reject(request.error);
      };
      request.onsuccess = () => {
        if (blocked) request.result.close();
        else resolve(request.result);
      };
      request.onblocked = () => {
        blocked = true;
        reject(new Error('Fixture database open blocked'));
      };
    });
    async function existing(name, read) {
      const database = await openExisting(name);
      if (!database) throw new Error('Fixture database missing: ' + name);
      try {
        return await read(database);
      } finally {
        database.close();
      }
    }

    if (action === 'absent') {
      const database = await openExisting(args.name);
      if (!database) return true;
      database.close();
      return false;
    }
    if (action === 'roster') {
      if (typeof indexedDB.databases !== 'function') return null;
      return (await indexedDB.databases()).map(entry => entry.name).sort();
    }
    if (action === 'selection') {
      return existing(backup, async (database) => {
        const store = database.transaction('metadata', 'readonly').objectStore('metadata');
        const [count, selected, media] = await Promise.all([
          requestResult(store.count('active-generation')),
          requestResult(store.get('active-generation')),
          requestResult(store.get('active-media')),
        ]);
        return {
          present: count !== 0,
          selected: selected ?? null,
          legacy: localStorage.getItem(legacyKey),
          media: media ?? null,
        };
      });
    }
    if (action === 'setSelection') {
      await existing(backup, database => new Promise((resolve, reject) => {
        const transaction = database.transaction('metadata', 'readwrite');
        const metadata = transaction.objectStore('metadata');
        transaction.oncomplete = resolve;
        transaction.onabort = () => reject(transaction.error);
        transaction.onerror = () => reject(transaction.error);
        if (args.present) metadata.put(args.selected, 'active-generation');
        else metadata.delete('active-generation');
      }));
      if (args.legacy === null) localStorage.removeItem(legacyKey);
      else localStorage.setItem(legacyKey, args.legacy);
      return;
    }
    if (action === 'media') {
      return existing(args.name, async (database) => {
        const value = await requestResult(database.transaction('anki_media_v1', 'readonly')
          .objectStore('anki_media_v1').get('fixture.png'));
        if (value == null) return null;
        const buffer = value instanceof Blob ? await value.arrayBuffer() : value;
        return Array.from(new Uint8Array(buffer));
      });
    }
    if (action !== 'database') throw new Error('Unknown fixture operation');
    // Read only the pinned sqlite3 3.9.1 IndexedDB VFS format. Never write
    // collection bytes or play a grade to manufacture readback evidence.
    return existing(args.name, async (database) => {
      const files = database.transaction('files', 'readonly').objectStore('files');
      const filename = 'profiles/' + args.key + '/collection.anki2';
      const [entries, ids] = await Promise.all([
        requestResult(files.getAll()),
        requestResult(files.getAllKeys()),
      ]);
      const index = entries.findIndex(entry =>
        entry.name === filename || entry.name === '/' + filename);
      if (index < 0) throw new Error('Persisted fixture collection file not found');
      const size = entries[index].length;
      if (!Number.isSafeInteger(size) || size < 4096 || size > 8 * 1024 * 1024) {
        throw new Error('Unexpected fixture database size');
      }
      const bytes = new Uint8Array(size);
      const conversions = [];
      const blocks = database.transaction('blocks', 'readonly').objectStore('blocks');
      const range = IDBKeyRange.bound([ids[index], 0], [ids[index], size - 1]);
      await new Promise((resolve, reject) => {
        const request = blocks.openCursor(range);
        request.onerror = () => reject(request.error);
        request.onsuccess = () => {
          const cursor = request.result;
          if (!cursor) return resolve();
          const offset = cursor.key[1];
          const value = cursor.value;
          const buffer = value instanceof Blob ? value.arrayBuffer() : Promise.resolve(value);
          conversions.push(buffer.then(raw => {
            bytes.set(new Uint8Array(raw).subarray(0, size - offset), offset);
          }));
          cursor.continue();
        };
      });
      await Promise.all(conversions);
      return Array.from(bytes);
    });
  }, { action, args, backup, legacyKey });

  const before = await browserRead('selection');
  assert.equal(before.present, true);
  assert.equal(before.selected, generation);
  // The healthy legacy mirror is intentionally stale in the authoritative
  // failure case, so silently falling back cannot pass the UI assertions.
  const media = before.media ?? defaultMedia;
  const control = await browserRead('database', { name: controlDatabase, key: controlKey });
  const selectedBefore = await browserRead('database', { name: generation, key: profileKey });
  assert.equal(Buffer.from(control).subarray(0, 16).toString(), 'SQLite format 3\0');
  assert.deepEqual(await browserRead('media', { name: media }), [0, 255, 42]);
  const originalRoster = await browserRead('roster');
  const retry = () => page.getByRole('button', { name: 'Try again', exact: true });
  const waitForMissing = () => page.getByText(guidance).waitFor({ timeout: 60000 });

  async function failAndRetry({ present, selected, legacy, missingName }) {
    await browserRead('setSelection', { present, selected, legacy });
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    const waitForFailure = async () => {
      if (missingName) {
        await waitForMissing();
      } else {
        await page.getByText('Collection could not be opened', { exact: true })
          .waitFor({ timeout: 60000 });
        await page.getByText(guidance).waitFor({ state: 'hidden' });
      }
    };
    await waitForFailure();
    async function assertNoChanges() {
      assert.deepEqual(await browserRead('selection'), { present, selected, legacy, media: before.media });
      if (missingName) {
        assert.equal(await browserRead('absent', { name: missingName }), true);
      }
      assert.deepEqual(await browserRead('media', { name: media }), [0, 255, 42]);
      assert.deepEqual(await browserRead('roster'), originalRoster);
      assert.deepEqual(await browserRead('database', { name: generation, key: profileKey }), selectedBefore);
      assert.deepEqual(await browserRead('database', { name: controlDatabase, key: controlKey }), control);
    }
    await assertNoChanges();
    const observed = missingName ?? backup;
    const probes = await page.evaluate(name => window.a21StartupProbeCounts[name] ?? 0, observed);
    await retry().click();
    await page.waitForFunction(({ name, previous }) =>
      (window.a21StartupProbeCounts[name] ?? 0) > previous,
    { name: observed, previous: probes });
    await waitForFailure();
    await assertNoChanges();
  }
  await failAndRetry({ present: true, selected: missingAuthoritative, legacy: generation,
    missingName: missingAuthoritative });
  await failAndRetry({ present: false, selected: null, legacy: missingLegacy,
    missingName: missingLegacy });
  // A stored null is not an absent authoritative key. Even with a healthy
  // mirror, it is a generic error, and startup must not promote the mirror.
  await failAndRetry({ present: true, selected: null, legacy: generation });

  // Only the synthetic selector is repaired, on the same error screen.
  await browserRead('setSelection', { present: false, selected: null, legacy: generation });
  // In this disposable context, queue a real version change behind the
  // existing-only probe before the app can start its VFS open. Abort the
  // upgrade, so the healthy collection is never rewritten. If the probe
  // waits for a second open while still holding its first handle, neither
  // the upgrade nor the normal open can settle.
  await page.evaluate(name => {
    const open = IDBFactory.prototype.open;
    window.a21QueueOrder = [];
    let installed = false;
    IDBFactory.prototype.open = function(target, ...args) {
      const request = open.call(this, target, ...args);
      if (target !== name) return request;
      if (args.length === 0 && !installed) {
        installed = true;
        request.addEventListener('success', () => {
          window.a21QueueOrder.push('queued-upgrade');
          const pending = open.call(this, name, 2);
          pending.onupgradeneeded = () => {
            window.a21QueueOrder.push('abort-upgrade');
            pending.transaction.abort();
          };
          pending.onerror = () =>
            window.a21QueueOrder.push('upgrade-' + pending.error?.name);
          pending.onsuccess = () => {
            pending.result.close();
            window.a21QueueOrder.push('unexpected-upgrade-success');
          };
        }, { once: true });
      } else if (args[0] === 1) {
        window.a21QueueOrder.push('vfs-open');
      }
      return request;
    };
  }, generation);
  await retry().click();
  await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
  await page.waitForFunction(() => window.a21QueueOrder.includes('upgrade-AbortError'));
  const queue = await page.evaluate(() => window.a21QueueOrder);
  assert.equal(queue.filter(item => item === 'queued-upgrade').length, 1);
  assert.equal(queue.filter(item => item === 'abort-upgrade').length, 1);
  assert.ok(queue.indexOf('vfs-open') > queue.indexOf('queued-upgrade'));
  assert.equal(queue.includes('unexpected-upgrade-success'), false);
  await page.getByRole('button', { name: 'Open decks' }).click();
  await page.getByRole('button', { name: /Before snapshot/ }).first().waitFor();
  assert.deepEqual(await browserRead('selection'), {
    present: true, selected: generation, legacy: generation, media: before.media,
  });
  assert.deepEqual(await browserRead('media', { name: media }), [0, 255, 42]);
  assert.deepEqual(await browserRead('database', { name: controlDatabase, key: controlKey }), control);

  const fs = require('node:fs/promises');
  const path = require('node:path');
  const { DatabaseSync } = require('node:sqlite');
  const dir = await fs.mkdtemp(path.join(require('node:os').tmpdir(), 'anki-startup-'));
  async function readDurableRows(bytes, label) {
    const filename = path.join(dir, label + '.anki2');
    await fs.writeFile(filename, Buffer.from(bytes), { flag: 'wx' });
    const db = new DatabaseSync(filename, { readOnly: true });
    try {
      const rows = table => {
        const query = db.prepare('SELECT * FROM ' + table + ' ORDER BY id');
        query.setReadBigInts(true);
        return query.all();
      };
      return { notes: rows('notes'), cards: rows('cards'), revlog: rows('revlog') };
    } finally {
      db.close();
    }
  }
  try {
    const beforeRows = await readDurableRows(selectedBefore, 'before');
    const afterBytes = await browserRead('database', { name: generation, key: profileKey });
    const afterRows = await readDurableRows(afterBytes, 'after');
    assert.deepEqual(afterRows, beforeRows);
    const note = afterRows.notes.find(row => row.flds.includes('Journey question'));
    assert.ok(note, 'Journey note was not physically reopened');
    const card = afterRows.cards.find(row => row.nid === note.id);
    assert.ok(card, 'Journey card identity was not physically reopened');
    assert.deepEqual(afterRows.revlog.filter(row => row.cid === card.id).map(row => row.ease), [3n]);
  } finally {
    await fs.rm(dir, { recursive: true, force: true });
  }
}


async function exerciseMixedCsvNoteTypes(browser) {
  const context = await flutterContext(browser);
  const assert = require('node:assert/strict');
  const fs = require('node:fs/promises');
  const path = require('node:path');
  const { execFileSync } = require('node:child_process');
  // Read only the test's exported disposable copy. Register the schema's
  // collation in Python's SQLite (node:sqlite cannot register it). A full
  // table scan must not compare names or depend on a substitute comparator.
  const readPhysicalRows = `
import base64
import json
from pathlib import Path
import sqlite3
import sys

db = sqlite3.connect(Path(sys.argv[1]).resolve().as_uri() + "?mode=ro&immutable=1", uri=True)
def forbidden_comparison(left, right):
    raise AssertionError("raw snapshot unexpectedly compared unicase text")
def serialize(value):
    if isinstance(value, int):
        return {"int64": str(value)}
    if isinstance(value, bytes):
        return {"blob": base64.b64encode(value).decode("ascii")}
    return value
try:
    db.execute("PRAGMA query_only = ON")
    db.create_collation("unicase", forbidden_comparison)
    db.row_factory = sqlite3.Row
    tables = ("notes", "cards", "revlog", "decks", "graves", "notetypes", "fields", "templates")
    result = {
        table: [
            {name: serialize(row[name]) for name in row.keys()}
            for row in db.execute("SELECT * FROM " + table + " NOT INDEXED")
        ]
        for table in tables
    }
    print(json.dumps(result, allow_nan=False))
finally:
    db.close()
`;
  const dir = await fs.mkdtemp(path.join(require('node:os').tmpdir(), 'anki-mixed-csv-'));
  const controlName = 'CSV control';
  const targetName = 'Default';
  let diagnosticPage;
  async function openPage(first, wanted) {
    const p = await context.newPage();
    diagnosticPage = p;
    await p.bringToFront();
    await p.goto(baseUrl, { waitUntil: 'networkidle' });
    await waitForFlutterReady(p);
    await p.locator('flt-semantics-placeholder').press('Enter');
    const button = (name) => p.getByRole('button', { name, exact: true });
    if (first) {
      await p.getByText('Welcome to Anki').waitFor();
      await button('Set up Anki').click();
    }
    if (first) {
      await p.getByText('Active profile: Default').waitFor();
      await button('Profiles').click();
      await p.getByRole('button', { name: /Add profile/ }).click();
      await p.getByLabel('Profile name').fill(controlName);
      await button('Add').click();
      await button('Close').click();
    }
    const active = p.getByText('Active profile: ' + wanted, { exact: true });
    // The preference may select the newly added control or retain the old one.
    await p.getByText(/^Active profile: /).waitFor();
    if (!(await active.isVisible())) {
      await button('Profiles').click();
      await p.getByRole('button', { name: wanted }).first().click();
      await button('Close').click();
    }
    await active.waitFor();
    await button('Open decks').click();
    return p;
  }

  async function inspect(p, label) {
    await p.getByRole('button', { name: 'Preferences' }).click();
    await p.getByRole('button', { name: /Browser-local collection snapshots/ }).press('Enter');
    await p.bringToFront();
    const exportButton = p.getByRole('button', {
      name: 'Download with media', exact: true, disabled: false,
    });
    await exportButton.waitFor();
    const [download] = await Promise.all([
      p.waitForEvent('download'), exportButton.press('Enter'),
    ]);
    const bytes = await fs.readFile(await download.path());
    const offset = 48 + bytes.readUInt32BE(8);
    const manifest = JSON.parse(bytes.subarray(48, offset));
    const filename = path.join(dir, label + '.anki2');
    await fs.writeFile(filename, bytes.subarray(offset, offset + manifest.database.length), { flag: 'wx' });
    const output = execFileSync('python3', ['-c', readPhysicalRows, filename], {
      encoding: 'utf8', timeout: 10000, maxBuffer: 16 * 1024 * 1024,
    });
    const tables = JSON.parse(output, (_, value) => {
      if (value && typeof value === 'object') {
        if (Object.hasOwn(value, 'int64')) return BigInt(value.int64);
        if (Object.hasOwn(value, 'blob')) return Buffer.from(value.blob, 'base64');
      }
      return value;
    });
    const scan = (table, ...keys) => tables[table].sort((left, right) => {
      for (const key of keys) {
        if (left[key] < right[key]) return -1;
        if (left[key] > right[key]) return 1;
      }
      return 0;
    });
    const notetypeRows = scan('notetypes', 'id');
    const fields = scan('fields', 'ntid', 'ord');
    const widths = new Map();
    for (const { ntid } of fields) widths.set(ntid, (widths.get(ntid) ?? 0n) + 1n);
    return {
      types: notetypeRows.map(({ id, name }) => ({ id, name, width: widths.get(id) ?? 0n })),
      notes: scan('notes', 'id'),
      cards: scan('cards', 'id'),
      revlog: scan('revlog', 'id'),
      decks: scan('decks', 'id'),
      graves: scan('graves', 'oid', 'type'),
      fields,
      templates: scan('templates', 'ntid', 'ord'),
      notetypeRows,
      mediaDigest: require('node:crypto').createHash('sha256')
        .update(bytes.subarray(offset + manifest.database.length)).digest('hex'),
    };
  }

  const button = (p, name) => p.getByRole('button', { name, exact: true });
  async function assertUnique(locator, label) {
    await locator.waitFor();
    assert.equal(await locator.count(), 1, label);
  }
  async function seedActualRating(p, deck, marker) {
    await p.bringToFront();
    // The outgoing profile dialog also exposes an exact "Add" button.
    // Wait for Deck Picker before activating its Add with a real pointer.
    await p.getByText('Add profile', { exact: true }).waitFor({ state: 'hidden' });
    await p.getByText('Decks', { exact: true }).waitFor();
    await createDeck(p, deck, { pointerAdd: true });
    await p.getByRole('button', { name: new RegExp('^More actions for ' + deck) }).press('Enter');
    await button(p, 'Add card').press('Enter');
    async function typeField(name, value) {
      const input = p.getByRole('textbox', { name, exact: true });
      await input.click();
      const focused = input.and(p.locator(':focus'));
      await focused.waitFor();
      await focused.evaluate(element => new Promise(resolve => {
        requestAnimationFrame(() => requestAnimationFrame(() => {
          element.select();
          resolve();
        }));
      }));
      await p.keyboard.insertText(value);
      await p.waitForFunction(expected => document.activeElement.value === expected, value);
    }
    await typeField('Front', marker);
    await typeField('Back', marker + ' answer');
    const save = p.getByRole('button', { name: 'Save', exact: true, disabled: false });
    await save.waitFor();
    await save.click();
    // Match the stock Add journey: wait for the editor to become usable,
    // then prove the new card from the deck count and subsequent real review.
    await save.waitFor();
    await button(p, 'Cancel').last().click();
    await p.getByRole('button', { name: new RegExp('^' + deck + ' New: 1') }).waitFor();
    const study = p.getByRole('button', { name: new RegExp('^Study ' + deck) });
    await assertUnique(study, 'Study action for ' + deck);
    await study.press('Enter');
    await p.getByText(marker, { exact: true }).waitFor();
    await button(p, 'Show answer').click();
    await p.getByText(marker + ' ' + marker + ' answer', { exact: true }).waitFor();
    await button(p, 'Good').click();
    await button(p, 'Good').waitFor({ state: 'hidden' });
    await button(p, 'Back').press('Enter');
    await p.getByRole('button', { name: new RegExp('^' + deck + ' New: 0') }).waitFor();
  }

  async function previewCsv(p, name, lines) {
    await p.bringToFront();
    await p.getByRole('button', { name: /^Add/ }).first().press('Enter');
    const [chooser] = await Promise.all([
      p.waitForEvent('filechooser'), button(p, 'Import').click(),
    ]);
    await chooser.setFiles({
      name, mimeType: 'text/csv', buffer: Buffer.from([...lines, ''].join('\n')),
    });
    const preview = p.getByRole('alertdialog').filter({ hasText: 'Import CSV' });
    await preview.waitFor();
    return preview;
  }

  try {
    const control = await openPage(true, controlName);
    await seedActualRating(control, 'Control evidence', 'Control rated fixture');
    const controlBefore = await inspect(control, 'control-before');
    assert.equal(controlBefore.notes.length, 1);
    assert.equal(controlBefore.cards.length, 1);
    assert.equal(controlBefore.revlog.length, 1);
    assert.equal(controlBefore.revlog[0].ease, 3n);
    await control.close();

    const invalidPage = await openPage(false, targetName);
    await seedActualRating(invalidPage, 'Target evidence', 'Target rated fixture');
    const baseline = await inspect(invalidPage, 'before');
    assert.equal(baseline.notes.length, 1);
    assert.equal(baseline.cards.length, 1);
    assert.equal(baseline.revlog.length, 1);
    assert.equal(baseline.revlog[0].ease, 3n);
    assert.notDeepEqual(baseline.notes, controlBefore.notes);
    await backToDeckPicker(invalidPage);
    const bad = await previewCsv(invalidPage, 'bad-last-row.csv', [
      '#separator:comma',
      '#notetype column:2',
      'Target rated fixture,Basic,MUST NOT REPLACE',
      '"Prefix note two\ncontinued",Basic,Answer',
      'Prefix note three,Basic,Answer',
      'Broken logical row,__test_missing_note_type_8D93__,Answer',
    ]);
    await bad.getByText(/Check the deck, note type and field mapping for CSV row 4/).waitFor();
    await bad.getByRole('button', { name: 'Import', exact: true, disabled: true }).waitFor();
    await bad.getByRole('button', { name: 'Cancel', exact: true }).click();
    await invalidPage.close();

    const controlAfterBad = await openPage(false, controlName);
    assert.deepEqual(await inspect(controlAfterBad, 'control-after-bad'), controlBefore);
    await controlAfterBad.close();

    const p = await openPage(false, targetName);
    assert.deepEqual(await inspect(p, 'target-after-bad'), baseline);
    const basic = baseline.types.find((type) => type.name === 'Basic');
    const wide = baseline.types.find((type) => type.name === 'Basic (optional reversed card)');
    assert.equal(basic?.width, 2n, 'Missing two-field production stock type');
    assert.equal(wide?.width, 3n, 'Missing three-field production stock type');
    await backToDeckPicker(p);
    const preview = await previewCsv(p, 'mixed-note-types.csv', [
      '#separator:comma',
      '#notetype column:2',
      'Same front,Basic,Short back,',
      'Same front,' + wide.id.toString() + ',Wide back,yes',
    ]);
    await preview.getByText(/Same front/).first().waitFor();
    const submit = preview.getByRole('button', { name: 'Import', exact: true, disabled: false });
    await submit.click();
    await p.locator('flt-semantics-host')
      .getByText('Import complete: 2 new, 0 updated', { exact: true })
      .waitFor();
    const committed = await inspect(p, 'committed');
    assert.deepEqual(committed.revlog, baseline.revlog);
    for (const note of baseline.notes) assert.deepEqual(committed.notes.find((n) => n.id === note.id), note);
    for (const card of baseline.cards) assert.deepEqual(committed.cards.find((c) => c.id === card.id), card);
    const added = committed.notes.filter((note) => !baseline.notes.some((n) => n.id === note.id));
    assert.equal(added.length, 2);
    const short = added.find((note) => note.mid === basic.id);
    const long = added.find((note) => note.mid === wide.id);
    assert.deepEqual(short?.flds.split('\x1f'), ['Same front', 'Short back']);
    assert.deepEqual(long?.flds.split('\x1f'), ['Same front', 'Wide back', 'yes']);
    const shortCards = committed.cards.filter((card) => card.nid === short.id);
    const longCards = committed.cards.filter((card) => card.nid === long.id);
    assert.equal(shortCards.length, 1);
    assert.equal(longCards.length, 2);
    assert.ok([...shortCards, ...longCards].every((card) => card.reps === 0n && card.queue === 0n));
    await p.close(); // Release the real profile lock before reopening the same origin.
    const reopenedPage = await openPage(false, targetName);
    const reopened = await inspect(reopenedPage, 'reopened');
    assert.deepEqual(reopened, committed);
    await reopenedPage.close();
    const controlAfterGood = await openPage(false, controlName);
    assert.deepEqual(await inspect(controlAfterGood, 'control-after-good'), controlBefore);
    await controlAfterGood.close();
    console.log('Mixed CSV stock types persisted with exact field mapping across close/reopen');
  } catch (error) {
    if (diagnosticPage && !diagnosticPage.isClosed()) {
      try {
        const labels = await diagnosticPage.locator('flt-semantics').allTextContents();
        console.error('Mixed CSV fixture active page', diagnosticPage.url(), labels.slice(0, 220));
      } catch (diagnosticError) {
        console.error('Mixed CSV fixture diagnostics unavailable', String(diagnosticError));
      }
    }
    throw error;
  } finally {
    await context.close();
    await fs.rm(dir, { recursive: true, force: true });
  }
}

async function verifyPortableBackup(page, browser) {
  // Seed a binary attachment in the active, disposable Web Work profile.
  await page.evaluate(async () => {
    const name = (await indexedDB.databases()).find(({name}) =>
      name.startsWith('anki.collection.media.v1.') && !name.endsWith('ZGVmYXVsdA')).name;
    const db = await new Promise((resolve, reject) => {
      const req = indexedDB.open(name);
      req.onsuccess = () => resolve(req.result);
      req.onerror = () => reject(req.error);
    });
    await new Promise((resolve, reject) => {
      const tx = db.transaction('anki_media_v1','readwrite');
      tx.oncomplete = resolve;
      tx.onabort = () => reject(tx.error);
      // IndexedDB structured cloning of Blob is unreliable in WebKit's
      // ephemeral automation contexts; Uint8Array is the durable media form.
      tx.objectStore('anki_media_v1').put(new Uint8Array([0,255,42]),'fixture.png');
    });
    db.close();
  });
  const download = async p => {
    const [file] = await Promise.all([
      p.waitForEvent('download'),
      p.getByRole('button',{name:'Download with media'}).press('Enter'),
    ]);
    return require('node:fs/promises').readFile(await file.path());
  };
  const bytes = await download(page);
  const fs = require('node:fs/promises');
  const path = require('node:path');
  const dir = await fs.mkdtemp(path.join(require('node:os').tmpdir(), 'anki-restore-'));
  const backup = path.join(dir, 'portable.ankibackup');
  const fresh = await flutterContext(browser);
  try {
    // Pass the downloaded file through the browser's disk-backed chooser.
    // A synthetic File built from a buffer can have different stream behavior.
    await fs.writeFile(backup, bytes);
    const p = await fresh.newPage();
    p.on('pageerror', error => console.error('Restore page error:', error.message));
    const button = name => p.getByRole('button',{name,exact:true});
    await p.goto(baseUrl,{waitUntil:'networkidle'});
    await waitForFlutterReady(p);
    await p.locator('flt-semantics-placeholder').press('Enter');
    await button('Set up Anki').click();
    await button('Open decks').click();
    await p.getByRole('button',{name:/Preferences/}).click();
    await p.getByRole('button',{name:/Browser-local collection snapshots/}).press('Enter');
    // Fail only the second open of the new media store, after staging and
    // switching both pointers. Reopening the previous pair must still work.
    await p.evaluate(() => {
      const open = IDBFactory.prototype.open;
      const seen = new Set();
      IDBFactory.prototype.open = function(name, ...args) {
        if (name.startsWith('anki.collection.media.v1.ZGVmYXVsdA.')) {
          if (seen.has(name)) {
            IDBFactory.prototype.open = open;
            window.failedPortableReopen = true;
            throw new Error('Injected media reopen failure');
          }
          seen.add(name);
        }
        return open.call(this, name, ...args);
      };
    });
    for (let attempt = -1; attempt < 3; attempt++) {
      await p.bringToFront();
      const [chooser] = await Promise.all([
        p.waitForEvent('filechooser'),
        button('Restore from file').press('Enter'),
      ]);
      await chooser.setFiles(backup);
      try {
        await button('Restore').press('Enter', { timeout: 60000 });
      } catch (error) {
        const state = await p.evaluate(async () => ({
          labels: [...document.querySelectorAll('flt-semantics')].map(e => e.innerText).filter(Boolean).slice(-20),
          storage: await navigator.storage.estimate(),
        }));
        console.error('Restore confirmation missing', {attempt, size: bytes.length, state});
        throw error;
      }
      if (attempt < 0) {
        await p.waitForFunction(() => window.failedPortableReopen === true);
        // The injected exception precedes rollback and the dialog's focus
        // transition. Wait for Flutter to report the completed failure before
        // sending another keyboard action to the underlying page.
        const failure = p.getByText(/Could not restore backup:/).last();
        await failure.waitFor({state:'attached'});
        await failure.waitFor({state:'detached'});
        await p.getByRole('button',{name:'Download with media',disabled:false}).waitFor();
        const rollback = await download(p);
        const original = JSON.parse(rollback.subarray(48,48 + rollback.readUInt32BE(8)).toString());
        if (original.media.length) throw new Error('Rollback left new media selected');
        if (!await p.evaluate(() => window.failedPortableReopen)) {
          throw new Error('Did not reach the portable reopen check');
        }
      } else {
        await p.getByText('Backup restored',{exact:true}).last().waitFor({state:'attached'});
      }
      await p.reload({waitUntil:'networkidle'});
      await waitForFlutterReady(p);
      await p.locator('flt-semantics-placeholder').press('Enter');
      await button('Open decks').click();
      if (attempt < 0) {
        await p.getByRole('button',{name:/Preferences/}).waitFor();
        if (await p.getByRole('button',{name:/Before snapshot/}).count()) {
          throw new Error('Failed restore replaced the previous collection');
        }
      } else {
        await p.getByRole('button',{name:/Before snapshot/}).first().waitFor();
      }
      await p.getByRole('button',{name:/Preferences/}).click();
      await p.getByRole('button',{name:/Browser-local collection snapshots/}).press('Enter');
    }
    const copy = await download(p);
    const end = 48 + copy.readUInt32BE(8);
    const manifest = JSON.parse(copy.subarray(48,end).toString());
    if (manifest.media.length !== 1 || manifest.media[0].name !== 'fixture.png' ||
        !copy.subarray(end + manifest.database.length).equals(Buffer.from([0,255,42]))) {
      throw new Error('Portable restore lost binary media');
    }
    await verifyPortablePublishAbort(p, backup, download, dir);
    const mediaName = await p.evaluate(async () => {
      const dbs = await indexedDB.databases();
      const base = 'anki.collection.media.v1.ZGVmYXVsdA.';
      if (dbs.filter(({name}) => name.startsWith(base)).length !== 2) {
        throw new Error('Expected active and previous media generations');
      }
      const db = await new Promise((resolve, reject) => {
        const request = indexedDB.open('anki.collection.backups.ZGVmYXVsdA');
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      const selected = await new Promise((resolve, reject) => {
        const request = db.transaction('metadata').objectStore('metadata').get('active-media');
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
      });
      db.close();
      return selected;
    });
    if (!mediaName) throw new Error('Missing restored media generation');
    await p.close();
    const check = await fresh.newPage();
    await check.goto(new URL('/favicon.png',baseUrl).href);
    await check.evaluate(name => new Promise((resolve,reject) => {
      const req = indexedDB.deleteDatabase(name);
      req.onsuccess = () => resolve();
      req.onerror = () => reject(req.error);
    }),mediaName);
    await check.goto(baseUrl,{waitUntil:'networkidle'});
    await waitForFlutterReady(check);
    await check.locator('flt-semantics-placeholder').press('Enter');
    await check.getByText('Collection could not be opened').waitFor();
    if (await check.evaluate(async name =>
        (await indexedDB.databases()).some(db => db.name === name), mediaName)) {
      throw new Error('Missing media was silently recreated');
    }
  } finally {
    await fresh.close();
    await fs.rm(dir, { recursive: true, force: true });
  }
}

async function verifyPortablePublishAbort(page, backup, download, dir) {
  // Use the same browser context's restored collection, now different from
  // the incoming package in both its cards and its media.
  await backToDeckPicker(page);
  const button = name => page.getByRole('button', { name, exact: true });
  const [noteChooser] = await Promise.all([
    page.waitForEvent('filechooser'),
    page.getByRole('button', { name: /^Add/ }).first().press('Enter')
      .then(() => button('Import').click()),
  ]);
  await noteChooser.setFiles({
    name: 'rollback-fixture.csv',
    mimeType: 'text/csv',
    buffer: Buffer.from('Distinct rollback card,Must survive failed publish\n'),
  });
  await button('Delimiter Comma').waitFor();
  await button('Import').click();
  // Confirm the importer has returned to the real deck screen.
  await button('Delimiter Comma').waitFor({ state: 'hidden' });
  await page.getByRole('button', { name: /Preferences/ }).waitFor();
  await page.getByRole('button', { name: /Preferences/ }).click();
  await page.getByRole('button', { name: /Browser-local collection snapshots/ }).press('Enter');

  const readPointers = () => page.evaluate(async () => {
    const database = await new Promise((resolve, reject) => {
      const request = indexedDB.open('anki.collection.backups.ZGVmYXVsdA');
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      return await new Promise((resolve, reject) => {
        const tx = database.transaction('metadata');
        const store = tx.objectStore('metadata');
        const generation = store.get('active-generation');
        const media = store.get('active-media');
        tx.oncomplete = () => resolve({ generation: generation.result, media: media.result });
        tx.onabort = () => reject(tx.error);
      });
    } finally {
      database.close();
    }
  });

  const pointer = await readPointers();
  if (!pointer.generation?.startsWith('anki.collection.restore.') ||
      !pointer.media?.startsWith('anki.collection.media.v1.ZGVmYXVsdA.')) {
    throw new Error('Expected independently selected database and media generations');
  }
  const marker = [42, 255, 0, 17];
  await page.evaluate(async ({ media, marker }) => {
    const db = await new Promise((resolve, reject) => {
      const request = indexedDB.open(media);
      request.onsuccess = () => resolve(request.result);
      request.onerror = () => reject(request.error);
    });
    try {
      await new Promise((resolve, reject) => {
        const tx = db.transaction('anki_media_v1', 'readwrite');
        tx.objectStore('anki_media_v1').put(new Uint8Array(marker), 'fixture.png');
        tx.oncomplete = resolve;
        tx.onabort = () => reject(tx.error);
      });
    } finally {
      db.close();
    }
  }, { media: pointer.media, marker });

  const crypto = require('node:crypto');
  const { DatabaseSync } = require('node:sqlite');
  const fs = require('node:fs/promises');
  const path = require('node:path');
  const assert = require('node:assert/strict');
  const hash = value => crypto.createHash('sha256').update(value).digest('hex');
  async function inspectPortable(bytes, label) {
    const dataOffset = 48 + bytes.readUInt32BE(8);
    const manifest = JSON.parse(bytes.subarray(48, dataOffset));
    const mediaOffset = dataOffset + manifest.database.length;
    assert.equal(manifest.media.length, 1);
    assert.equal(manifest.media[0].name, 'fixture.png');
    const filename = path.join(dir, label + '.anki2');
    await fs.writeFile(filename, bytes.subarray(dataOffset, mediaOffset), { flag: 'wx' });
    const db = new DatabaseSync(filename, { readOnly: true });
    try {
      const rows = table => db.prepare('SELECT * FROM ' + table + ' ORDER BY id').all();
      const cards = rows('cards');
      const revlog = rows('revlog');
      return {
        cards: hash(JSON.stringify(cards)),
        revlog: hash(JSON.stringify(revlog)),
        media: hash(bytes.subarray(mediaOffset)),
        historyCount: revlog.length,
        hasMarker: rows('notes').some(row => row.flds.includes('Distinct rollback card')),
      };
    } finally {
      db.close();
    }
  }

  const before = await inspectPortable(await download(page), 'before-abort');
  assert.equal(before.hasMarker, true, 'Test card was not persisted before restore');
  assert.ok(before.historyCount > 0, 'Empty revlog does not exercise restore safety');
  assert.equal(before.media, hash(Buffer.from(marker)));

  // Scope this interception to the disposable page and the one *candidate*
  // write to its metadata store. Abort after both puts have been issued but
  // before IndexedDB commits. All subsequent IDB calls use the original API.
  await page.evaluate(pointer => {
    const put = IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put = function(value, key) {
      if (this.transaction.db.name !== 'anki.collection.backups.ZGVmYXVsdA' ||
          this.name !== 'metadata' || this.transaction.mode !== 'readwrite' ||
          key !== 'active-generation' || value === pointer.generation ||
          typeof value !== 'string' || !value.startsWith('anki.collection.restore.')) {
        return put.apply(this, arguments);
      }
      IDBObjectStore.prototype.put = put;
      const request = put.apply(this, arguments);
      this.transaction.abort();
      window.failedPortablePublish = true;
      return request;
    };
  }, pointer);

  // Re-activate this page after the download and click the enabled control
  // with a real pointer gesture before exercising the restore transaction.
  await page.bringToFront();
  const restoreFromFile = page.getByRole('button', {
    name: 'Restore from file', exact: true, disabled: false,
  });
  await restoreFromFile.waitFor({ state: 'visible' });
  const [backupChooser] = await Promise.all([
    page.waitForEvent('filechooser'),
    restoreFromFile.click(),
  ]);
  await backupChooser.setFiles(backup);
  await button('Restore').press('Enter', { timeout: 60000 });
  await page.waitForFunction(() => window.failedPortablePublish === true);
  const failure = page.getByText(/Could not restore backup:/).last();
  await failure.waitFor({ state: 'attached' });
  await failure.waitFor({ state: 'detached' });
  await button('Download with media').waitFor();
  assert.deepEqual(await readPointers(), pointer, 'Rollback changed the authoritative pair');
  assert.deepEqual(await inspectPortable(await download(page), 'rolled-back'), before);

  // Reload releases the live collection and opens from stored metadata again.
  await page.reload({ waitUntil: 'networkidle' });
  await waitForFlutterReady(page);
  await page.locator('flt-semantics-placeholder').press('Enter');
  await button('Open decks').click();
  await page.getByRole('button', { name: /Preferences/ }).click();
  await page.getByRole('button', { name: /Browser-local collection snapshots/ }).press('Enter');
  assert.deepEqual(await readPointers(), pointer, 'Reload selected a partial generation');
  assert.deepEqual(await inspectPortable(await download(page), 'reopened'), before);
  console.log('Portable publish abort retained cards, revlog and media across reload', {
    cards: before.cards, revlog: before.revlog, media: before.media,
  });
}
