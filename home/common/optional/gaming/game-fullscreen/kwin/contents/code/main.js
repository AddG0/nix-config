// game-fullscreen for Plasma: the policy of ../../../policy.sh inside KWin. Settings come from kwinrc's [Script-gamefullscreen].
const games = new RegExp(readConfig("Games", "^$"));
// An output name to move games to; empty leaves them where they open.
const target = readConfig("Output", "");
// ARK: Survival Ascended's splash stays up 3.6–7.2 s, until its game window maps.
const splashSeconds = readConfig("SplashSeconds", 10);
// A window narrower than this share of its monitor may be a splash (Rocket League's is 800 px of 3840).
const splashFraction = 0.6;

function describe(window) {
  return `${window.resourceClass} "${window.caption}"`;
}

function smallWindow(window) {
  const area = workspace.clientArea(KWin.FullScreenArea, window);
  return window.frameGeometry.width < area.width * splashFraction;
}

function outputNamed(name) {
  return workspace.screens.find((output) => output.name === name);
}

function fullscreen(window) {
  if (window.fullScreen) return;
  let where = "";
  if (target) {
    const output = outputNamed(target);
    if (!output) {
      print(
        `game-fullscreen: ${target} is not connected; fullscreening ${describe(window)} where it opened`,
      );
    } else if (window.output.name !== target) {
      workspace.sendClientToScreen(window, output);
      where = ` on ${target}`;
    }
  }
  workspace.activeWindow = window;
  window.fullScreen = true;
  print(`game-fullscreen: fullscreened ${describe(window)}${where}`);
}

function handle(window) {
  if (!window.normalWindow && !window.dialog) return;
  if (!games.test(window.resourceClass)) return;
  if (!smallWindow(window)) {
    fullscreen(window);
    return;
  }
  // A splash closes before the game's own window opens; one still open after the wait is the game.
  let closed = false;
  window.closed.connect(() => {
    closed = true;
  });
  const timer = new QTimer();
  timer.singleShot = true;
  timer.interval = splashSeconds * 1000;
  timer.timeout.connect(() => {
    if (closed) {
      print(
        `game-fullscreen: ${describe(window)} closed within ${splashSeconds} s; left it alone as a splash`,
      );
    } else {
      fullscreen(window);
    }
  });
  timer.start();
}

workspace.windowAdded.connect(handle);
