# FOOTBALL DYNASTY

Football Dynasty is a Windows PC football career game combining club management with a matchday simulation layer.

## Project

- Engine: Godot 4.4.1
- Target: Windows 10/11, x86_64
- Renderer: Compatibility
- Resolution: 1600 x 900
- Interface language: Italian

## Current playable foundation

- Career setup with five European top-flight leagues and 2026/27 club identities generated from current-season open data when the build-time import succeeds (96 top-flight clubs in the source snapshot)
- Club colours, budgets, stadium labels and generated original badge placeholders
- Squad generation with attributes, potential, morale, fitness, sharpness and player values
- Current-season attested squad names, broad positions, nationalities and shirt numbers from OpenFootballBase-Data when available; missing squads/slots use generated depth players
- Optional attributed player portraits where the upstream source records a reusable licence and author
- League calendar, standings, matchweeks and season rollover
- Live minute-by-minute manager match simulation with goal scorers, events, score and player statistics
- Controllable 3D match mode with a procedural stadium, 22 low-poly players, ball, goals, pitch, camera, crowd, sprint, pass, shot and player switching
- 3D match score is registered in the user's league table at full time
- Domestic knockout cup and three simulated continental knockout competitions
- Tactical choices (formation, mentality and style)
- Transfer shortlist with offers, counter-offers, world-wide club pool, budgets and wages
- Player contract renewal negotiations, wage-budget checks and contract expiry notices
- Youth academy with six generated prospects, potential ratings and first-team promotions
- Seasonal ageing, retirement checks, player development and new-generation replacements
- Training focus, inbox and local career save
- Automated QA and Windows build through GitHub Actions

## Run from the editor

1. Install Godot 4.4.1.
2. Open the project.godot file.
3. Run the main scene.

## Build

Push to main or run Actions -> Windows Desktop Build. The workflow imports the project, runs gameplay QA, exports a Windows executable and uploads the FOOTBALL-DYNASTY-Windows artifact.

## Club crests and portraits

The database uses real club names and brand colours. The default crests are original in-game placeholders. The seed roster includes selected real-player names, while the rest of each 22-player squad is generated. This is not yet a verified complete 2026/27 roster database.

Optional local crests and portraits can be added under user_assets. Only add image files that you have the right to use and redistribute. Private personal use does not automatically grant rights to publish third-party logos, photographs or game assets in a public repository.

## Development roadmap

Next stages: richer 3D match presentation, player animation and control, tactical AI, full current squad datasets, player portraits, lower divisions, domestic cups, continental competitions, scouting, contracts, youth academy, sponsors and deeper board objectives.
