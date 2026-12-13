# What the Beyond's eye-tracking pieces agree on.
rec {
  cameras = {
    service = "beyond-eye-cameras";
    # Off go-bsb-cams' default 8080, which other local servers here use.
    port = 8455;
    url = "http://localhost:${toString cameras.port}/stream";
  };
  driver = {
    name = "beyond_gaze";
    # Where it receives gaze on 127.0.0.1, UDP; compiled into Baballonia's DFR output too.
    port = 9020;
  };
}
