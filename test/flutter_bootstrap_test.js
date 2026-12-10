const assert = require('assert');
const fs = require('fs');
const vm = require('vm');

const source = fs.readFileSync('web/flutter_bootstrap.js', 'utf8')
  .replace('{{flutter_js}}', '').replace('{{flutter_build_config}}', '');

async function run(serviceWorker) {
  let loaded = 0;
  let reloaded = 0;
  const flutter = {
    buildConfig: { builds: [{ mainJsPath: 'main.dart.js' }, {}] },
    loader: { load: () => loaded++ },
  };
  await vm.runInNewContext(source, {
    _flutter: flutter, navigator: { serviceWorker }, URL,
    window: { location: { reload: () => reloaded++ } }, console,
  });
  return { loaded, reloaded, path: flutter.buildConfig.builds[0].mainJsPath };
}

(async () => {
  const normal = await run({ getRegistrations: async () => [] });
  assert.equal(normal.loaded, 1);
  assert.equal(normal.path, 'main.dart.js?v=__CLUBBAR_BUILD__');
  let unregistered = false;
  const worker = { scriptURL: 'https://admin.clubbar.com.br/flutter_service_worker.js' };
  const old = await run({ controller: worker, getRegistrations: async () => [{
    active: worker, unregister: async () => { unregistered = true; return true; },
  }] });
  assert.equal(unregistered, true);
  assert.equal(old.reloaded, 1);
  assert.equal(old.loaded, 0);
  console.log('Carregamento e remoção de service worker antigo verificados.');
})().catch((error) => { console.error(error); process.exitCode = 1; });
