(function () {
  "use strict";

  var STORAGE_KEY = "gnatdoc-theme";
  var BUTTON_ID = "gnatdoc-theme-toggle";
  var MSG_STATE = "gnatdoc-theme-state";
  var root = document.documentElement;
  var IN_FRAME = window.parent && window.parent !== window;

  function normalize(value) {
    return value === "dark" || value === "light" ? value : null;
  }

  function readStored() {
    try {
      return normalize(window.localStorage.getItem(STORAGE_KEY));
    } catch (error) {
      return null;
    }
  }

  function writeStored(theme) {
    try {
      window.localStorage.setItem(STORAGE_KEY, theme);
    } catch (error) {
      /* Storage can be unavailable (private mode, file URLs); ignore. */
    }
  }

  function systemTheme() {
    if (window.matchMedia &&
        window.matchMedia("(prefers-color-scheme: dark)").matches) {
      return "dark";
    }
    return "light";
  }

  function parentTheme() {
    if (!IN_FRAME) {
      return null;
    }
    try {
      return normalize(
        window.parent.document.documentElement.getAttribute("data-theme"));
    } catch (error) {
      return null;
    }
  }

  function currentTheme() {
    return normalize(root.getAttribute("data-theme")) ||
      readStored() || parentTheme() || systemTheme();
  }

  function postToFrame(frame, theme) {
    try {
      var target = frame && frame.contentWindow;
      if (target) {
        target.postMessage({ type: MSG_STATE, theme: theme },
          window.location.origin);
      }
    } catch (error) {
      /* Cross-origin or torn-down frames are ignored. */
    }
  }

  function broadcast(theme) {
    try {
      if (IN_FRAME) {
        window.parent.postMessage({ type: MSG_STATE, theme: theme },
          window.location.origin);
      }
    } catch (error) {
      /* Ignore parent access failures. */
    }
    try {
      var frames = document.querySelectorAll("iframe");
      for (var i = 0; i < frames.length; i++) {
        postToFrame(frames[i], theme);
      }
    } catch (error) {
      /* Ignore frame enumeration failures. */
    }
  }

  function apply(theme, notify) {
    var active = normalize(theme) || "light";
    var next = active === "dark" ? "light" : "dark";
    var label = "Switch to " + next + " theme";
    root.setAttribute("data-theme", active);
    root.classList.add("gnatdoc-theme-ready");
    var button = document.getElementById(BUTTON_ID);
    if (button) {
      button.textContent = next === "dark" ? "Dark" : "Light";
      button.setAttribute("aria-label", label);
      button.setAttribute("title", label);
      button.setAttribute("data-theme-current", active);
    }
    if (notify) {
      broadcast(active);
    }
  }

  var initial = readStored() || parentTheme() || systemTheme();
  apply(initial, false);

  var button = document.getElementById(BUTTON_ID);
  if (button) {
    button.addEventListener("click", function () {
      var next = currentTheme() === "dark" ? "light" : "dark";
      writeStored(next);
      apply(next, true);
    });
  }

  if (window.matchMedia) {
    var query = window.matchMedia("(prefers-color-scheme: dark)");
    var onSystemChange = function () {
      if (!readStored()) {
        apply(systemTheme(), true);
      }
    };
    if (query.addEventListener) {
      query.addEventListener("change", onSystemChange);
    } else if (query.addListener) {
      query.addListener(onSystemChange);
    }
  }

  window.addEventListener("storage", function (event) {
    if (event.key === STORAGE_KEY) {
      apply(normalize(event.newValue) || parentTheme() || systemTheme(), true);
    }
  });

  window.addEventListener("message", function (event) {
    if (event.origin !== window.location.origin) {
      return;
    }
    var data = event.data;
    if (!data || data.type !== MSG_STATE) {
      return;
    }
    var theme = normalize(data.theme);
    if (!theme) {
      return;
    }
    apply(theme, false);
    if (!IN_FRAME) {
      broadcast(theme);
    }
  });

  if (!IN_FRAME) {
    window.addEventListener("load", function () {
      var active = normalize(root.getAttribute("data-theme")) ||
        readStored() || systemTheme();
      broadcast(active);
    });
  }
}());
