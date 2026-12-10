{{flutter_js}}
{{flutter_build_config}}

(async () => {
  // Versões antigas do Flutter podem continuar entregando arquivos em cache.
  if ('serviceWorker' in navigator) {
    try {
      const registrations = await navigator.serviceWorker.getRegistrations();
      const isFlutter = (worker) => worker &&
        new URL(worker.scriptURL).pathname.endsWith('/flutter_service_worker.js');
      const antigos = registrations.filter((registration) =>
        [registration.active, registration.waiting, registration.installing].some(isFlutter)
      );
      const removidos = await Promise.all(antigos.map((registration) => registration.unregister()));
      if (removidos.some(Boolean) && isFlutter(navigator.serviceWorker.controller)) {
        window.location.reload();
        return;
      }
    } catch (error) {
      console.warn('Não foi possível atualizar o cache do Admin.', error);
    }
  }

  for (const build of _flutter.buildConfig.builds) {
    if (build.mainJsPath) build.mainJsPath += '?v=__CLUBBAR_BUILD__';
  }
  _flutter.loader.load();
})();
