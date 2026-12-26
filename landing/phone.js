// Builds the repeated pieces of the 3D phone: layer edges and touch squares.

const TOUCH_SQUARES = 6 * 13;

// Each layer gets its thickness from copies of its outline stacked behind it.
export function addThickness(phone) {
  for (const layer of phone.querySelectorAll(".layer")) {
    for (let depth = Number(layer.dataset.slices); depth > 0; depth--) {
      const slice = document.createElement("div");
      slice.className = "slice";
      slice.style.setProperty("--depth", depth);
      layer.prepend(slice);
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
