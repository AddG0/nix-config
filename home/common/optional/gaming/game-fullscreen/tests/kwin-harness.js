// Runs the KWin script (argv[2]) in a fake KWin described by a JSON scenario (argv[3]) and prints what it did, one line per action.
// Scenario: {config, screens: [names], windows: [{caption, resourceClass, width, output, fullScreen?, dialog?, closesBeforeTimer?}]}
const fs = require("fs");
const vm = require("vm");

const scenario = JSON.parse(process.argv[3]);
const actions = [];
const timers = [];

function signal() {
  const handlers = [];
  return {
    connect: (f) => handlers.push(f),
    emit: (...args) => handlers.forEach((f) => f(...args)),
  };
}

class QTimer {
  constructor() {
    this.timeout = signal();
    timers.push(this);
  }
  start() {}
}

const screens = scenario.screens.map((name) => ({ name }));
const workspace = {
  screens,
  windowAdded: signal(),
  clientArea: () => ({ width: 3840 }),
  sendClientToScreen: (window, output) => {
    actions.push(`move ${window.caption} ${output.name}`);
    window.output = output;
  },
  set activeWindow(window) {
    actions.push(`focus ${window.caption}`);
  },
};

vm.runInNewContext(fs.readFileSync(process.argv[2], "utf8"), {
  workspace,
  QTimer,
  KWin: { FullScreenArea: 1 },
  readConfig: (key, fallback) =>
    key in scenario.config ? scenario.config[key] : fallback,
  print: (message) => actions.push(message),
});

for (const w of scenario.windows) {
  let fullScreen = w.fullScreen || false;
  const window = {
    caption: w.caption,
    resourceClass: w.resourceClass,
    normalWindow: !w.dialog,
    dialog: !!w.dialog,
    frameGeometry: { width: w.width },
    output: screens.find((s) => s.name === w.output),
    closed: signal(),
    get fullScreen() {
      return fullScreen;
    },
    set fullScreen(value) {
      actions.push(`fullscreen ${w.caption}`);
      fullScreen = value;
    },
  };
  workspace.windowAdded.emit(window);
  if (w.closesBeforeTimer) window.closed.emit();
}
timers.forEach((timer) => timer.timeout.emit());
console.log(actions.join("\n"));
