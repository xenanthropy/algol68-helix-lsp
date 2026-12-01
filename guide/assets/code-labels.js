// Labels each code block with its language ("Algol 68", "C", "Output", ...)
// in its top-left corner. mdBook's copy button sits top-right, so the two
// don't collide.

(function () {
  "use strict";

  function labelFor(code) {
    var c = code.classList;
    if (c.contains("language-algol68")) {
      if (c.contains("error")) return { text: "Algol 68 · does not compile", kind: "error" };
      if (c.contains("fragment")) return { text: "Algol 68 · fragment" };
      return { text: "Algol 68" };
    }
    if (c.contains("language-c")) return { text: "C" };
    if (c.contains("language-python")) return { text: "Python" };
    if (c.contains("language-console")) return { text: "Terminal" };
    if (c.contains("language-text") && c.contains("output")) return { text: "Output", kind: "output" };
    return null;
  }

  document.querySelectorAll("pre > code").forEach(function (code) {
    var label = labelFor(code);
    if (!label) return;
    var pre = code.parentElement;
    var tag = document.createElement("span");
    tag.className = "code-label" + (label.kind ? " code-label-" + label.kind : "");
    tag.textContent = label.text;
    pre.classList.add("labelled");
    if (label.kind) pre.classList.add("labelled-" + label.kind);
    pre.insertBefore(tag, pre.firstChild);
  });
})();
