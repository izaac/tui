(function () {
  "use strict";

  var STORAGE_KEY = "gnatdoc-theme";
  var BUTTON_ID = "gnatdoc-theme-toggle";
  var root = document.documentElement;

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

  function currentTheme() {
    return normalize(root.getAttribute("data-theme")) ||
      readStored() || systemTheme();
  }

  function apply(theme) {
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
  }

  var stored = readStored();
  apply(stored || systemTheme());

  var button = document.getElementById(BUTTON_ID);
  if (button) {
    button.addEventListener("click", function () {
      var next = currentTheme() === "dark" ? "light" : "dark";
      writeStored(next);
      apply(next);
    });
  }

  if (window.matchMedia) {
    var query = window.matchMedia("(prefers-color-scheme: dark)");
    var onSystemChange = function () {
      if (!readStored()) {
        apply(systemTheme());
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
      apply(normalize(event.newValue) || systemTheme());
    }
  });
}());
