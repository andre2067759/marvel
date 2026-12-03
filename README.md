# FOOTBALL DYNASTY 27

Football Dynasty 27 is a Windows PC football game designed as a hybrid of deep club management and a controllable 3D matchday experience.

The interface has been rebuilt around a modern premium-football presentation: a cinematic career hub, a squad collection with player cards, a tactical pitch, a staged pre-match presentation and a live 3D match centre. Its visual identity is original and inspired by the clarity and pacing of current football games; it does not reuse EA Sports FC logos, screens or proprietary artwork.

## Project

- Engine: Godot 4.4.1
- Target: Windows 10/11, x86_64
- Renderer: Compatibility
- Resolution: 1600 x 900
- Interface language: Italian

## Playable foundation

- Career setup across ten European divisions: Serie A, Serie B, Premier League, Championship, LaLiga, LaLiga 2, Bundesliga, 2. Bundesliga, Ligue 1 and Ligue 2.
- 2026/27 club identities, city, colours, stadium information and budgets imported from OpenFootballBase-Data when the build-time import succeeds.
- Real player names, positions, nationalities and shirt numbers where the 2026/27 source provides them; generated players fill missing roster slots so every club has a playable squad.
- Parallel simulation of the paired first and second division, with automatic promotion and relegation at the end of the season.
- League calendars, live standings, matchweeks, season rollover and cross-division competition tables.
- Live minute-by-minute manager match simulation with scorers, assists, shot quality, saves, set pieces, fouls, bookings and dismissals.
- Full matchday bench: up to five substitutions across three stoppage windows, with substitutions reflected in the playing XI and player appearance records.
- Live tactical changes during matches: formation, mentality and playing style immediately affect the simulation.
- Progressive player fatigue, match form and post-match ratings; season appearances, goals, assists and average ratings are tracked per player.
- Mid-match career saving and restoration, including the active score, match minute, events, line-up, substitutions and tactical instructions.
- Dedicated team statistics and records screen with scorers, assists, average match ratings, appearances, league goal difference and recent results archive.
- Transfer-market scouting watchlist: save up to 24 targets, filter by position, search player/club/nationality, sort by rating, potential, asking price or age, and restore the shortlist with the career save.
- Weekly squad training programmes and persistent individual player development plans for pace, finishing, playmaking, dribbling, defending, physical attributes and goalkeeping.
- Attribute progression and gradual overall growth are influenced by player age, potential headroom and training-centre level; choosing a programme no longer grants instant repeatable stat boosts.
- Controllable 3D match mode with procedural stadium, crowd, pitch, goals, ball, low-poly footballers, player switching, sprinting, passing and shooting.
- Procedural running cycles, individual player appearance variation and club-colour kits in the 3D match view.
- 3D match results are recorded in the career's official league table at full time.
- Domestic knockout cup and simulated UEFA Champions League, Europa League and Conference League.
- Tactical choices for formation, mentality and style; the tactical pitch supports drag-and-swap between starting players and saves the revised XI.
- Transfer market with scouting shortlist, bids, counter-offers, budgets and wages.
- Contract renewals, wage-budget checks, contract expiry notices and player development.
- Youth academy with generated prospects, potential ratings and first-team promotions.
- Seasonal ageing, retirement checks, development and new-generation replacements.
- Training focus, club finances, facility upgrades, board confidence, objectives, inbox and local career saves.
- Automated gameplay QA and Windows build through GitHub Actions.

## Current game presentation

- Modern horizontal career navigation with live club, wage and budget information.
- Cinematic stadium dashboard with upcoming match, league table and club news.
- Player collection cards with overall rating, position, attributes, fitness, potential and direct squad actions.
- Interactive formation board with drag-and-swap lineup editing.
- Transfer cards with player portrait, asking price, negotiations, wage, role, contract and bonuses.
- Pre-match presentation with both clubs, tactical scouting report, starting XI and explicit kickoff confirmation.
- Upgraded 3D stadium with roof, lighting, crowd, LED advertising boards and animated match events.

## Run from the editor

1. Install Godot 4.4.1.
2. Open project.godot.
3. Run the main scene.

For the packaged Windows version, extract the complete ZIP and keep `FOOTBALL_DYNASTY.exe` and `FOOTBALL_DYNASTY.pck` together in the same folder. Launch the EXE; do not move or rename either file separately.

The game is designed for keyboard and mouse. In the 3D match, use WASD or arrow keys to move, SHIFT to sprint, SPACE to shoot, E to pass, TAB to switch the controlled player, and R to reset the ball.

## Build

Push to main or run Actions -> Windows Desktop Build. The workflow imports the 2026/27 football data, imports the Godot project, runs gameplay QA, exports a Windows executable and uploads the FOOTBALL-DYNASTY-Windows artifact.

## Club crests and player portraits

The database uses real club names and colours. The build downloads badge images and player portraits only when their source records a reusable licence and required attribution. Otherwise, Football Dynasty uses original in-game badge and portrait artwork. Missing player slots are filled with generated players rather than silently presenting an incomplete squad as verified real data.

Optional local crests and portraits can be added under user_assets. Only add images you have the right to use. Personal use does not automatically grant the right to publish third-party logos, photographs or game assets in a public repository.

## Data attribution and limitations

The optional 2026/27 import is based on OpenFootballBase-Data release data-1.38.0. Squad coverage varies by club and season; where the source has gaps, the game records the gap and generates fictional depth players. Overall ratings and detailed player attributes are gameplay values, not official EA or Football Manager ratings.

This is an independent fan-made project. It is not affiliated with EA Sports, Sports Interactive, UEFA, FIFA, national leagues or the clubs.
