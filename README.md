# North Pole Draw

An original Godot Secret Santa game for 2–60 players. Enter one unique name per line, then pass a single device around. Each player opens the animated present, sees their match, and can share a personalized PNG before hiding the result. Everyone gives and receives one gift, and nobody draws themselves.

The roster and matches live in the running game. Refreshing the page clears the draw. The PNG can be shared through the device’s share sheet when file sharing is available, or downloaded otherwise.

## Play locally

Open `project.godot` with Godot 4.5.1 and press F6 from `main.tscn`, or press F5 to run the project. The native version saves the PNG to a location you choose.

To build the browser version, install the matching Godot export templates and run `./scripts/build-web.sh`. Set `GODOT_BIN` if your executable has a different name. Serve `dist/` over localhost or HTTPS. The Web export uses Godot’s single-threaded Compatibility renderer and works with normal static hosting.

## Publish on GitHub Pages

Push the project to a GitHub repository with a `main` branch. In repository **Settings → Pages**, set **Source** to **GitHub Actions**. Run **Publish game to GitHub Pages** under **Actions** or push another commit to `main`. The workflow exports the Web game and reports the Pages URL.
