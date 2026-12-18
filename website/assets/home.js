// The home page's scrolling: blocks rise into view once, and on wide screens
// the features share one phone that shows the screen of the feature in the
// middle of the viewport (site.css, "Features").
(function () {
  "use strict";

  if (!("IntersectionObserver" in window)) return;

  if (!matchMedia("(prefers-reduced-motion: reduce)").matches) {
    var blocks = document.querySelectorAll(".section-head, .play-grid, .version, .cta-inner");
    var reveal = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        entry.target.classList.add("is-in");
        reveal.unobserve(entry.target);
      });
    }, { rootMargin: "0px 0px -10% 0px" });
    blocks.forEach(function (block) {
      block.classList.add("reveal");
      reveal.observe(block);
    });
    document.body.classList.add("reveals");
  }

  var showcase = document.querySelector(".showcase");
  if (!showcase) return;
  var texts = showcase.querySelectorAll(".step-text");
  var shots = showcase.querySelectorAll(".shot");

  function show(index) {
    texts.forEach(function (text, i) { text.classList.toggle("is-active", i === index); });
    shots.forEach(function (shot, i) { shot.classList.toggle("is-active", i === index); });
  }

  var follow = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.isIntersecting) show([].indexOf.call(texts, entry.target));
    });
  }, { rootMargin: "-45% 0px -45% 0px" });
  texts.forEach(function (text) { follow.observe(text); });
  show(0);
  showcase.classList.add("is-live");
})();
