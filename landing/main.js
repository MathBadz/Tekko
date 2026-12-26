// Starts the page's two moving parts: the phone teardown and the report screens.

import { addThickness, createTouchGrid } from "./phone.js";
import { setUpTeardown } from "./teardown.js";

// The screens face forward once their top has climbed this far up the window.
const SCREENS_FLAT_AT = 0.75;

function setUpScreens(row) {
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
  const turn = () => {
    const climbed = window.innerHeight - row.getBoundingClientRect().top;
    const flat = Math.min(1, Math.max(0, climbed / (window.innerHeight * SCREENS_FLAT_AT)));
    row.style.setProperty("--flat", flat.toFixed(3));
  };
  window.addEventListener("scroll", turn, { passive: true });
  window.addEventListener("resize", turn);
  turn();
}

const section = document.querySelector(".teardown");
addThickness(section.querySelector(".phone"));
setUpTeardown({ section, touchGrid: createTouchGrid(section.querySelector(".touch-grid")) });
setUpScreens(document.querySelector(".screens"));
