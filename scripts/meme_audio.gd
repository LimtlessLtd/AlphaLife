class_name MemeAudio

## "Use Real Audio Clips And Meme Songs" (.todo.md Fresh Ideas) - the song/
## clip names the user compiled, wired into a distribution/shuffle/
## attribution system.
##
## IMPORTANT SCOPE LIMIT: this does NOT ship actual audio playback. Every
## title below is a specific commercially/community-owned track by a named
## artist - legally sourcing and licensing 27 songs plus ~50 sound clips is
## outside what this pass could responsibly do (no tool here can download
## copyrighted audio, and bundling it without a license would be a real
## problem even if one could). What IS real and wired up: every level gets
## a deterministic, evenly-distributed song assignment, endless mode
## shuffles periodically, and hud.gd shows a small attribution label
## bottom-right - all driven by this data. The actual sound the player
## hears is still `music.gd`'s existing procedural synthesis, unchanged.
## Once licensed audio files exist (e.g. dropped into assets/audio/ as
## .ogg), song_for_level()/random_song() are ready to feed real
## AudioStreamPlayers instead of just label text - see music.gd's
## play_gameplay() for where that would plug in.

const SONGS := [
	"OIIA OIIA (Spinning Cat) - Extended Mix - W&W",
	"u i i a e (UIIAE) - Montana Kek, Matanix",
	"UIIAE - Gerardo Peña",
	"UIIAE - Radio Mix - Nando Rodrigu3z",
	"oiiaoiia - Remastered Version - Creatune",
	"OIA OIA - CHASHKAKEFIRA",
	"NYAN CAT PHONK - RXDXVIL",
	"OIA Cat - Remix - LxPandaBeatz",
	"OIIA OIIA CAT MEME HARDSTYLE - Hardstyle Killer, Tiktok Remixer, Slowed & Sped up Radio",
	"Nyan Cat - JJD",
	"After Dark - OIIAOIIA Cat Version - Crawling Gnome",
	"Happy Happy Happy Cat - John Michael Hopkins",
	"Lagu Kucing Uiiaioiiiai Cat - Paman Douglas",
	"spinning cat (oiia oiia) - Raphael Neko",
	"OIIAOIIA - F CIRCLE",
	"OIIAOIIA Pluggnb - Gwenn",
	"Oiiaoiia - moori",
	"OIA OIA - CHASHKAKEFIRA",
	"Oiiaoiia - SCHILLYTEKK",
	"Oiiaoiia Cat - Christmas Version - Ichiro Yamazaki",
	"OIA Cat - Remix - LxPandaBeatz",
	"spinning cat - big bussy",
	"Oiiaoiia Cat - Ichiro Yamazaki",
	"Skibidi Dop Yes Yes Yes Phonk - Skibidi Toilet",
	"Capybaratower - The Viral Guy",
	"METAL PIPE FALLING - Cldr",
	"Polish Cow - Trap Remix 2020 - Scorpixter",
]

## Short stings, split success/fail per the design note ("womp womp" on
## losing, "bruh" on hitting an obstacle, etc.) - same scope limit as SONGS
## above, data only, not wired to actual playback anywhere yet.
const SUCCESS_CLIPS := [
	"Legitness", "Okay", "Goat Scream", "Wowwww", "Sheesh", "Got em",
	"Oh My God - Ninja", "Heavenly Music", "Just Do It", "Noice",
	"Yeheah Boi", "Mario Kart Start", "Easy",
]
const FAIL_CLIPS := [
	"Metal Pipe Falling", "Womp Womp", "Oof", "Windows Error Sound", "Bruh",
	"FBI Open Up", "Dramatic Fart", "Dinosaur Man Scream", "GTA 5 Wasted",
	"No No No No", "Famous Movie Scream", "No God Please No", "Alert",
	"Wet Fart", "Burp", "Are You Serious?", "Mission Failed We'll get em next time",
	"Fatality", "Crowd Laughing",
]
## Neither clearly a win nor a loss reaction - not currently surfaced
## anywhere, kept for whoever wires real playback later to place by feel.
const NEUTRAL_CLIPS := [
	"Wait a minute, who are you?", "Taco Bell", "A few moments later",
	"Dial Up Internet", "Distorted Windows Startup", "We'll Be Right Back",
	"Ohhhhhhh", "Dramatic Sound", "Hello There", "My Name a Jeff",
	"Why are you running?",
]

## Deterministic, evenly-distributed per level - same level always gets the
## same song (simple index-into-list, wrapping if there are more levels
## than songs or vice versa), rather than a random pick that could hand two
## different players two different "the level's song" experiences.
static func song_for_level(level_index: int) -> String:
	return SONGS[(maxi(level_index, 1) - 1) % SONGS.size()]

## Endless mode (.todo.md - "shuffled on random when on Endless mode").
static func random_song() -> String:
	return SONGS[randi() % SONGS.size()]
