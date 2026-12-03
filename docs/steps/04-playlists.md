# Step 04 — Playlists

Status:
- **Back end:** done (`library/Playlists.{h,cpp}`, the `Playlists` QML singleton).
- **Stage 1, browse and play:** done. Playlists tab grid (`PlaylistGrid`,
  `PlaylistCover` with picture or mosaic), playlist page (`PlaylistPage`):
  play / play next / add to queue, song rows with buttons and right-click
  menu, missing songs dimmed and skipped. Empty state points to the
  playlists folder.
- **Creating:** done early (requested). A "+" button at the top right of the
  playlists tab (where the grid/list toggle sits on albums) and a
  "+ new playlist" tile at the end of the grid open a name popup (Figma
  notification style) that refuses taken names as you type, then open the new
  playlist. The empty state uses the Figma text (Desktop - 25).
- **Adding songs:** done. "add to playlist ›" submenu in every right-click
  menu (your playlists + "new playlist…"), a 4th row button and a header
  button on album and playlist pages (`library_add`). Songs already in the
  playlist ask first ("add anyway", or "add all" / "skip duplicates"); a pill
  confirms "added N songs to …".
- **List view:** the playlists tab has the grid/list toggle too (saved
  separately as `ui/playlistView`), the + sits next to it.
- **Still to do:** save queue as playlist; editing (rename, picture, delete,
  reorder, remove from playlist).

## Decisions
- **One `.m3u8` file per playlist** in the playlists folder
  (`<albums folder>/Playlists`). The files are the source of truth: other
  players can read them, and edits made elsewhere show up (the folder and files
  are watched). `.m3u` files are read too; an `.m3u` next to an `.m3u8` of the
  same name is ignored. Nothing about playlists is stored in the database.
- **Name = file name.** Names are unique ignoring case, so "Late Nights" and
  "late nights" can't both exist. `/ \ : * ? " < > |` and a leading dot are
  refused, so the folder can be synced to Windows.
- **Picture = same-name image** beside the file (`late nights.jpg`; jpg, jpeg,
  png or webp). Without one, a Spotify-like **mosaic** of the first four
  different album covers; with fewer than four, the first cover.
- **Paths are written relative** to the playlist file, so moving the music
  drive keeps playlists working. Absolute paths and `file://` URLs are read.
- **Missing songs are kept** and shown dimmed as missing, since a later scan
  may find them again. Songs outside the library are allowed and still play.
- **Duplicate songs are allowed, with a warning** (`countDuplicates`), and can
  be skipped when adding (`addTracks(…, skipDuplicates)`).
- **Deleting moves to the system trash** (playlist and its picture), never a
  permanent delete. Replaced pictures go to the trash too.
- No smart playlists.

## Back end API (`Playlists`)
`list` · `details(path)` · `checkName(name, ignorePath)` ·
`create(name, tracks, picture)` · `rename` · `setPicture` · `clearPicture` ·
`remove` · `countDuplicates` · `addTracks` · `removeAt` · `move` ·
`pathForName`; signals `listChanged`, `renamed`, `added(name, count)`.

## To do (screens)
1. Playlists tab: grid of playlists (picture or mosaic, name under it) with a
   "+ new playlist" tile; empty state.
2. Playlist page in the album-page style: play / play next / add to queue,
   rename, change or remove picture, delete; rows with drag-to-reorder and
   "remove from playlist"; missing songs dimmed.
3. "add to playlist ›" in every right-click menu, plus a 4th row button and an
   album-header button (`library_add` icon); duplicate warning popup.
4. "save" in the queue panel (save queue as playlist).
5. "added N songs to …" pill.

Placeholder icons for these are in `ui/assets/icons/` (Material Symbols,
recolored `#E7E0E8`) but **not registered in CMakeLists.txt**, so they aren't
built into the app yet: `library_add`, `playlist_remove`, `edit`,
`add_photo_alternate`, `delete`, `drag_indicator`, `add`. Register them when
the screens land.
