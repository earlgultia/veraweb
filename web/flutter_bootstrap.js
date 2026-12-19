{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
  config: {
    // Keep Flutter's renderer on this origin so the installed PWA can cache it.
    canvasKitBaseUrl: 'canvaskit/',
  },
});
