{
  # keyd remaps at evdev, below the compositor, so it reaches TTYs, X11 and raw-scancode apps (Minecraft) that xkb's caps:escape misses.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = ["*"];
      settings.main.capslock = "esc";
    };
  };
}
