# Flipper Zero, a handheld radio, RFID and infrared multi-tool, reachable by qFlipper, its desktop app.
{config, ...}: {
  hardware.flipperzero.enable = true;

  # qFlipper's rule matches the USB parent, so uaccess misses the node and dialout is the reliable path.
  users.users.${config.hostSpec.primaryUsername}.extraGroups = ["dialout"];
}
