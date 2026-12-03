# Step 03 — Queue panel, right-click actions, safe song rows

## Goal
Manage the play queue without accidentally replacing it.

## Done
- **Queue panel** (Figma `Desktop - 5`): ☰ toggles a 303px #272727 panel with
  36px top corners. It sits on the right edge, starts below the page heading and
  runs down behind the player bar; while it's open, ☰ becomes `menu_open`.
  - Songs already played are dimmed and the current one is in accent. Clicking
    a song jumps to it; ✕ on hover removes it; "clear" removes everything after
    the current song.
  - It overlays the grid/list as in Figma. On the album page the track list
    shrinks instead, so the row buttons stay reachable.
- **Right-click menu** (`TrackMenu`) with three actions:
  - on a song in the album page: *play from here*, *play next*, *add to queue*;
  - on an album or single tile (grid and list): *play*, *play next*, *add to
    queue*, which act on the whole album.
- **Same actions as buttons** (`TrackButtons`): every song row on the album
  page has ▶ / play-next / add-to-queue buttons. They're dimmed until the row
  is hovered or selected, and have tooltips. The album header has play-next
  and add-to-queue buttons next to the play pill.
- **Safe clicks:** a single click on a song only selects it. Double-click,
  right-click or the buttons are needed to change what's playing, so a stray
  trackpad tap can't replace the queue.
- **Feedback:** a purple pill above the player bar says "added N songs to
  queue" or "playing N songs next".
- **Show metadata** (right-click only, single songs only; hidden on album tiles
  with several songs): a popup styled after the Figma notification popups
  (`Frame 12`). It lists every tag in the file, the audio details (codec,
  sample rate, channels, bit depth, bitrate, length) and the file details
  (path, container, size, modified, cover art). Values are selectable for
  copying; Esc, clicking outside, or "close" dismiss it.
- **Matroska files:** `.mkv` is scanned, and covers stored as Matroska
  attachments (what `yt-dlp --embed-thumbnail` produces) are read.

## Behaviour details
- Adding to an empty queue loads the first song **paused**; play starts it.
- Next/previous keep the current play/pause state.
- When the last song ends, the queue is cleared.

## Icons
`playlist_play` (play next), `playlist_add` (add to queue) and `info` (show metadata) come from Google
Material Symbols (Apache-2.0), the same family as the Figma icons, recolored
to the Figma icon color `#E7E0E8`. Figma has no icons for these actions.

## Not yet
Drag to reorder the queue; saving the queue between sessions; shuffle/repeat.
