The header comments now show up in the docs, and I've added a GitHub Actions workflow that publishes them to GitHub Pages. Both doc builds run with no warnings: the CMake `docs` target, and running `doxygen` directly the way the workflow does. The workflow itself hasn't run yet, since nothing is pushed.

**Showing it on GitHub:** GitHub won't render Doxygen HTML in the repo view, so you host it on GitHub Pages instead:
1. Commit and push to `master`.
2. One-time setup: on the repo page go to **Settings → Pages → Source: "GitHub Actions"**.
3. The `docs` workflow then runs Doxygen on every push to `master` and deploys the result. The site will be at **https://anesth3siaaa.github.io/musica-mp3/**. Your repo is public, so Pages is free.
4. Optional: in the repo's About panel (the gear icon), set that URL as the website so it appears at the top of the repo.

**What changed:**
- **`docs/Doxyfile`** (new): all the Doxygen settings now live here. CI can't use the CMake target, because configuring needs Qt ≥ 6.5 and FFmpeg, and GitHub's Ubuntu runners only have Qt 6.4. So the workflow runs `doxygen` on this file directly, and the CMake `docs` target includes it and writes into `build/`.
- **`.github/workflows/docs.yml`** (new): builds the docs with Graphviz installed, so the published site gets class diagrams even though your machine doesn't.
- **Headers:** the comments in `app/`, `audio/` and `library/` are now `///` (or `///<` after a member), so they appear on the class pages. Three comments that label a group of members stay `//`, so they don't get attached to just one member.
- **`CLAUDE.md`:** added the `///` rule as a convention. **`docs/index.md`:** added a note about the Pages workflow.

Nothing is committed yet. Your staged `TODO.md` change is still there as it was.
