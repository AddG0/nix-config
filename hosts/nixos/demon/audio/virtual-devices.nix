# Mic → noise gate → mixer ← soundboard; music sink → music_input + Hugo TT2; mixer → main_input for Discord.
{pkgs, ...}: let
  # Device identifiers - update these if your hardware changes
  micDevice = "alsa_input.usb-Focusrite_Scarlett_Solo_4th_Gen_S1YE3VE3790E29-00.HiFi__Mic2__source";

  # A stream names one target, so fan-out takes patch cables; not passive so the mic reaches the mixer, dont-fallback so a missing target isn't replaced.
  mkPatchModule = {
    name,
    description,
    source,
    sink,
    position,
  }: {
    name = "libpipewire-module-loopback";
    args = {
      "node.description" = description;
      "audio.position" = position;
      "capture.props" = {
        "node.name" = "capture.${name}";
        "target.object" = source;
        "node.dont-fallback" = true;
      };
      "playback.props" = {
        "node.name" = name;
        "target.object" = sink;
        "node.dont-fallback" = true;
      };
    };
  };

  # Re-exposes `source` as `name`; passive, so nothing runs until something consumes `name`.
  mkTap = {
    name,
    description,
    source,
    position,
  }: {
    "context.modules" = [
      {
        name = "libpipewire-module-loopback";
        args = {
          "node.description" = description;
          "audio.position" = position;
          "capture.props" = {
            "node.name" = "capture.${name}";
            "target.object" = source;
            "node.dont-fallback" = true;
            "node.passive" = true;
          };
          "playback.props" = {
            "media.class" = "Audio/Source";
            "node.name" = name;
            "node.passive" = true;
          };
        };
      }
    ];
  };
