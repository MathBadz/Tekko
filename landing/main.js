// Hero touch grid and the faulty-pixel demonstration.

const CELL = 44;
const EMPTY = "#2a5f94";
const FILLED = "#f2a521";
// White text sits on these cells, and white on amber would be unreadable.
const FILLED_UNDER_TEXT = "#0c3560";
const INSET = 3;

function setUpTouchGrid(hero) {
  const canvas = hero.querySelector(".hero-grid");
  const count = hero.querySelector(".hero-count");
  const context = canvas.getContext("2d");
  let columns = 0;
  let rows = 0;
  let width = 0;
  let height = 0;
  let touched = new Set();
  let underText = new Set();
  let last = null;

  const drawCell = (index) => {
    const x = (index % columns) * width;
    const y = Math.floor(index / columns) * height;
    context.clearRect(x, y, width, height);
    if (touched.has(index)) {
      context.fillStyle = underText.has(index) ? FILLED_UNDER_TEXT : FILLED;
      context.fillRect(x + 1, y + 1, width - 2, height - 2);
    } else {
      context.strokeStyle = EMPTY;
      context.strokeRect(x + INSET, y + INSET, width - INSET * 2, height - INSET * 2);
    }
  };

  const showCount = () => {
    count.textContent = touched.size ? `${touched.size} of ${columns * rows} squares` : "";
  };

  const findCellsUnderText = (box) => {
    const cells = new Set();
    for (const node of hero.querySelectorAll("nav a, h1, .lead, .status, .hero-readout")) {
      const text = node.getBoundingClientRect();
      const firstRow = Math.floor((text.top - box.top) / height);
      const lastRow = Math.floor((text.bottom - box.top) / height);
      const firstColumn = Math.floor((text.left - box.left) / width);
      const lastColumn = Math.floor((text.right - box.left) / width);
      for (let row = firstRow; row <= lastRow; row++) {
        for (let column = firstColumn; column <= lastColumn; column++) cells.add(row * columns + column);
      }
    }
    return cells;
  };

  const resize = () => {
    const box = canvas.getBoundingClientRect();
    const scale = window.devicePixelRatio || 1;
    const nextColumns = Math.max(1, Math.round(box.width / CELL));
    const nextRows = Math.max(1, Math.round(box.height / CELL));
    // Phones resize when the address bar hides; keep progress unless the grid changed.
    if (nextColumns !== columns || nextRows !== rows) touched = new Set();
    columns = nextColumns;
    rows = nextRows;
    width = box.width / columns;
    height = box.height / rows;
    underText = findCellsUnderText(box);
    canvas.width = Math.round(box.width * scale);
    canvas.height = Math.round(box.height * scale);
    context.setTransform(scale, 0, 0, scale, 0, 0);
    for (let index = 0; index < columns * rows; index++) drawCell(index);
    showCount();
  };

  const touch = (event) => {
    const box = canvas.getBoundingClientRect();
    const point = { x: event.clientX - box.left, y: event.clientY - box.top };
    const from = last ?? point;
    // Fills the gap a fast movement leaves between two events.
    const steps = Math.ceil(Math.hypot(point.x - from.x, point.y - from.y) / (CELL / 2)) || 1;
    for (let step = 0; step <= steps; step++) {
      const column = Math.floor((from.x + ((point.x - from.x) * step) / steps) / width);
      const row = Math.floor((from.y + ((point.y - from.y) * step) / steps) / height);
      const index = row * columns + column;
      const isInside = column >= 0 && column < columns && row >= 0 && row < rows;
      if (isInside && !touched.has(index)) {
        touched.add(index);
        drawCell(index);
      }
    }
    last = point;
    showCount();
  };

  const release = () => { last = null; };
  hero.addEventListener("pointermove", touch);
  hero.addEventListener("pointerdown", (event) => { release(); touch(event); });
  hero.addEventListener("pointerleave", release);
  hero.addEventListener("pointercancel", release);
  new ResizeObserver(resize).observe(hero);
  document.fonts.ready.then(resize);
}

const NOTES = {
  white: "One fault shows: a pixel with no green, so it looks magenta. The other is hidden.",
  black: "The other fault shows: a pixel whose red never turns off.",
  red: "Neither fault shows. A phone could pass on this colour alone.",
  green: "Both faults show. The first is black and the second is yellow.",
  blue: "Only the stuck red pixel shows, mixed with blue into magenta.",
};

function setUpPixelDemo(section) {
  const panel = section.querySelector(".panel");
  const note = section.querySelector(".pixel-note");
  const buttons = [...section.querySelectorAll("[data-color]")].filter((node) => node.tagName === "BUTTON");
  const show = (color) => {
    panel.dataset.color = color;
    note.textContent = NOTES[color];
    for (const button of buttons) {
      button.setAttribute("aria-pressed", String(button.dataset.color === color));
    }
  };
  for (const button of buttons) {
    button.addEventListener("click", () => show(button.dataset.color));
  }
  show("white");
}

setUpTouchGrid(document.querySelector(".hero"));
setUpPixelDemo(document.querySelector(".pixel"));
