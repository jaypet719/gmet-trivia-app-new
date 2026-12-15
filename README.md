# Springs Studio Christmas Trivia (Home of the Yetis)

## What's on the site

| Page | Address | What it is |
|---|---|---|
| Sign in | `/login.html` | Host PIN gate. Every page except `/play.html` sends you here first |
| **Home** | `/` | Tiles for all three games |
| Trivia: big screen | `/leaderboard.html` | Projector: QR code to join, live scores |
| Trivia: host | `/host.html` | Your controls (PIN-protected) |
| Trivia: players | `/play.html` | What the QR code opens on phones |
| **Taboo** | `/taboo/` | Big-screen round timer and scores. `/taboo/host.html` is the host window with the clue list (`/taboo/rules.html` for the rules) |
| **Raffle** | `/raffle/` | Slot-machine name picker. Type or paste the names in with 📝 Names; they're saved in that browser |

**Host PIN gate:** every page except the trivia player page (`/play.html`) asks for the Host PIN first. It's the same PIN as Host controls, checked by Supabase, and the browser stays signed in for 12 hours. **🔒 Lock this browser** at the bottom of the home page signs out. To add the gate to a new page, put `<script src="gate.js"></script>` (or `../gate.js` in a subfolder) first inside `<head>`.

All pages share the Yeti art in `site/img/` and the falling snow in `site/snow.js`.

## Taboo: host window and clues

