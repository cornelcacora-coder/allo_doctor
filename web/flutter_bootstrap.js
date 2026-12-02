{{flutter_js}}
{{flutter_build_config}}

_flutter.loader.load({
    config: {
        canvasKitBaseUrl: "canvaskit/",
    },
    onEntrypointLoaded: async function(engineInitializer) {
        // Protection ViewInsets
        if (window.visualViewport) {
            try {
                var proto = window.VisualViewport ? window.VisualViewport.prototype : Object.getPrototypeOf(window.visualViewport);
                var descriptor = Object.getOwnPropertyDescriptor(proto, 'height');
                if (descriptor && descriptor.get) {
                    var origGet = descriptor.get;
                    Object.defineProperty(window.visualViewport, 'height', {
                        configurable: true,
                        enumerable: true,
                        get: function() {
                            var val = origGet.call(this);
                            var limit = window.innerHeight || (document.documentElement ? document.documentElement.clientHeight : val);
                            return Math.min(val, limit);
                        }
                    });
                }
            } catch (_) {}
        }
        try {
            // Initialize Flutter with local CanvasKit
            let appRunner = await engineInitializer.initializeEngine({
                useColorEmoji: true,
                canvasKitBaseUrl: "canvaskit/",
            });
            await appRunner.runApp();
            var loader = document.getElementById("loading");
            if (loader) loader.remove();
        } catch (err) {
            console.warn("Retrying Flutter engine initialization:", err);
            let appRunner = await engineInitializer.initializeEngine({
                useColorEmoji: true,
            });
            await appRunner.runApp();
            var loader = document.getElementById("loading");
            if (loader) loader.remove();
        }
    }
});
