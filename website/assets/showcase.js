// On wide screens the features share one phone that shows the screen of the
// feature in the middle of the viewport (site.css, "Features").
(function () {
  "use strict";

  var showcase = document.querySelector(".showcase");
  if (!showcase || !("IntersectionObserver" in window)) return;
  var texts = showcase.querySelectorAll(".step-text");
  var shots = showcase.querySelectorAll(".shot");

  function show(index) {
    texts.forEach(function (text, i) { text.classList.toggle("is-active", i === index); });
    shots.forEach(function (shot, i) { shot.classList.toggle("is-active", i === index); });
  }

  var observer = new IntersectionObserver(function (entries) {
    entries.forEach(function (entry) {
      if (entry.isIntersecting) show([].indexOf.call(texts, entry.target));
    });
  }, { rootMargin: "-45% 0px -45% 0px" });
  texts.forEach(function (text) { observer.observe(text); });
  show(0);
  showcase.classList.add("is-live");
})();
