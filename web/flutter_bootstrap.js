{{flutter_js}}
{{flutter_build_config}}

// Starts the app. `flutter build web` fills in the two lines above with
// Flutter's loader and this build's settings.
//
// The only change from Flutter's default: once the engine is ready, remove
// the "Loading My Tasks…" screen from index.html, just before the app draws
// its first frame.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    document.getElementById('loading')?.remove();
    await appRunner.runApp();
  },
});
