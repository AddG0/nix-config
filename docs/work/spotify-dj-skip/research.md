# Skipping Spotify DJ segments — research (2026-12-06)

How Spotify behaves when the playerctl-rules watcher skips a DJ segment, and why it sometimes lands past the
song the DJ announced. Data: the watcher's journal (30 days) and live trials on demon with the watcher stopped.

## DJ segments cannot be seeked

Four live "Up next" segments all reported `mpris:length = 0`, `CanSeek = false`, and a position stuck near 20 µs.
Seeking to the end of a segment, so Spotify moves on by itself, is not possible.

## One Next lands on the announced song

A one-process trial skipped to ten "Up next" segments, muted each, waited, pressed Next once, and read where
Spotify settled. 9 of 10 landed on the announced song (`/track/<id>` of the segment's `/media/<id>`), at every
wait tried: 0, 0.3, 1, 2 and 3 s. The miss was at 1 s. When the wait comes doesn't matter.

## Pressing Next twice causes the overshoot

The watcher re-presses Next when metadata still shows the segment about 0.4 s after a skip. Over 30 days of
"Up next" segments:

| Next presses | landed on the announced song | went past it |
|---|---|---|
| 1 | 117 | 21 |
| 2 or more | 0 | 26 |

Every second press carried past the announced song, so the "ignored" first press was in fact MPRIS lag.
"still on a matching track; skipping again" appears 48 times in the same period.
An earlier count, "47 of 47 skips overshot", came only from segments that logged a return, so it counted misses alone.

## Spotify is slow on Next at a natural DJ break

When a song plays out into an "Up next" segment, Spotify takes 3.5-4.9s to act on Next (4 of 4 timed); after a
hand-skip onto a segment it moves within about half a second. A 2s wait before re-pressing therefore double-skipped
every natural break (3 of 3) and skipped a real song; waiting up to 8s gave one press each time.
At a natural break the segment's id pointed at the song that had just played in 7 of 7 runs, so one Next is right
and there is no announced song to return to.

## Live check of the 8s watcher

The staged watcher, run against Spotify with the service stopped, passed every trial: 4 hand-skips onto a segment,
4 skips of the song landed on afterwards (moved forward, watcher idle), 3 natural breaks, 2 rapid 0.4s skip runs and
2 pauses on a segment. Each made one Next, none went back, and all 10 segments were muted and unmuted.

## Other findings

- The DJ's name changes ("DJ X", then "DJ Tess" from 2026-12-06); its segments are always `/com/spotify/media/`,
  songs `/com/spotify/track/`.
- In 21 of 71 "Up next" segments the id pointed at the song that had just finished, not the next one.
- Pressing Previous after an overshoot reached the announced song 13 of 47 times.

## Method

Scripts lived in `/tmp/playerctl-review/` (not kept): `seek-probe.sh` (seek attempt and properties),
`timing-trial.sh <delays…>` (skip to a segment, mute, wait, one Next, record where it settled),
`trials.sh` (drives the live watcher through each case above and checks the end state). The early probes called a
`pactl` that wasn't on PATH, so they never muted; `trials.sh` uses the service's own tool PATH.
Journal parsing used `journalctl --user -u playerctl-rule-spotify -o short-unix` with the watcher's debug events.
