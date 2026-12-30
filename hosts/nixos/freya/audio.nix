# freya's internal audio (RT721 jack, RT1320 speaker amp, DMIC) on the generic SoundWire topology: amp controls unmuted, hand-tuned EQ for the missing vendor one.
{
  lib,
  pkgs,
  ...
}: let
  # These default off under the generic topology.
  controls = [
    "Speaker Switch"
    "rt1320-1 OT23 L Switch" # RT1320 amp left output terminal
    "rt1320-1 OT23 R Switch" # RT1320 amp right output terminal
    "Dmic0 Capture Switch" # built-in digital mic array
  ];
  amixer = "${pkgs.alsa-utils}/bin/amixer";
  setOn = lib.concatMapStringsSep "\n" (c: ''${amixer} -c sofsoundwire cset name="${c}" on'') controls;

  # The generic topology loads no vendor EQ or DRC, so the amp gets an unshaped feed; these bands are by ear.
  eqBands = [
    # Nothing under ~150 Hz is audible, just excursion that smears the mids; cascaded for a 4th-order slope.
    {
      shape = "highpass";
      freq = 140.0;
      q = 0.7;
      gain = 0.0;
    }
    {
      shape = "highpass";
      freq = 140.0;
      q = 0.7;
      gain = 0.0;
    }
    {
      freq = 300.0;
      q = 1.0;
      gain = 2.5;
    } # body, kept above the measured knee rather than on it
    {
      freq = 700.0;
      q = 1.2;
      gain = -3.5;
    } # small-enclosure boxiness
    {
      freq = 2000.0;
      q = 1.5;
      gain = -2.0;
    } # shout / listening fatigue
    {
      freq = 4500.0;
      q = 1.0;
      gain = 2.0;
    } # vocal presence
    {
      shape = "highshelf";
      freq = 10000.0;
      q = 0.7;
      gain = 1.5;
    } # air
  ];

  filterGraph = lib.custom.mkEqFilterGraph {
    bands = eqBands;

    # -3 dB, 10^(-3/20), keeps the worst overlapping band sum under 0 dBFS, as the open-loop RT1320 can't catch a clip; Nix has no pow(), so recompute by hand if retuned.
    preampMult = 0.7079457843841379;

    # Spelled out rather than replicated, so the port-to-channel mapping stays explicit.
    channels = ["FL" "FR"];
  };
in {
  # The Utopia plug in here too; `stereo-fallback` is the headphone DAC despite its name (renamed below).
  audio.focalUtopia2022 = {
    enable = true;
    target = "alsa_output.pci-0000_00_1f.3-platform-sof_sdw.stereo-fallback";
  };

  # FLAKE-UPDATE: drop this module once the kernel has a SoundWire machine driver for RT721+RT1320 (dmesg stops saying "No SoundWire machine driver"); until then UCM leaves one headphone sink and the amp and DMIC unclaimed.
  # Devices 2 and 10 are what the fallback profile (0) and HDMI (5-7) leave; by card name, as the index moves per boot.
  services.pipewire.extraConfig.pipewire."51-freya-internal-audio" = {
    "context.objects" = [
      {
        factory = "adapter";
        args = {
          "factory.name" = "api.alsa.pcm.sink";
          "node.name" = "freya-laptop-speakers";
          "node.description" = "Laptop Speakers";
          "media.class" = "Audio/Sink";
          "api.alsa.path" = "hw:sofsoundwire,2";
          "audio.channels" = 2;
          "audio.position" = "FL,FR";
          "node.icon-name" = "audio-speakers";
          # The `.0` suffix matters: bare `audioconvert.filter-graph` is parsed and silently dropped. Don't wrap the value in `filter.graph`, that errors.
          "audioconvert.filter-graph.0" = builtins.toJSON filterGraph;
        };
      }
      {
        factory = "adapter";
        args = {
          "factory.name" = "api.alsa.pcm.source";
          "node.name" = "freya-laptop-mic";
          "node.description" = "Laptop Microphone";
          "media.class" = "Audio/Source";
          "api.alsa.path" = "hw:sofsoundwire,10";
          "audio.channels" = 2;
          "audio.position" = "FL,FR";
          "node.icon-name" = "audio-input-microphone";
        };
      }
    ];
  };

  # Both default names are the PCI product string; the sink is in fact only the headphone jack.
  services.pipewire.wireplumber.extraConfig."52-freya-audio-names" = {
    "monitor.alsa.rules" = [
      {
        matches = [{"device.name" = "alsa_card.pci-0000_00_1f.3-platform-sof_sdw";}];
        actions.update-props = {
          "device.description" = "Internal Audio";
          "device.nick" = "Internal Audio";
        };
      }
      {
        matches = [{"node.name" = "alsa_output.pci-0000_00_1f.3-platform-sof_sdw.stereo-fallback";}];
        actions.update-props = {
          "node.description" = "Headphone Jack";
          "node.nick" = "Headphone Jack";
        };
      }
    ];
  };

  systemd.services.freya-audio-switches = {
    description = "Enable RT1320 speaker amp + DMIC (no kernel machine driver)";
    wantedBy = ["multi-user.target"];
    after = ["sound.target"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = pkgs.writeShellScript "freya-audio-switches" ''
        # SoundWire controls enumerate some time after sound.target.
        for _ in $(seq 1 30); do
          ${amixer} -c sofsoundwire cget name="Dmic0 Capture Switch" >/dev/null 2>&1 && break
          sleep 1
        done
        ${setOn}
      '';
    };
  };

  # The card drops these switches across suspend/resume.
  powerManagement.resumeCommands = lib.concatMapStringsSep "\n" (c: ''${amixer} -c sofsoundwire cset name="${c}" on || true'') controls;
}
