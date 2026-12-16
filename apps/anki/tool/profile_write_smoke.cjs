// SPDX-License-Identifier: GPL-3.0-or-later
// Serve the compiled profile_write_smoke.dart JS on an isolated loopback origin.
const { chromium, firefox, webkit } = require('playwright');
const assert = require('node:assert/strict');
(async () => {
  for (const engine of [chromium, firefox, webkit]) {
    const browser = await engine.launch();
    try {
      const ctx = await browser.newContext();
      const pages = await Promise.all([ctx.newPage(), ctx.newPage()]);
      await Promise.all(pages.map(p => p.goto('http://127.0.0.1:8398/')));
      await Promise.all(pages.map(p => p.addScriptTag({url: '/write.js'})));
      await Promise.all(pages.map(p => p.waitForFunction(() => document.title === 'done')));
      assert.equal(await pages[0].evaluate(() => localStorage.getItem('counter')), '2');
      console.log(engine.name(), 'passed');
    } finally {
      await browser.close();
    }
  }
})().catch(error => { console.error(error); process.exitCode = 1; });
