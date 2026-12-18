// The try-it board. Game rules come from puzzle_core through core.js
// (tool/website/core.dart); this file draws the toy and handles input,
// following lib/features/board/board_view.dart and lib/features/shell/.
(function () {
  "use strict";

  var core = globalThis.tileToyCore;
  var root = document.getElementById("toy");
  if (!core || !root) return;

  var text = JSON.parse(document.getElementById("play-text").textContent);
  var reducedMotion = matchMedia("(prefers-reduced-motion: reduce)");
  var SLIDE = 120;
  var CLOSE_GAPS = 300;
  var CELEBRATE = 700;
  var CONFETTI = ["#F7C948", "#F59BB7", "#6DB7F2", "#8CCB6B", "#F6A15A", "#FFFDF6"];
  var DRAG_START = 8;
  var SWIPE_SPEED = 300;
  var SCRATCHES = [
    [0.3, 0.1, 0.42, 0.13], [0.4, 0.31, 0.56, 0.28], [0.04, 0.55, 0.05, 0.7],
    [0.95, 0.8, 0.96, 0.92], [0.22, 1.26, 0.38, 1.27], [0.74, 1.25, 0.8, 1.275],
  ];

  var movesEl = document.getElementById("moves");
  var clockEl = document.getElementById("clock");
  var winEl = document.getElementById("win");
  var winResult = document.getElementById("win-result");
  var againButton = document.getElementById("again");
  var soundButton = document.getElementById("sound");

  var n, board, tileEls, cells, parkedHome, solved, drag, timers = [];
  var startedAt = null, elapsed = 0, clockTimer = null;
  var audio = null, sounds = {}, soundOn = true, lastClick = -1;

  function wait(ms, then) {
    timers.push(setTimeout(then, reducedMotion.matches ? 0 : ms));
  }

  function shellSvg() {
    var cell = 856 / n, left = 916 - cell, top = 420 - cell, r = 30;
    var arc = "A" + r + " " + r + " 0 0 ";
    var recess = "M60 450" + arc + "1 90 420L" + (left - r) + " 420" + arc + "0 " + left + " 390" +
      "L" + left + " " + (top + r) + arc + "1 " + (left + r) + " " + top + "L910 " + top + arc + "1 940 " + (top + r) +
      "L940 1270" + arc + "1 910 1300L90 1300" + arc + "1 60 1270Z";
    var scratches = SCRATCHES.map(function (s) {
      return '<line x1="' + s[0] * 1000 + '" y1="' + (60 + s[1] * 1000) + '" x2="' + s[2] * 1000 + '" y2="' + (60 + s[3] * 1000) + '"/>';
    }).join("");
    return '<svg class="shell" viewBox="0 0 1000 1360" aria-hidden="true" focusable="false">' +
      '<circle cx="840" cy="60" r="50" style="fill:none;stroke:var(--rim);stroke-width:24"/>' +
      '<path d="M795.2 37.9A50 50 0 0 1 844.4 10.2" style="fill:none;stroke:var(--highlight);stroke-width:8;stroke-linecap:round"/>' +
      '<rect y="60" width="1000" height="1300" rx="100" style="fill:var(--base)"/>' +
      '<rect x="6" y="66" width="988" height="1288" rx="94" style="fill:none;stroke:var(--rim);stroke-width:12"/>' +
      '<line x1="100" y1="92" x2="460" y2="92" style="stroke:var(--highlight);stroke-opacity:.85;stroke-width:14;stroke-linecap:round"/>' +
      '<g style="stroke:var(--highlight);stroke-opacity:.35;stroke-width:4;stroke-linecap:round">' + scratches + "</g>" +
      '<path d="' + recess + '" style="fill:var(--well)"/>' +
      '<text x="448" y="223" text-anchor="middle" dominant-baseline="central" style="fill:var(--highlight)">PUZZLE</text>' +
      '<text x="445" y="220" text-anchor="middle" dominant-baseline="central" style="fill:var(--rim)">PUZZLE</text>' +
      "</svg>";
  }

  function build() {
    root.style.setProperty("--n", n);
    root.classList.remove("won");
    root.innerHTML = shellSvg() + '<div class="preview"><img alt=""></div>';
    board = document.createElement("div");
    board.className = "board";
    board.tabIndex = 0;
    board.setAttribute("aria-label", text.playBoard);
    board.setAttribute("aria-describedby", "play-help");
    tileEls = [];
    for (var v = 0; v < n * n; v++) {
      var tile = document.createElement("button");
      tile.type = "button";
      tile.className = "tile";
      tile.tabIndex = -1;
      tile.setAttribute("aria-label", v === n - 1 ? text.playParkedTile : text.playTile.replace("{n}", v + 1));
      var face = document.createElement("span");
      face.className = "face";
      face.style.backgroundPosition = (v % n) / (n - 1) * 100 + "% " + Math.floor(v / n) / (n - 1) * 100 + "%";
      tile.appendChild(face);
      tileEls.push(tile);
      board.appendChild(tile);
    }
    root.appendChild(board);
    board.addEventListener("pointerdown", onPointerDown);
    board.addEventListener("pointermove", onPointerMove);
    board.addEventListener("pointerup", onPointerUp);
    board.addEventListener("pointercancel", springBack);
    board.addEventListener("keydown", onKey);
    board.addEventListener("click", onKeyboardClick);
    setPicture();
  }

  function setPicture() {
    var name = document.querySelector('input[name="picture"]:checked').value;
    var url = "/assets/pictures/" + name + ".webp";
    root.style.setProperty("--img", "url(" + url + ")");
    root.querySelector(".preview img").src = url;
  }

  function blankCell() {
    return cells.indexOf(n - 1);
  }

  // The parked tile (value n - 1) sits in the Parking slot, one row above
  // the top-right cell, unless it has been slid down or the Puzzle is solved.
  function place() {
    cells = core.tiles();
    for (var i = 0; i < cells.length; i++) {
      var parked = cells[i] === n - 1;
      var tile = tileEls[cells[i]];
      tile.style.setProperty("--c", parked ? n - 1 : i % n);
      tile.style.setProperty("--r", parked ? (parkedHome || solved ? 0 : -1) : Math.floor(i / n));
    }
  }

  function newGame() {
    timers.forEach(clearTimeout);
    timers = [];
    root.parentNode.querySelectorAll(".burst").forEach(function (burst) { burst.remove(); });
    stopClock();
    elapsed = 0;
    n = Number(document.querySelector('input[name="size"]:checked').value);
    core.start(n, crypto.getRandomValues(new Uint32Array(1))[0]);
    parkedHome = false;
    solved = false;
    drag = null;
    winEl.hidden = true;
    build();
    place();
    movesEl.textContent = "0";
    clockEl.textContent = "0:00";
  }

  // A tap or key on [cell], or on the Parking slot when [cell] is -1.
  function activate(cell) {
    if (solved || cell === null) return;
    if (cell === -1 ? !parkedHome : parkedHome && cell === n - 1) return toggleParked();
    if (cell === -1 || (!parkedHome && cell === blankCell())) return;
    if (parkedHome || !core.slide(cell)) return bump(tileEls[cells[cell]]);
    slid();
  }

  function toggleParked() {
    if (!parkedHome && blankCell() !== n - 1) return bump(tileEls[n - 1]);
    parkedHome = !parkedHome;
    place();
  }

  function slid() {
    place();
    playClick();
    movesEl.textContent = core.moves();
    if (core.isSolved()) win();
  }

  // Sounds as in lib/core/feedback/game_feedback.dart: a tile that cannot
  // move sounds stuck, a drag that springs back clacks.
  function bump(tile) {
    tile.classList.remove("bump");
    void tile.offsetWidth;
    tile.classList.add("bump");
    play("stuck", 1);
  }

  // As in the app: the last Slide lands, the parked tile slides home, the
  // gaps close, then the result.
  function win() {
    solved = true;
    stopClock();
    wait(SLIDE, function () {
      place();
      wait(SLIDE, function () {
        root.classList.add("won");
        play("snap", 1);
        wait(CLOSE_GAPS, function () {
          celebrate();
          wait(CELEBRATE, showResult);
        });
      });
    });
  }

  function showResult() {
    winResult.textContent = text.playResult
      .replace("{moves}", core.moves())
      .replace("{time}", clockEl.textContent);
    winEl.hidden = false;
    againButton.focus();
  }

  // Stars and paper bits burst out of the solved picture. The app has no
  // such effect; the website plays it once per win.
  function celebrate() {
    if (reducedMotion.matches || !Element.prototype.animate) return;
    var burst = document.createElement("div");
    burst.className = "burst";
    burst.setAttribute("aria-hidden", "true");
    for (var i = 0; i < 30; i++) {
      var bit;
      if (i < 6) {
        bit = document.createElement("img");
        bit.src = "/assets/img/icons/star.webp";
        bit.alt = "";
      } else {
        bit = document.createElement("span");
        bit.className = "confetti";
        bit.style.setProperty("--c", CONFETTI[i % CONFETTI.length]);
      }
      var angle = Math.random() * Math.PI * 2;
      var reach = 120 + Math.random() * 140;
      var x = Math.cos(angle) * reach, y = Math.sin(angle) * reach - 40;
      var spin = (Math.random() - 0.5) * 720;
      bit.animate([
        { transform: "translate(0, 0) rotate(0deg) scale(0.4)", opacity: 1 },
        { transform: "translate(" + x + "px, " + y + "px) rotate(" + spin + "deg) scale(1)", opacity: 1, offset: 0.6 },
        { transform: "translate(" + x * 1.15 + "px, " + (y + 90) + "px) rotate(" + spin * 1.4 + "deg) scale(0.9)", opacity: 0 },
      ], { duration: 1100 + Math.random() * 500, easing: "cubic-bezier(0.2, 0.8, 0.3, 1)", fill: "forwards" });
      burst.appendChild(bit);
    }
    root.parentNode.appendChild(burst);
    timers.push(setTimeout(function () { burst.remove(); }, 1800));
  }

  function hitCell(event) {
    var box = board.getBoundingClientRect();
    var size = box.width / n;
    var col = Math.floor((event.clientX - box.left) / size);
    var row = Math.floor((event.clientY - box.top) / size) - 1;
    if (col < 0 || col >= n || row < -1 || row >= n) return null;
    if (row === -1) return col === n - 1 ? -1 : null;
    return row * n + col;
  }

  function onPointerDown(event) {
    if (solved || event.button > 0) return;
    touched();
    board.setPointerCapture(event.pointerId);
    drag = { cell: hitCell(event), x: event.clientX, y: event.clientY, moved: false, line: null, along: 0, speed: 0, t: event.timeStamp };
  }

  function onPointerMove(event) {
    if (!drag) return;
    var dx = event.clientX - drag.x, dy = event.clientY - drag.y;
    if (!drag.moved) {
      if (Math.hypot(dx, dy) < DRAG_START) return;
      drag.moved = true;
      startLine();
    }
    if (!drag.line) return;
    var size = board.getBoundingClientRect().width / n;
    var along = Math.max(0, Math.min(size, dx * drag.dir[0] + dy * drag.dir[1]));
    var dt = event.timeStamp - drag.t;
    if (dt > 0) drag.speed = (along - drag.along) / dt * 1000;
    drag.along = along;
    drag.t = event.timeStamp;
    drag.line.forEach(function (tile) {
      tile.style.translate = drag.dir[0] * along + "px " + drag.dir[1] * along + "px";
    });
  }

  // The tiles from the pressed one up to the empty space follow the finger.
  function startLine() {
    var cell = drag.cell;
    if (cell === null || cell === -1 || parkedHome || !core.slideLength(cell)) return;
    var blank = blankCell();
    var step = blank % n === cell % n ? (blank > cell ? n : -n) : (blank > cell ? 1 : -1);
    drag.dir = Math.abs(step) === 1 ? [Math.sign(step), 0] : [0, Math.sign(step)];
    drag.line = [];
    for (var c = cell; c !== blank; c += step) drag.line.push(tileEls[cells[c]]);
    drag.line.forEach(function (tile) { tile.classList.add("dragging"); });
  }

  function onPointerUp(event) {
    if (!drag) return;
    var current = drag;
    drag = null;
    if (!current.moved) return activate(current.cell);
    if (!current.line) {
      if (current.cell === -1 || (parkedHome && current.cell === n - 1)) toggleParked();
      return;
    }
    var size = board.getBoundingClientRect().width / n;
    release(current.line);
    if ((current.along > size / 2 || current.speed > SWIPE_SPEED) && core.slide(current.cell)) return slid();
    play("clack", 1);
  }

  function springBack() {
    if (drag && drag.line) {
      release(drag.line);
      play("clack", 1);
    }
    drag = null;
  }

  function release(line) {
    line.forEach(function (tile) {
      tile.classList.remove("dragging");
      tile.style.translate = "";
    });
  }

  // Arrow keys move the tile beside the empty space into it, as on a
  // keyboard 15 puzzle. Down at the top-right corner brings the parked tile.
  function onKey(event) {
    var offset = { ArrowLeft: [0, 1], ArrowRight: [0, -1], ArrowUp: [1, 0], ArrowDown: [-1, 0] }[event.key];
    if (!offset) return;
    event.preventDefault();
    if (solved) return;
    touched();
    if (parkedHome) return event.key === "ArrowUp" ? toggleParked() : bump(tileEls[n - 1]);
    var blank = blankCell();
    var row = Math.floor(blank / n) + offset[0], col = (blank % n) + offset[1];
    if (row === -1 && col === n - 1) return toggleParked();
    if (row >= 0 && row < n && col >= 0 && col < n) activate(row * n + col);
  }

  // Enter or Space on a tile button, as a screen reader sends it. Pointer
  // clicks have detail > 0 and are handled by the pointer events.
  function onKeyboardClick(event) {
    var tile = event.target.closest(".tile");
    if (event.detail !== 0 || !tile || solved) return;
    touched();
    var value = tileEls.indexOf(tile);
    activate(value === n - 1 && !parkedHome ? -1 : cells.indexOf(value));
  }

  function format(ms) {
    var s = Math.floor(ms / 1000);
    return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
  }

  function tick() {
    clockEl.textContent = format(elapsed + (startedAt === null ? 0 : performance.now() - startedAt));
  }

  function startClock() {
    startedAt = performance.now();
    clockTimer = setInterval(tick, 250);
  }

  function stopClock() {
    if (startedAt !== null) elapsed += performance.now() - startedAt;
    startedAt = null;
    clearInterval(clockTimer);
    tick();
  }

  // The first touch or key starts the clock and loads the sounds, as
  // browsers only play audio after one.
  function touched() {
    if (startedAt === null && !solved) startClock();
    if (audio || !window.AudioContext) return;
    audio = new AudioContext();
    ["click_1", "click_2", "click_3", "click_4", "click_5", "clack", "stuck", "snap"].forEach(function (name) {
      fetch("/assets/sounds/" + name + ".wav")
        .then(function (response) { return response.arrayBuffer(); })
        .then(function (data) { return audio.decodeAudioData(data); })
        .then(function (buffer) { sounds[name] = buffer; })
        .catch(function () {});
    });
  }

  function play(name, rate) {
    if (!soundOn || !audio || !sounds[name]) return;
    if (audio.state === "suspended") audio.resume();
    var source = audio.createBufferSource();
    source.buffer = sounds[name];
    source.playbackRate.value = rate;
    source.connect(audio.destination);
    source.start();
  }

  // A click other than the last one, at a slightly different pitch
  // (lib/core/feedback/click_variants.dart).
  function playClick() {
    var index = Math.floor(Math.random() * (lastClick < 0 ? 5 : 4));
    if (index === lastClick) index = 4;
    lastClick = index;
    play("click_" + (index + 1), 0.95 + Math.random() * 0.1);
  }

  var pictures = document.querySelectorAll('input[name="picture"]');
  pictures[Math.floor(Math.random() * pictures.length)].checked = true;
  pictures.forEach(function (input) { input.addEventListener("change", setPicture); });
  document.querySelectorAll('input[name="size"]').forEach(function (input) {
    input.addEventListener("change", newGame);
  });
  document.getElementById("new").addEventListener("click", newGame);
  againButton.addEventListener("click", function () {
    newGame();
    board.focus();
  });
  winEl.addEventListener("keydown", function (event) {
    if (event.key !== "Escape") return;
    winEl.hidden = true;
    board.focus();
  });
  soundButton.addEventListener("click", function () {
    soundOn = !soundOn;
    soundButton.setAttribute("aria-pressed", soundOn);
  });
  newGame();
})();
