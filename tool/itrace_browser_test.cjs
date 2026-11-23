const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const vm = require('node:vm');

const source = fs.readFileSync(
  path.join(__dirname, '../assets/webview/itrace_browser.js'), 'utf8');
// 在测试沙箱中解开注释，保留对暂停前脚本行为的回归验证。
const reporterSource = source.replace(/^\/\*[^\n]*\n([\s\S]*)\*\/\s*$/, '$1');

function fixture(existingReporter) {
  const scripts = [];
  const pluginIds = [];
  let change, options, installs = 0, disconnects = 0;
  const document = { createElement: () => ({}) };
  const window = {
    __wpk: existingReporter,
    location: new URL('https://example.test/zh-CN/preipo?secret=private#private'),
    wpkReporter: function (config) {
      options = config;
      this.addPlugin = plugin => pluginIds.push(plugin.prototype.pluginId);
      this.installAll = () => { installs++; };
    },
  };
  const context = vm.createContext({
    document,
    window,
    __msxITraceInstallationUid: '7b708a16-fb21-4521-92d3-d24a00df101a',
    MutationObserver: function (callback) {
      this.observe = () => { change = callback; };
      this.disconnect = () => { disconnects++; };
    },
    console: { info() {} },
  });
  return {
    scripts,
    pluginIds,
    run: (script = reporterSource) => vm.runInContext(script, context),
    addRoot: () => {
      document.documentElement = { appendChild: script => scripts.push(script) };
      if (change) change();
    },
    options: () => options,
    navigate: pathname => { window.location = new URL(pathname, window.location); },
    installs: () => installs,
    disconnects: () => disconnects,
  };
}

test('does not load or initialize the SDK with the packaged asset', () => {
  const page = fixture();
  page.run(source);
  page.addRoot();
  page.run(source);
  assert.deepEqual(page.scripts, []);
  assert.equal(page.installs(), 0);
});

test('waits for the document root, loads asynchronously and initializes once', () => {
  const page = fixture();
  page.run();
  page.run();
  assert.equal(page.scripts.length, 0);
  page.addRoot();
  const [script] = page.scripts;
  assert.equal(page.scripts.length, 1);
  assert.equal(page.disconnects(), 1);
  assert.equal(script.async, true);
  assert.match(script.src, /^https:\/\/g\.alicdn\.com\/woodpeckerx\/jssdk/);
  script.onload();
  script.onload();
  assert.equal(page.installs(), 1);
  assert.deepEqual(page.pluginIds, ['api', 'gerror', 'ucparam']);
});

test('uses the App installation UID for each new document', () => {
  for (const page of [fixture(), fixture()]) {
    page.addRoot();
    page.run();
    page.scripts[0].onload();
    assert.equal(page.options().uid, '7b708a16-fb21-4521-92d3-d24a00df101a');
  }
});

test('does not download the SDK when H5 already initialized iTrace', () => {
  const page = fixture({});
  page.addRoot();
  page.run();
  assert.equal(page.scripts.length, 0);
});

test('keeps loading timings and drops request bodies, error records and raw URLs', () => {
  const page = fixture();
  page.addRoot();
  page.run();
  page.scripts[0].onload();
  const { beforeSend, disableCookie } = page.options();
  assert.equal(disableCookie, true);
  assert.equal(beforeSend({ category: 1, w_msg: 'private' }), false);
  assert.equal(beforeSend({ category: 2, w_body: 'private' }), false);
  const performance = beforeSend({
    category: 3, w_total: 800, wl_fcp: 650, w_navtype: 'navigate',
    w_url: 'https://example.test/private', w_query: '?secret=private',
    w_title: 'private', w_body: 'private', uid: 'private',
  });
  assert.equal(performance.w_total, 800);
  assert.equal(performance.wl_fcp, 650);
  assert.equal(performance.w_url, 'https://example.test/zh-CN/preipo');
  assert.equal(performance.w_query, '');
  assert.equal(performance.w_ref, '');
  assert.equal(performance.referrer, '');
  assert.equal(performance.w_title, '');
  assert.doesNotMatch(JSON.stringify(performance), /private/);
  assert.equal(beforeSend({ category: 5 }).category, 5);
});

test('keeps complete business paths but excludes queries, fragments and sensitive paths', () => {
  const page = fixture();
  page.addRoot();
  page.run();
  page.scripts[0].onload();
  const { beforeSend } = page.options();
  for (const [path, expected] of [
    ['/en/preipo/detail/123?private=secret#/ignored', '/en/preipo/detail/123'],
    ['/research/an/unlisted/long/path/with/many/safe/parts/123',
      '/research/an/unlisted/long/path/with/many/safe/parts/123'],
    ['/hc/en/articles/123-title', '/hc/en/articles/123-title'],
    ['/en/unlisted/path/', '/en/unlisted/path/'],
    ['/en/market/%E4%B8%AD', '/en/market/%E4%B8%AD'],
    ['/users/123', '/_redacted'],
    ['/reset-password/fixture', '/_redacted'],
    ['/market/%FF', '/_redacted'],
    ['/#/preipo/detail/123', '/'],
  ]) {
    page.navigate(path);
    const record = beforeSend({ category: 5 });
    assert.equal(record.w_url, 'https://example.test' + expected);
    assert.equal(record.w_query, '');
    assert.equal(record.w_ref, '');
  }
});
