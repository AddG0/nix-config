{
  optional,
  suites,
  ...
}:
with optional.home.gaming.vr; {
  vr.home = suites.gaming.home ++ [core];
  bigscreen-beyond.home = suites.vr.home ++ [bigscreen-beyond];
}
