# What the Beyond's eye-tracking pieces agree on; gaze reaches the beyond_gaze driver on 127.0.0.1:9020, a port compiled into both Baballonia and the driver.
rec {
  cameras = {
    service = "beyond-eye-cameras";
    # Off go-bsb-cams' default 8080, which other local servers here use.
    port = 8455;
    url = "http://localhost:${toString cameras.port}/stream";
  };
  driver = "beyond_gaze";
}
