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

async function flutterContext(browser) {
  const context = await browser.newContext();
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
    await page.evaluate(() => {
      for (const key of Object.keys(localStorage)) {
        if (key.startsWith('anki.collection.active.')) {
          localStorage.removeItem(key);
        }
      }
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
    await page.evaluate(() => sessionStorage.removeItem('block-indexeddb'));
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Active profile: Web Work').waitFor({ timeout: 60000 });
    const backupDatabase = await page.evaluate(async () => {
      for (const { name } of await indexedDB.databases()) {
        if (!name.startsWith('anki.collection.backups.')) continue;
        const database = await new Promise((resolve, reject) => {
          const request = indexedDB.open(name, 2);
          request.onerror = () => reject(request.error);
          request.onsuccess = () => resolve(request.result);
        });
        const activeName = await new Promise((resolve, reject) => {
          const transaction = database.transaction('metadata', 'readonly');
          const request = transaction.objectStore('metadata').get(
            'active-generation',
          );
          request.onsuccess = () => resolve(request.result);
          request.onerror = () => reject(request.error);
        });
        database.close();
        if (activeName?.startsWith('anki.collection.restore.')) return name;
      }
      return undefined;
    });
    if (!backupDatabase) throw new Error('missing backup metadata database');
    await page.evaluate(async (databaseName) => {
      const database = await new Promise((resolve, reject) => {
        const request = indexedDB.open(databaseName, 2);
        request.onerror = () => reject(request.error);
        request.onsuccess = () => resolve(request.result);
      });
      await new Promise((resolve, reject) => {
        const transaction = database.transaction('metadata', 'readwrite');
        transaction.objectStore('metadata').put(
          'anki.collection.restore.missing-generation',
          'active-generation',
        );
        transaction.oncomplete = resolve;
        transaction.onerror = () => reject(transaction.error);
        transaction.onabort = () => reject(transaction.error);
      });
      database.close();
    }, backupDatabase);
    await page.reload({ waitUntil: 'networkidle' });
    await waitForFlutterReady(page);
    await page.locator('flt-semantics-placeholder').press('Enter');
    await page.getByText('Collection could not be opened').waitFor({
      timeout: 60000,
    });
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

async function createDeck(page, name) {
  await page.getByRole('button', { name: 'Add' }).press('Enter');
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
    await createDeck(p, deck);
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
    await p.getByText(/2 new, 0 updated/).waitFor();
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