1. On the laptop that runs the projector, open **Taboo** and click **🎛 Host controls**. The host window opens separately.
2. Drag the big-screen Taboo window onto the projector, and keep the host window on the laptop screen. The projector must be set to **extend** the display, not mirror it, or everyone will see the clues.
3. Click the big screen once so it can play sound. A **Click here once to turn on sound** button reminds you.
4. In the host window, name the round and click **Start round**. Each round gets exactly 12 clues, grouped as 4 easy, 4 medium and 4 hard.
5. Tick **✓** when the team guesses a clue: **easy +1, medium +2, hard +3** points, added on the big screen straight away. Tick **✋ Nope** beside a clue if the clue-giver breaks a rule: the buzzer sounds and that clue is out, with no points. Tap either mark again to undo a mistake.
6. When every clue is marked, the round ends: a **clean sweep** celebration if all 12 were guessed, or a regular round-over if any were Noped. Otherwise the round ends when time runs out. (The big screen's own Pass and Nope buttons still work, for running Taboo without the host window.)

Clues don't repeat until all 90 have been used, and **↻ Reshuffle all clues** starts over. Edit the list in `site/taboo/clues.js`.
Both windows must be in the **same browser** on the same laptop.

## Questions: Christmas movie trivia

The game ships with 15 Christmas movie questions that get harder as you go: **1–5 easy, 6 medium, 7–11 hard, 12–15 very hard**.
To load them into an existing Supabase project, paste `supabase/christmas-movie-questions.sql` into **SQL Editor → New query → Run**.
It replaces the current questions, and it only runs while the game is in the lobby or finished.
You can still tweak any question afterwards with **✏️ Edit questions** on the host page.

> **Raffle names** are stored only in the browser you enter them in (not on GitHub or Supabase). Enter them on the laptop you'll run the raffle from.


Same game, same look, same host-led flow. The Google Sheet backend is replaced by a real database (Supabase), and the site is hosted on Cloudflare Pages.

**What's better**
- **Instant.** Phones get each new question or reveal pushed to them over a live connection the moment you click. Nothing polls Google every few seconds anymore. In testing, a question reached the phones in under a quarter of a second.
- **No traffic jams.** Apps Script handled about 30 requests at once. Supabase is a real database: a test with 75 players answering at the same moment finished in about a second, with nothing dropped.
- **Answers are safe.** Correct answers stay in the database until you reveal them. Each player gets one answer per question, enforced by the database.
- **Everything runs from the host page**: edit questions, change the PIN, reset the game. No spreadsheet needed.

```
supabase/setup.sql   ← paste into Supabase once
site/                ← upload this folder to Cloudflare Pages
  index.html         ← home page with all three games
  play.html          ← trivia player page (phones; this is what the QR code opens)
  host.html          ← host controls (PIN-protected)
  leaderboard.html   ← big screen with the "Scan to play" QR code
  config.js          ← your Supabase URL and public key go here
  api.js, styles.css, img/
```

## One-time setup (about 10 minutes)

### 1. Supabase: create the database
1. In Supabase, create a new project, or use an existing one. Any name and region close to you are fine. The free plan is plenty.
2. Open **SQL Editor → New query**. Paste in the whole of `supabase/setup.sql` and click **Run**. It should say *Success*.
   - Running it again later is safe. It keeps your questions, players and PIN.
3. Open **Project Settings → API Keys** (or the **Connect** button) and copy two things:
   - the **Project URL** (`https://xxxx.supabase.co`)
   - the **Publishable key** (`sb_publishable_…`), or on older projects the **anon public** key.
   ⚠️ Never use the *secret* / *service_role* key in the site.

### 2. Put the keys in the site
Open `site/config.js` and paste the two values into `SUPABASE_URL` and `SUPABASE_KEY`. Save.

### 3. Cloudflare: publish the site

**From GitHub (recommended now that this is a repo):** see **Publishing** at the bottom.

**Or by hand:**
1. In the Cloudflare dashboard, go to **Workers & Pages → Create → Pages → Upload assets** (Drag and drop your files).
2. Name the project, for example `gmet-trivia`. Your address will be `https://gmet-trivia.pages.dev`.
3. Drag the **`site`** folder in and click **Deploy**.
4. To update later, open the project, click **Create deployment**, and drag the `site` folder in again. The address stays the same.

### 4. Check it
- Open `https://<your-site>.pages.dev/host.html`, enter PIN **1225**, then click **🔑 Change PIN** and pick something better. A word like `snowman42` works better than 4 digits.
- Click **✏️ Edit questions** to check the 12 questions or add your own.

## Running the game

| Screen | Address | Who |
|---|---|---|
| Projector | `/leaderboard.html` | Everyone: QR code to join, player count, "answers open/closed", live answer count, running scores |
| Phones | `/` (from the QR code) | Players |
| Your phone or laptop | `/host.html` | You |

1. **Lobby:** players scan the QR code and enter their names.
2. **▶ Start game** puts Question 1 on every phone.
3. Players pick an answer and tap **Lock in answer**. The host screen counts answers live.
4. **🔒 Close answers & reveal** shows each phone whether that player was right, and updates the leaderboard.
5. **Next: show Question 2 →**. Repeat. After the last question, **🏆 Finish game & show winner**.

On a laptop, the **space bar** or **→** key presses the main button, so a presentation clicker works too.

Extras: **↩ Re-open answers** (if you revealed too early), **End game now** (only revealed questions count), **🔄 Reset game** (clears players and answers, keeps questions; phones start over automatically).

## Rehearse, then reset
Do a practice round with a few phones, then press **🔄 Reset game** on the host page.

## Scoring
- 1 point per correct answer. Scores only change when you reveal.
- Ties go to whoever reached that score first.
- Late joiners can jump in on the current question.

## Good to know
- **Free plan limits:** Supabase's free plan allows 200 live connections and 100 live messages per second. Each host click sends one message to every connected screen, so about 90 players is a comfortable ceiling. Wait a second between clicks. Phones also double-check the game every 5 seconds, so a phone that misses an update catches up by itself. For a much bigger crowd, Supabase Pro raises the limits. A free project **pauses after a week with no activity**. If it's paused, click **Restore** in Supabase a few minutes before the event.
- **One phone each:** progress is tied to the phone's browser. A player who switches phones rejoins with a slightly different name.
- **Results** are in Supabase → **Table Editor** → `players` and `answers`. They stay until you reset.
- **Questions** live in the `trivia_private.questions` table. The host page's **✏️ Edit questions** is the easiest way to change them.

## Publishing (Cloudflare Pages from GitHub)

The website is the **`site`** folder. To publish it from GitHub:

1. Cloudflare dashboard → **Workers & Pages → Create → Pages → Connect to Git**, and pick this repo.
2. **Framework preset:** None. **Build command:** leave empty. **Build output directory:** `site`.
3. **Save and Deploy.** Every push to `main` then updates the live site.

> `site/config.js` holds the Supabase URL and **publishable** key. Those are meant to be public, so committing them is fine. Never commit the *secret* / *service_role* key.
