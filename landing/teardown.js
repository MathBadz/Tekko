// Turns scrolling and the pointer into the pose of the phone and its check squares.

const STEPS = ["intro", "screen", "sound", "camera", "controls", "signal", "inside"];
// Number of app tests behind each step after the intro, in the app's order.
const TESTS_PER_STEP = [4, 5, 3, 4, 5, 4];
// The demo's one fault is the earpiece, the second sound test.
const FAILED_TEST = 5;
// A step's tests start filling this long before it arrives, and finish just before
// it does, so a scroll that stops a few pixels short still completes them.
const LEAD_IN = 0.7;
const FILL_SPAN = 0.6;
// Share of the remaining distance covered in one 60 Hz frame.
const EASE = 0.14;
const ENTRANCE_EASE = 0.05;
const FRAME_MS = 1000 / 60;
const LONGEST_FRAME_MS = 100;

const clamp = (value, low = 0, high = 1) => Math.min(high, Math.max(low, value));
const smooth = (value) => value * value * (3 - 2 * value);
// How far a step's own animation has run, from 0 to 1.
const arrival = (position, step) => clamp((position - (step - LEAD_IN)) / FILL_SPAN);

export function setUpTeardown({ section, touchGrid }) {
  const stage = section.querySelector(".stage");
  const phone = section.querySelector(".phone");
  const checks = section.querySelector(".checks");
  const tally = checks.querySelector(".tally");
  const steps = [...section.querySelectorAll(".step")];
  const calm = window.matchMedia("(prefers-reduced-motion: reduce)");

  const total = TESTS_PER_STEP.reduce((sum, count) => sum + count, 0);
  const squares = Array.from({ length: total }, () =>
    checks.querySelector(".squares").appendChild(document.createElement("li")),
  );
  checks.hidden = false;

  const target = { open: 0, focus: 0, "tilt-x": 0, "tilt-y": 0 };
  // The phone starts apart and puts itself together as the page opens.
  const current = { ...target, open: calm.matches ? 0 : 1 };
  let ease = ENTRANCE_EASE;
  let frame = 0;
  let last = 0;

  const move = (now) => {
    // Scaled by the time passed, so it moves at the same speed on any screen.
    const elapsed = Math.min(now - last, LONGEST_FRAME_MS) / FRAME_MS;
    const blend = 1 - (1 - ease) ** Math.max(elapsed, 0);
    last = now;
    let moving = false;
    for (const [name, value] of Object.entries(target)) {
      const gap = value - current[name];
      if (calm.matches || Math.abs(gap) < 0.001) {
        current[name] = value;
      } else {
        current[name] += gap * blend;
        moving = true;
      }
      phone.style.setProperty(`--${name}`, current[name].toFixed(4));
    }
    frame = moving ? requestAnimationFrame(move) : 0;
    if (!moving) ease = EASE;
  };
  const run = () => {
    if (frame) return;
    last = performance.now();
    frame = requestAnimationFrame(move);
  };

  // 0 on the intro, 1 once the second step has taken its place, and so on.
  const readPosition = () => {
    const starts = steps.map((step) => step.offsetTop - steps[0].offsetTop);
    const next = starts.findIndex((start) => start > window.scrollY);
    if (next === -1) return steps.length - 1;
    const index = Math.max(next - 1, 0);
    return index + clamp((window.scrollY - starts[index]) / (starts[next] - starts[index]));
  };

  const showChecks = (position) => {
    const done = TESTS_PER_STEP.reduce(
      (sum, count, index) => sum + Math.floor(count * arrival(position, index + 1) + 0.001),
      0,
    );
    squares.forEach((square, index) => {
      square.className = index >= done ? "" : index === FAILED_TEST ? "failed" : "passed";
    });
    const fault = done === total ? ", 1 fault: earpiece" : done > FAILED_TEST ? ", 1 fault" : "";
    tally.textContent = `${done} of ${total} checked${fault}`;
  };

  const update = () => {
    const position = readPosition();
    phone.dataset.step = STEPS[Math.round(position)];
    target.open = calm.matches ? Math.round(clamp(position)) : smooth(clamp(position));
    // The view turns to the board between the screen step and the sound step.
    const turn = clamp((position - 1.1) / 0.6);
    target.focus = calm.matches ? Math.round(turn) : smooth(turn);
    phone.style.setProperty("--inside", arrival(position, STEPS.indexOf("inside")).toFixed(3));
    touchGrid.sweep(arrival(position, 1));
    showChecks(position);
    run();
  };

  stage.addEventListener("pointermove", (event) => {
    if (event.pointerType !== "mouse" || calm.matches) return;
    const box = stage.getBoundingClientRect();
    target["tilt-x"] = ((event.clientX - box.left) / box.width) * 2 - 1;
    target["tilt-y"] = ((event.clientY - box.top) / box.height) * 2 - 1;
    run();
  });
  stage.addEventListener("pointerleave", () => {
    target["tilt-x"] = 0;
    target["tilt-y"] = 0;
    run();
  });

  window.addEventListener("scroll", update, { passive: true });
  window.addEventListener("resize", update);
  update();
}