in {
  # Feeding both mixer and DAC makes the Scarlett follow the DAC clock, safe only while core.nix pins both to one rate.
  services.pipewire = {
    # Links live on the nodes (target.object) so the session manager remakes them; a boot-time pw-link races the USB probe.
    extraConfig.pipewire = {
      # Microphone → Discord
      # ZamGate, a LADSPA noise gate, mutes cable static below the threshold; gate_source is the gated mic alone.
      "99-noise-gate.conf" = {
        "context.modules" = [
          {
            name = "libpipewire-module-filter-chain";
            args = {
              "node.description" = "Noise Gate";
              "media.name" = "Noise Gate";
              "filter.graph" = {
                nodes = [
                  {
                    type = "ladspa";
                    name = "gate";
                    plugin = "ZamGate-ladspa";
                    label = "ZamGate";
                    control = {
                      # Was -62, Needs testing at lower levels
                      "Threshold" = -55.0; # dB; audio below this level is muted
                      "Makeup" = 2.8; # dB; boost because my mic is quiet (≈1.4x volume)
                    };
                  }
                ];
              };
              "capture.props" = {
                "node.name" = "capture.gate_source";
                "node.passive" = true;
                "node.target" = micDevice;
              };
              "playback.props" = {
                "node.name" = "gate_source";
                "media.class" = "Audio/Source";
                "audio.position" = ["MONO"];
              };
            };
          }
        ];
      };

      # `soundboard /path/to/clip.mp3` plays into soundboard_sink, heard as soundboard_source.
      "99-soundboard.conf" = {
        "context.modules" = [
          {
            name = "libpipewire-module-loopback";
            args = {
              "node.description" = "Soundboard";
              # Feeds only the MONO mixer; what you hear is a separate stream to the default device.
              "audio.position" = ["MONO"];
              "capture.props" = {
                "media.class" = "Audio/Sink";
                "node.name" = "soundboard_sink";
              };
              "playback.props" = {
                "media.class" = "Audio/Source";
                "node.name" = "soundboard_source";
              };
            };
          }
        ];
      };

      # The mic Discord picks; a summing point must be a real sink, since a stream targets only one object.
      "99-main-input.conf" = {
        "context.modules" = [
          {
            name = "libpipewire-module-loopback";
            args = {
              "node.description" = "Main Input";
              "audio.position" = ["MONO"];
              "capture.props" = {
                "media.class" = "Audio/Sink";
                "node.name" = "main_input_sink";
                "stream.dont-remix" = true;
                "node.passive" = true; # Don't generate silence when nothing connected
              };
              "playback.props" = {
                "media.class" = "Audio/Source";
                "node.name" = "main_input";
                "stream.dont-remix" = true;
                "node.passive" = true;
              };
            };
          }
        ];
      };

      # main_input sums two producers, so each needs its own patch cable in.
      "99-main-input-patches.conf" = {
        "context.modules" = [
          (mkPatchModule {
            name = "gate_to_main_input";
            description = "Noise Gate → Main Input";
            source = "gate_source";
            sink = "main_input_sink";
            position = ["MONO"];
          })
          (mkPatchModule {
            name = "soundboard_to_main_input";
            description = "Soundboard → Main Input";
            source = "soundboard_source";
            sink = "main_input_sink";
            position = ["MONO"];
          })
        ];
      };

      # The mic on a node mic-mute leaves alone (it mutes main_input), for apps that keep capturing while muted.
      "99-direct-input.conf" = mkTap {
        name = "direct_input";
        description = "Direct Input";
        source = "gate_source";
        position = ["MONO"];
      };

      # Music → Discord + speakers
      # Spotify and Zen are routed to "Music Sink" below; pick "Music Input" as a Discord music bot's mic.
      "99-music-sink.conf" = {
        "context.modules" = [
          {
            name = "libpipewire-module-loopback";
            args = {
              "node.description" = "Music Sink";
              "capture.props" = {
                "media.class" = "Audio/Sink";
                "node.name" = "music_sink";
              };
              "playback.props" = {
                "media.class" = "Audio/Source";
                "node.name" = "music_source";
              };
            };
          }
        ];
      };

      "99-music-input.conf" = mkTap {
        name = "music_input";
        description = "Music Input";
        source = "music_source";
        position = ["FL" "FR"];
      };

      # Sets the music you hear on the Hugo ("Mult" below) without touching music_input's feed to Discord.
      "99-music-monitor.conf" = {
        "context.modules" = [
          {
            name = "libpipewire-module-filter-chain";
            args = {
              "node.description" = "Music Monitor";
              "media.name" = "Music Monitor";
              "filter.graph" = {
                nodes = [
                  {
                    type = "builtin";
                    name = "vol";
                    label = "linear";
                    control = {
                      "Mult" = 1.2; # gain applied to what you hear (1.0 = unchanged)
                      "Add" = 0.0;
                    };
                  }
                ];
              };
              "capture.props" = {
                "node.name" = "capture.music_monitor";
                "audio.position" = ["FL" "FR"];
                "target.object" = "music_source";
                "node.dont-fallback" = true;
                "node.passive" = true; # Don't generate silence when no music plays
              };
              # A stream, not an Audio/Source: only streams get routed.
              "playback.props" = {
                "node.name" = "music_monitor";
                "media.class" = "Stream/Output/Audio";
                "audio.position" = ["FL" "FR"];
                # No target.object or node.dont-fallback: either stops it following the default sink and so skips eq.nix's correction. Reconnect stays on for when the DAC returns.
              };
            };
          }
        ];
      };
    };

    # Auto-route Spotify and Zen Browser to Music Sink
    extraConfig.pipewire-pulse."99-music-routing" = {
      "pulse.rules" = [
        {
          matches = [
            {"application.name" = "spotify";}
          ];
          actions.update-props = {
            "target.object" = "music_sink";
          };
        }
        {
          matches = [
            {"application.name" = "Zen";}
          ];
          actions.update-props = {
            "target.object" = "music_sink";
          };
        }
      ];
    };

    # Make ZamGate (LADSPA) available on LADSPA_PATH for filter-chain
    extraLadspaPackages = [pkgs.zam-plugins];
  };
}
