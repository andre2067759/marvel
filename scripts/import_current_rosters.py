#!/usr/bin/env python3
"""Build a compact 2026/27 club and squad database from OpenFootballBase.

The upstream data is distributed under CC BY-SA 4.0. This script keeps its
attribution metadata and only downloads player images where both author and
licence are recorded as reusable.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import datetime as dt
from html import unescape
import hashlib
import json
import re
import tarfile
import tempfile
import urllib.request
import unicodedata
from pathlib import Path
from urllib.parse import quote, unquote, urlparse

DATA_RELEASE = "data-1.38.0"
DATA_SEASON = "2026/27"
DATA_LICENSE = "CC BY-SA 4.0"
UPSTREAM = "https://github.com/florentfougeres/OpenFootballBase-Data"
LEAGUES = {
    "ENG-PL": "ENG",
    "ENG-CH": "ENG2",
    "ITA-SA": "ITA",
    "ITA-SB": "ITA2",
    "ESP-LL": "ESP",
    "ESP-SD": "ESP2",
    "DEU-BL": "GER",
    "DEU-B2": "GER2",
    "FRA-L1": "FRA",
    "FRA-L2": "FRA2",
}

# The aliases preserve the IDs used by the game for its well-known clubs.
ALIASES = {
    "inter": ["inter", "inter milan", "internazionale", "fc internazionale milano"],
    "milan": ["milan", "ac milan"],
    "juventus": ["juventus", "juventus fc", "juventus football club"],
    "napoli": ["napoli", "ssc napoli", "societa sportiva calcio napoli"],
    "roma": ["roma", "as roma", "a s roma"],
    "lazio": ["lazio", "ss lazio"],
    "atalanta": ["atalanta", "atalanta bc"],
    "bologna": ["bologna", "bologna fc 1909"],
    "fiorentina": ["fiorentina", "acf fiorentina"],
    "torino": ["torino", "torino fc"],
    "udinese": ["udinese", "udinese calcio"],
    "genoa": ["genoa", "genoa cfc"],
    "parma": ["parma", "parma calcio 1913"],
    "cagliari": ["cagliari", "cagliari calcio"],
    "sassuolo": ["sassuolo", "us sassuolo calcio"],
    "como": ["como", "como 1907"],
    "lecce": ["lecce", "us lecce"],
    "verona": ["verona", "hellas verona", "hellas verona fc"],
    "monza": ["monza", "ac monza"],
    "empoli": ["empoli", "empoli fc"],
    "mancity": ["manchester city", "manchester city fc"],
    "arsenal": ["arsenal", "arsenal fc"],
    "liverpool": ["liverpool", "liverpool fc"],
    "manutd": ["manchester united", "manchester united fc"],
    "chelsea": ["chelsea", "chelsea fc"],
    "tottenham": ["tottenham", "tottenham hotspur", "tottenham hotspur fc"],
    "newcastle": ["newcastle united", "newcastle united fc"],
    "astonvilla": ["aston villa", "aston villa fc"],
    "brighton": ["brighton", "brighton and hove albion", "brighton & hove albion"],
    "westham": ["west ham", "west ham united"],
    "everton": ["everton", "everton fc"],
    "nottingham": ["nottingham forest"],
    "crystalpalace": ["crystal palace", "crystal palace fc"],
    "fulham": ["fulham", "fulham fc"],
    "brentford": ["brentford", "brentford fc"],
    "bournemouth": ["bournemouth", "afc bournemouth"],
    "wolves": ["wolves", "wolverhampton", "wolverhampton wanderers"],
    "leeds": ["leeds", "leeds united"],
    "burnley": ["burnley", "burnley fc"],
    "southampton": ["southampton", "southampton fc"],
    "realmadrid": ["real madrid", "real madrid cf"],
    "barcelona": ["barcelona", "fc barcelona"],
    "atletico": ["atletico madrid", "club atletico de madrid", "atlético de madrid"],
    "athletic": ["athletic club", "athletic bilbao"],
    "sociedad": ["real sociedad", "real sociedad de futbol"],
    "villarreal": ["villarreal", "villarreal cf"],
    "betis": ["real betis", "real betis balompie"],
    "sevilla": ["sevilla", "sevilla fc"],
    "valencia": ["valencia", "valencia cf"],
    "girona": ["girona", "girona fc"],
    "celta": ["celta", "rc celta de vigo", "celta vigo"],
    "osasuna": ["osasuna", "ca osasuna"],
    "mallorca": ["mallorca", "rcd mallorca"],
    "getafe": ["getafe", "getafe cf"],
    "espanyol": ["espanyol", "rcd espanyol"],
    "alaves": ["alaves", "deportivo alaves"],
    "rayo": ["rayo", "rayo vallecano"],
    "laspalmas": ["las palmas", "ud las palmas"],
    "leganes": ["leganes", "cd leganes"],
    "valladolid": ["valladolid", "real valladolid"],
    "bayern": ["bayern", "bayern munich", "fc bayern munchen"],
    "dortmund": ["borussia dortmund", "dortmund"],
    "leverkusen": ["bayer leverkusen", "bayer 04 leverkusen"],
    "leipzig": ["rb leipzig", "leipzig"],
    "frankfurt": ["eintracht frankfurt", "frankfurt"],
    "stuttgart": ["stuttgart", "vfb stuttgart"],
    "freiburg": ["freiburg", "sc freiburg"],
    "wolfsburg": ["wolfsburg", "vfl wolfsburg"],
    "hoffenheim": ["hoffenheim", "tsg hoffenheim"],
    "gladbach": ["borussia monchengladbach", "borussia mönchengladbach", "gladbach"],
    "mainz": ["mainz", "mainz 05", "1 fsv mainz 05"],
    "augsburg": ["augsburg", "fc augsburg"],
    "unionberlin": ["union berlin", "1 fc union berlin"],
    "werder": ["werder bremen", "werder", "sv werder bremen"],
    "koln": ["koln", "cologne", "1 fc koln", "1 fc köln"],
    "hamburg": ["hamburg", "hamburger sv"],
    "schalke": ["schalke", "schalke 04"],
    "heidenheim": ["heidenheim", "1 fc heidenheim"],
    "psg": ["paris saint germain", "paris saint-germain", "psg"],
    "marseille": ["marseille", "olympique de marseille"],
    "monaco": ["monaco", "as monaco"],
    "lille": ["lille", "lille osc", "losc lille"],
    "lyon": ["lyon", "olympique lyonnais"],
    "nice": ["nice", "ogc nice"],
    "rennes": ["rennes", "stade rennais"],
    "lens": ["lens", "rc lens"],
    "strasbourg": ["strasbourg", "rc strasbourg alsace"],
    "nantes": ["nantes", "fc nantes"],
    "toulouse": ["toulouse", "toulouse fc"],
    "montpellier": ["montpellier", "montpellier hsc"],
    "reims": ["reims", "stade de reims"],
    "auxerre": ["auxerre", "aj auxerre"],
    "lorient": ["lorient", "fc lorient"],
    "angers": ["angers", "angers sco"],
    "lehavre": ["le havre", "le havre ac"],
    "metz": ["metz", "fc metz"],
}

def normalize(value: str) -> str:
    value = unicodedata.normalize("NFKD", value.casefold())
    value = "".join(ch for ch in value if not unicodedata.combining(ch))
    value = value.replace("&", " and ")
    value = re.sub(r"[^a-z0-9]+", "", value)
    return value

ALIAS_LOOKUP: dict[str, str] = {}
for club_id, aliases in ALIASES.items():
    for alias in aliases:
        ALIAS_LOOKUP[normalize(alias)] = club_id

def slug(value: str) -> str:
    value = value.casefold()
    value = re.sub(r"[^a-z0-9]+", "_", value).strip("_")
    return value or "unknown_club"

def find_member(tf: tarfile.TarFile, table: str, pattern: str) -> tarfile.TarInfo:
    candidates = []
    for member in tf.getmembers():
        name = member.name.replace("\\", "/")
        if f"/{table}/" in f"/{name}" and re.search(pattern, Path(name).name):
            candidates.append(member)
    if not candidates:
        raise RuntimeError(f"Dataset archive is missing {table}/{pattern}")
    # Release contains one file per season for seasonal tables and one current
    # snapshot for reference tables; newest matching entry is sufficient.
    return sorted(candidates, key=lambda x: x.name)[-1]

def extract_member(tf: tarfile.TarFile, member: tarfile.TarInfo, folder: Path) -> Path:
    source = tf.extractfile(member)
    if source is None:
        raise RuntimeError(f"Unable to read archive member {member.name}")
    destination = folder / Path(member.name).name
    with destination.open("wb") as target:
        target.write(source.read())
    return destination

def safe_image_name(key: str) -> str:
    return hashlib.sha1(key.encode("utf-8")).hexdigest()[:20]

def download_image(item: dict, output_dir: Path) -> dict | None:
    url = str(item.get("photo_url") or "").strip()
    licence = str(item.get("photo_license") or "").strip()
    author = str(item.get("photo_author") or "").strip()
    page = str(item.get("photo_page") or "").strip()
    if not url or not licence or not author or not page:
        return None
    if not (licence.casefold().startswith("cc") or "public domain" in licence.casefold()):
        return None
    suffix = Path(urlparse(url).path).suffix.lower()
    if suffix not in {".jpg", ".jpeg", ".png", ".webp"}:
        suffix = ".jpg"
    file_name = safe_image_name(str(item.get("player_qid") or item.get("player") or url)) + suffix
    destination = output_dir / file_name
    try:
        request = urllib.request.Request(url, headers={"User-Agent": "FootballDynasty/0.1 (game data attribution included)"})
        with urllib.request.urlopen(request, timeout=12) as response:
            payload = response.read(2_500_000)
        if not payload:
            return None
        destination.write_bytes(payload)
        return {
            "key": str(item.get("player_qid") or item.get("name") or url),
            "portrait_path": "res://user_assets/portraits/" + file_name,
            "author": author,
            "license": licence,
            "source_page": page,
        }
    except Exception as exc:
        print(f"[assets] Skipped portrait {item.get('player')}: {exc}")
        return None

def commons_file_title(url: str) -> str:
    parts = [unquote(x) for x in urlparse(url).path.split("/") if x]
    if "thumb" in parts:
        index = parts.index("thumb")
        if len(parts) > index + 3:
            return parts[index + 3]
    return parts[-1] if parts else ""

def download_logo(item: dict, output_dir: Path) -> dict | None:
    url = str(item.get("logo_commons_url") or "").strip()
    club_id = str(item.get("id") or "")
    title = commons_file_title(url)
    if not url or not club_id or not title:
        return None
    try:
        api_url = (
            "https://commons.wikimedia.org/w/api.php?action=query&format=json"
            "&prop=imageinfo&iiprop=extmetadata&titles=" + quote("File:" + title)
        )
        api_request = urllib.request.Request(
            api_url,
            headers={"User-Agent": "FootballDynasty/0.1 (open data attribution included)"}
        )
        with urllib.request.urlopen(api_request, timeout=12) as response:
            metadata = json.loads(response.read().decode("utf-8"))
        pages = metadata.get("query", {}).get("pages", {})
        info = next(
            (page.get("imageinfo", [{}])[0].get("extmetadata", {}) for page in pages.values() if page.get("imageinfo")),
            {}
        )
        licence = str(info.get("LicenseShortName", {}).get("value", "")).strip()
        author_html = str(info.get("Artist", {}).get("value", "")).strip()
        author = unescape(re.sub(r"<[^>]+>", "", author_html)).strip()
        if not (licence.casefold().startswith("cc") or "public domain" in licence.casefold()):
            return None
        if not author:
            return None
        suffix = Path(urlparse(url).path).suffix.lower()
        if suffix not in {".png", ".jpg", ".jpeg", ".webp", ".svg"}:
            suffix = Path(title).suffix.lower()
        if suffix not in {".png", ".jpg", ".jpeg", ".webp", ".svg"}:
            return None
        file_name = club_id + suffix
        request = urllib.request.Request(
            url,
            headers={"User-Agent": "FootballDynasty/0.1 (open data attribution included)"}
        )
        with urllib.request.urlopen(request, timeout=12) as response:
            payload = response.read(3_000_000)
        if not payload:
            return None
        (output_dir / file_name).write_bytes(payload)
        return {
            "id": club_id,
            "crest_path": "res://user_assets/crests/" + file_name,
            "author": author,
            "license": licence,
            "source_page": "https://commons.wikimedia.org/wiki/File:" + quote(title.replace(" ", "_")),
        }
    except Exception as exc:
        print(f"[assets] Skipped crest {club_id}: {exc}")
        return None

def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--archive", required=True, type=Path)
    parser.add_argument("--output", default=Path("data/generated/current_rosters.json"), type=Path)
    parser.add_argument("--force", action="store_true")
    args = parser.parse_args()
    output_path = args.output
    if output_path.exists() and not args.force:
        print(f"[data] Cached database found: {output_path}")
        return
    if not args.archive.is_file():
        raise FileNotFoundError(args.archive)

    output_path.parent.mkdir(parents=True, exist_ok=True)
    portraits_dir = Path("user_assets/portraits")
    portraits_dir.mkdir(parents=True, exist_ok=True)
    crests_dir = Path("user_assets/crests")
    crests_dir.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(prefix="football-dynasty-") as temp_name:
        temp_dir = Path(temp_name)
        with tarfile.open(args.archive, "r:gz") as tf:
            squad_member = find_member(tf, "squad", r"^2026-27\.[^.]+\.parquet$")
            club_season_member = find_member(tf, "club_season", r"^2026-27\.[^.]+\.parquet$")
            club_member = find_member(tf, "club", r"^club\.[^.]+\.parquet$")
            birth_member = find_member(tf, "birth", r"^birth\.[^.]+\.parquet$")
            profile_member = find_member(tf, "player_profile", r"^player_profile\.[^.]+\.parquet$")
            squad_file = extract_member(tf, squad_member, temp_dir)
            club_season_file = extract_member(tf, club_season_member, temp_dir)
            club_file = extract_member(tf, club_member, temp_dir)
            birth_file = extract_member(tf, birth_member, temp_dir)
            profile_file = extract_member(tf, profile_member, temp_dir)

        import duckdb  # installed by the GitHub Actions workflow

        def sql_path(path: Path) -> str:
            return str(path.resolve()).replace("\\", "/").replace("'", "''")

        con = duckdb.connect(database=":memory:")
        club_columns = {str(row[0]) for row in con.execute(
            f"DESCRIBE SELECT * FROM read_parquet('{sql_path(club_file)}')"
        ).fetchall()}
        logo_column = next(
            (name for name in ["logo_commons_url", "logo_url", "logo_commons", "crest_url"] if name in club_columns),
            ""
        )
        logo_select = f"COALESCE(c.{logo_column}, '')" if logo_column else "''"
        clubs_query = f"""
            SELECT DISTINCT
                cs.competition,
                cs.club,
                COALESCE(NULLIF(c.name_local, ''), NULLIF(c.name_en, ''), cs.club) AS display_name,
                COALESCE(c.city, '') AS city,
                COALESCE(c.stadium, '') AS stadium,
                COALESCE(c.colors_hex, '') AS colors_hex,
                {logo_select} AS logo_commons_url
            FROM read_parquet('{sql_path(club_season_file)}') AS cs
            LEFT JOIN read_parquet('{sql_path(club_file)}') AS c
                ON c.wikipedia_title = cs.club
            WHERE cs.season = '{DATA_SEASON}'
              AND cs.competition IN ({','.join(repr(x) for x in LEAGUES.keys())})
            ORDER BY cs.competition, display_name
        """
        club_rows = con.execute(clubs_query).fetchall()
        if not club_rows:
            raise RuntimeError("No 2026/27 club records found in OpenFootballBase.")

        roster_query = f"""
            SELECT
                s.competition, s.club, s.player, COALESCE(s.position, '') AS position,
                COALESCE(s.nationality, '') AS nationality,
                COALESCE(s.shirt_number, 0) AS shirt_number,
                COALESCE(s.player_qid, '') AS player_qid,
                COALESCE(b.birth_date, '') AS birth_date,
                COALESCE(b.precision, 0) AS birth_precision,
                COALESCE(p.photo_url, '') AS photo_url,
                COALESCE(p.photo_license, '') AS photo_license,
                COALESCE(p.photo_author, '') AS photo_author,
                COALESCE(p.photo_page, '') AS photo_page
            FROM read_parquet('{sql_path(squad_file)}') AS s
            LEFT JOIN read_parquet('{sql_path(birth_file)}') AS b
                ON b.player_qid = s.player_qid
            LEFT JOIN read_parquet('{sql_path(profile_file)}') AS p
                ON p.player_qid = s.player_qid
            WHERE s.season = '{DATA_SEASON}'
              AND s.competition IN ({','.join(repr(x) for x in LEAGUES.keys())})
              AND s.confidence = 'attested'
            ORDER BY s.competition, s.club, shirt_number, s.player
        """
        rows = con.execute(roster_query).fetchall()
        con.close()

    clubs_by_id: dict[str, dict] = {}
    external_to_id: dict[tuple[str, str], str] = {}
    logo_tasks: list[dict] = []
    for competition, club_title, display_name, city, stadium, colors_hex, logo_commons_url in club_rows:
        league_id = LEAGUES[str(competition)]
        title = str(club_title)
        display = str(display_name)
        matched_id = ALIAS_LOOKUP.get(normalize(title)) or ALIAS_LOOKUP.get(normalize(display))
        club_id = matched_id or slug(title)
        colours = [x.strip() for x in str(colors_hex or "").split("|") if x.strip().startswith("#")]
        primary = colours[0] if colours else "#285A8E"
        secondary = colours[1] if len(colours) > 1 else "#FFFFFF"
        short = (matched_id[:3].upper() if matched_id else slug(display)[:3].upper())
        rating_defaults = {
            "inter":89,"milan":86,"juventus":87,"napoli":85,"roma":83,"lazio":81,"atalanta":82,
            "bologna":79,"fiorentina":78,"torino":76,"udinese":73,"genoa":73,"parma":72,"cagliari":70,
            "sassuolo":71,"como":74,"lecce":69,"verona":69,"monza":70,"empoli":67,
            "mancity":91,"arsenal":89,"liverpool":89,"manutd":86,"chelsea":84,"tottenham":82,
            "newcastle":83,"astonvilla":82,"brighton":79,"westham":78,"everton":76,"nottingham":77,
            "crystalpalace":76,"fulham":75,"brentford":75,"bournemouth":74,"wolves":74,"leeds":73,
            "burnley":70,"southampton":70,
            "realmadrid":92,"barcelona":90,"atletico":87,"athletic":82,"sociedad":81,"villarreal":81,
            "betis":80,"sevilla":80,"valencia":78,"girona":77,"celta":75,"osasuna":75,"mallorca":74,
            "getafe":73,"espanyol":73,"alaves":72,"rayo":73,"laspalmas":71,"leganes":69,"valladolid":70,
            "bayern":92,"dortmund":86,"leverkusen":87,"leipzig":84,"frankfurt":81,"stuttgart":82,
            "freiburg":78,"wolfsburg":77,"hoffenheim":76,"gladbach":77,"mainz":74,"augsburg":73,
            "unionberlin":74,"werder":75,"koln":72,"hamburg":73,"schalke":71,"heidenheim":70,
            "psg":91,"marseille":83,"monaco":82,"lille":81,"lyon":80,"nice":78,"rennes":79,
            "lens":79,"strasbourg":76,"nantes":74,"toulouse":74,"montpellier":73,"reims":74,
            "auxerre":71,"lorient":72,"angers":70,"lehavre":70,"metz":69
        }
        rating = rating_defaults.get(club_id, 70)
        clubs_by_id[club_id] = {
            "id": club_id, "league_id": league_id, "name": display, "short": short,
            "city": str(city or ""), "rating": rating, "primary": primary, "secondary": secondary,
            "budget": max(5_000_000, (rating - 55) * 950_000),
            "stadium": str(stadium or (str(city) + " Arena")),
            "logo_path": ""
        }
        if str(logo_commons_url or "").strip():
            logo_tasks.append({"id": club_id, "logo_commons_url": str(logo_commons_url)})
        external_to_id[(str(competition), title)] = club_id

    rosters: dict[str, list[dict]] = {club_id: [] for club_id in clubs_by_id}
    image_tasks: list[dict] = []
    for row in rows:
        competition, club_title, player, position, nationality, shirt_number, player_qid, birth_date, birth_precision, photo_url, photo_license, photo_author, photo_page = row
        club_id = external_to_id.get((str(competition), str(club_title)))
        if not club_id:
            continue
        age = None
        if birth_date and int(birth_precision or 0) == 11:
            try:
                born = dt.date.fromisoformat(str(birth_date))
                season_start = dt.date(2026, 7, 1)
                age = season_start.year - born.year - ((season_start.month, season_start.day) < (born.month, born.day))
            except ValueError:
                age = None
        item = {
            "name": str(player),
            "position": str(position or ""),
            "nationality": str(nationality or ""),
            "shirt_number": int(shirt_number or 0),
            "player_qid": str(player_qid or ""),
            "age": age,
            "photo_url": str(photo_url or ""),
            "photo_license": str(photo_license or ""),
            "photo_author": str(photo_author or ""),
            "photo_page": str(photo_page or ""),
        }
        rosters[club_id].append(item)
        if item["photo_url"] and item["photo_license"] and item["photo_author"] and item["photo_page"]:
            image_tasks.append(item)

    # Keep squad lists manageable and deterministic; the game fills missing positions
    # with generated depth players when an upstream page has a short or missing squad.
    for club_id, players in rosters.items():
        players.sort(key=lambda p: (p["shirt_number"] == 0, p["shirt_number"], p["name"]))
        rosters[club_id] = players[:30]

    logo_credits: list[dict] = []
    if logo_tasks:
        with concurrent.futures.ThreadPoolExecutor(max_workers=6) as executor:
            for result in executor.map(lambda item: download_logo(item, crests_dir), logo_tasks):
                if result:
                    logo_credits.append(result)
                    clubs_by_id[result["id"]]["logo_path"] = result["crest_path"]

    image_credits: list[dict] = []
    if image_tasks:
        with concurrent.futures.ThreadPoolExecutor(max_workers=8) as executor:
            for result in executor.map(lambda item: download_image(item, portraits_dir), image_tasks):
                if result:
                    image_credits.append(result)

    portraits_by_key = {}
    for credit in image_credits:
        portraits_by_key[credit["key"]] = credit
    for roster in rosters.values():
        for player in roster:
            key = player["player_qid"] or player["name"]
            credit = portraits_by_key.get(key)
            player["portrait_path"] = credit["portrait_path"] if credit else ""

    total_players = sum(len(x) for x in rosters.values())
    if not clubs_by_id or total_players == 0:
        raise RuntimeError("OpenFootballBase roster conversion produced no players.")

    payload = {
        "source": "OpenFootballBase-Data",
        "release": DATA_RELEASE,
        "as_of": "2026-12-01",
        "season": DATA_SEASON,
        "data_license": DATA_LICENSE,
        "source_url": UPSTREAM,
        "release_url": UPSTREAM + "/releases/tag/" + DATA_RELEASE,
        "clubs": list(clubs_by_id.values()),
        "rosters": rosters,
    }
    output_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    crest_credit_file = crests_dir / "ATTRIBUTION.txt"
    crest_credit_lines = [
        "Club crest attributions for FOOTBALL DYNASTY.",
        "Only Commons files whose metadata identified a Creative Commons or public-domain licence and an author are bundled.",
        ""
    ]
    for item in logo_credits:
        crest_credit_lines.append(
            f"{item['crest_path']} — {item['author']} — {item['license']} — {item['source_page']}"
        )
    crest_credit_file.write_text("\n".join(crest_credit_lines) + "\n", encoding="utf-8")
    credit_file = portraits_dir / "ATTRIBUTION.txt"
    credit_lines = [
        "Player portrait attributions for FOOTBALL DYNASTY.",
        "Each listed image is included only when the source database records a reusable licence and author.",
        ""
    ]
    for item in image_credits:
        credit_lines.append(
            f"{item['portrait_path']} — {item['author']} — {item['license']} — {item['source_page']}"
        )
    credit_file.write_text("\n".join(credit_lines) + "\n", encoding="utf-8")
    print(f"[data] Built {len(clubs_by_id)} current clubs and {total_players} attested squad entries.")
    print(f"[data] Downloaded {len(logo_credits)} attributed, reusable club crests.")
    print(f"[data] Downloaded {len(image_credits)} attributed, reusable player portraits.")
    print(f"[data] Wrote {output_path}")

if __name__ == "__main__":
    main()
