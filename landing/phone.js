// Builds the repeated pieces of the 3D phone: layer edges and touch squares.

const TOUCH_SQUARES = 6 * 13;

// Layers, buttons and raised parts get their thickness from copies of their outline stacked behind them.
export function addThickness(phone) {
  for (const part of phone.querySelectorAll("[data-slices]")) {
    const count = Number(part.dataset.slices);
    part.style.setProperty("--slices", count);
    for (let depth = count; depth > 0; depth--) {
      const slice = document.createElement("div");
      slice.className = "slice";
      slice.style.setProperty("--depth", depth);
      part.prepend(slice);
    }
  }
}

// The glass works like the app's touch test: scrolling sweeps it, and the pointer paints it.
export function createTouchGrid(container) {
  const squares = Array.from({ length: TOUCH_SQUARES }, () =>
    container.appendChild(document.createElement("span")),
  );
  container.addEventListener("pointerover", (event) => {
    if (event.target !== container) event.target.classList.add("painted");
  });

  return {
    sweep(fraction) {
      const count = Math.round(fraction * squares.length);
      squares.forEach((square, index) => square.classList.toggle("swept", index < count));
      if (!fraction) squares.forEach((square) => square.classList.remove("painted"));
    },
  };
}
