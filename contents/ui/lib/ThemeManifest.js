.import "GeneratedThemeManifest.js" as GeneratedThemeManifest
.pragma library

let cachedManifest = null;

function loadManifest(url) {
    if (cachedManifest) {
        return cachedManifest;
    }

    const fallback = {
        version: 1,
        default_theme: "moebooru",
        themes: {}
    };

    try {
        if (GeneratedThemeManifest && GeneratedThemeManifest.manifest) {
            cachedManifest = GeneratedThemeManifest.manifest;
            return cachedManifest;
        }
    } catch (error) {
        console.log("Failed to load generated theme manifest:", error);
    }

    cachedManifest = fallback;
    return cachedManifest;
}

function defaultThemeId(manifest, fallbackId) {
    if (!manifest || !manifest.themes) {
        return fallbackId;
    }

    const defaultId = manifest.default_theme || fallbackId;
    if (isValidTheme(themeData(manifest, defaultId))) {
        return defaultId;
    }

    const themeIds = Object.keys(manifest.themes).sort();
    for (let i = 0; i < themeIds.length; ++i) {
        const currentId = themeIds[i];
        if (isValidTheme(themeData(manifest, currentId))) {
            return currentId;
        }
    }

    return fallbackId;
}

function themeData(manifest, themeId) {
    if (!manifest || !manifest.themes || !themeId) {
        return null;
    }

    return manifest.themes[themeId] || null;
}

function isValidTheme(theme) {
    return !!(theme
              && theme.validation
              && theme.validation.valid
              && theme.glyphs);
}

function resolveThemeId(manifest, requestedId, fallbackId) {
    if (requestedId && isValidTheme(themeData(manifest, requestedId))) {
        return requestedId;
    }

    return defaultThemeId(manifest, fallbackId);
}

function themeOptions(manifest, fallbackId) {
    const options = [];
    const themes = manifest && manifest.themes ? manifest.themes : {};
    const themeIds = Object.keys(themes).sort();

    for (let i = 0; i < themeIds.length; ++i) {
        const currentId = themeIds[i];
        const currentTheme = themes[currentId];
        if (!isValidTheme(currentTheme)) {
            continue;
        }

        options.push({
            label: currentTheme.display_name || currentId,
            value: currentId
        });
    }

    if (options.length === 0) {
        options.push({
            label: fallbackId,
            value: fallbackId
        });
    }

    const preferredIndex = options.findIndex(function(option) {
        return option.value === fallbackId;
    });

    if (preferredIndex > 0) {
        const preferred = options.splice(preferredIndex, 1)[0];
        options.unshift(preferred);
    }

    return options;
}

function glyph(theme, key) {
    if (!theme || !theme.glyphs || !key) {
        return null;
    }

    return theme.glyphs[key] || null;
}

function separatorGlyph(theme) {
    return theme && theme.specials ? theme.specials.separator || null : null;
}

function maxDigitAspectRatio(theme) {
    if (theme && theme.metrics && theme.metrics.max_digit_aspect_ratio > 0) {
        return theme.metrics.max_digit_aspect_ratio;
    }

    let maxAspect = 0;
    for (let digit = 0; digit <= 9; ++digit) {
        const currentGlyph = glyph(theme, String(digit));
        if (!currentGlyph || !currentGlyph.height) {
            continue;
        }

        maxAspect = Math.max(maxAspect, currentGlyph.width / currentGlyph.height);
    }

    return maxAspect || 1;
}

function separatorAspectRatio(theme, fallbackRatio) {
    const currentSeparator = separatorGlyph(theme);
    if (currentSeparator && currentSeparator.height > 0) {
        return currentSeparator.width / currentSeparator.height;
    }

    return fallbackRatio;
}
