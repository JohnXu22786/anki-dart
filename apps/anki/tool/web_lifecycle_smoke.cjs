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
