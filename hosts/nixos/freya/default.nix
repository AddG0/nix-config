#############################################################
#
#  freya - Main Desktop
#  NixOS running on Ryzen 9 9900X3D, GTX 5090, 128GB RAM
#
###############################################################
{
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = lib.flatten [
    inputs.stylix.nixosModules.stylix
    #################### Hardware ####################
    inputs.hardware.nixosModules.common-cpu-intel
    inputs.hardware.nixosModules.common-pc-ssd

    #################### Misc Inputs ####################
    ./graphics.nix
    ./hardware-configuration.nix
    ./razer-blade-keyboard.nix
    ./razer-battery-care.nix
    ./audio.nix
    # ./ai.nix

    (lib.custom.useSuite lib.custom.suites.hyprland)
    (lib.custom.useSuite lib.custom.suites.docker)
    (lib.custom.useSuite lib.custom.suites.awsvpnclient)
    (lib.custom.useSuite lib.custom.suites.gaming)
    (with lib.custom.optional.hosts; [nix-cache])
    (with lib.custom.optional.hosts.nixos; [
      audio # pipewire and cli controls
      determinate
      obs # obs
      # nix-builders.client
      onepassword
      plymouth # fancy boot screen
      secureboot-shim
    ])
    (with lib.custom.optional.hosts.nixos.development; [
      # mysql
      postgres
      # redis
    ])
    (with lib.custom.optional.hosts.nixos.hardware; [
      cachyos-kernel
      openrazer # openrazer
      wacom-dial-scroll
      wooting # wooting keyboard
    ])
    (with lib.custom.optional.hosts.nixos.services; [
      airpods-autoconnect
      automatic-timezoned
      bluetooth
      # bt-proximity
      display-managers.noctalia-greeter
      earlyoom
      ollama
      openssh # allow remote SSH access
      openvpn
      printing
      tailscale # mesh VPN for secure remote access
    ])
  ];

  networking = {
    networkmanager.enable = true;
  };

  programs.captive-browser = {
    enable = true;
    interface = "wlo1";
  };

  # Press 'w' at boot menu to jump to Windows
  boot.loader = {
    systemd-boot = {
      enable = true;
      configurationLimit = 20;
    };
    efi.canTouchEfiVariables = true;
  };

  yubikey = {
    enable = true;
    autoScreenActivate = true;
    autoScreenLock = true;
  };

  # FLAKE-UPDATE: drop once the cachyos kernel carries an upstream fix for the
  # eDP port-A resume hang (drm/xe #7791); re-check after `nix flake update`.
  # Neuters intel_cx0_pll_power_save_wa() — full rationale in the patch header.
  boot.kernelPatches = [
    {
      name = "xe-ptl-phya-resume-fix";
      patch = ./patches/0001-neuter-cx0-pll-power-save-wa.patch;
    }
  ];

  # Reduce kernel's eagerness to swap. Default is 60; at 10 the kernel only
  # swaps under genuine memory pressure rather than proactively.
  boot.kernel.sysctl."vm.swappiness" = 10;

  # hardware.bluetooth.powerOnBoot = true only fires its udev rule on
  # initial controller registration at boot — after suspend/resume the
  # controller hardware comes back but stays Powered: no. Toggle it on
  # every resume so the controller is usable without manual intervention.
  # bluetoothd is in a transient state right at resume (D-Bus answers but
  # the power-on doesn't stick), so retry until the controller actually
  # reports Powered: yes.
  powerManagement.resumeCommands = ''
    for i in 1 2 3 4 5 6 7 8 9 10; do
      ${pkgs.bluez}/bin/bluetoothctl power on >/dev/null 2>&1 || true
      sleep 1
      if ${pkgs.bluez}/bin/bluetoothctl show 2>/dev/null | ${pkgs.gnugrep}/bin/grep -q "Powered: yes"; then
        break
      fi
    done
  '';

  # Host-specific Monitor Spec
  # --------
  # | eDP-1 |
  # | 2560x1600@240Hz |
  # | Samsung built-in |
  # --------
  display = {
    defaultMonitor.enable = false;
    monitors = [
      {
        output = "eDP-1";
        width = 2560;
        height = 1600;
        refreshRate = 240;
        x = 0;
        y = 0;
        scale = 1.25;
        primary = true;
        oled = true;
        vrr = "on";
        hdr = true;
        bitdepth = 10;
      }
    ];
  };

  hostSpec = {
    hostName = "freya";
    hostPlatform = "x86_64-linux";
    telemetry.enabled = true;
    hostType = "laptop";
  };

  # Runtime profile switching
  #   powerprofilesctl set power-saver|balanced|performance
  #   asusctl profile -P Quiet|Balanced|Performance
  services.power-profiles-daemon.enable = true;

  # 64GB swap file for hibernate support (RAM is 62GB)
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 64 * 1024;
    }
  ];

  boot.resumeDevice = "/dev/disk/by-uuid/8d35d53d-c3c1-4ed0-8a09-513992136532";

  # From filefrag -v; without it hibernate writes an image and silently cold-boots.
  boot.kernelParams = ["resume_offset=6469632"];

  # s2idle only: stops the dGPU wake-to-evict that hung suspend.
  hardware.nvidia.moduleParams.nvidia.NVreg_EnableS0ixPowerManagement = 1;

  # s2idle costs 1.3 W (~72h); hand off to hibernate once actually discharging.
  # services.logind.settings.Login.HandleLidSwitch = "suspend-then-hibernate";
  # systemd.sleep.settings.Sleep = {
  #   HibernateDelaySec = "45min";
  #   HibernateOnACPower = false;
  # };

  # Battery status reporting for desktop widgets
  services.upower.enable = true;

  services.libinput.mouse.accelSpeed = lib.mkForce "0.6";

  # Tuning for 24 GiB VRAM (RTX 5090 Laptop). The 65k context default in the
  # shared ollama module pushes qwen3.5:27b past VRAM (KV cache alone ~7.7 GiB),
  # causing Ollama to evict and reload the model whenever GPU pressure shifts.
  # 32k context + q8_0 KV cache keeps the model fully resident; keep_alive=-1
  # prevents idle unloads on top of that.
  services.ollama.environmentVariables = {
    OLLAMA_CONTEXT_LENGTH = lib.mkForce "32768";
    OLLAMA_NUM_PARALLEL = "4";
    OLLAMA_KV_CACHE_TYPE = "q8_0";
    OLLAMA_FLASH_ATTENTION = "1";
    OLLAMA_KEEP_ALIVE = "-1";
    OLLAMA_MAX_LOADED_MODELS = "1";
  };
}
