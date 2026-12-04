---
name: jev-spec
description: Author JEV browser-testing harness specs (the *.json / *.jsonc files that drive the Zig controller with Playwright MCP and a systemone decider). Contains the complete spec outline and authoring conventions so no repo docs are needed. Use whenever the user asks to write/add/create a spec or suite file, or wants something on a live web page verified or checked (alerts, settings, reservations, login flows) — even without the word "spec".
---

# JEV Spec Authoring

A spec is one JSON file that tells the controller which page to open, which
goals must become visible, and what the decider is allowed to touch.

This skill is the complete reference for the spec file format. Do not read
`README.md`, parser source, or other repo docs to write a spec — everything
needed is in here. The only external context worth reading is the sibling
spec and suite files in the target folder, to mirror their style and to
suggest `model` / `decider_url`.

Deliver the spec file and stop. Never run it: do not invoke the controller,
do not build the harness, do not start the app under test. Executing a run
belongs to the user alone.

Parser behavior matters before anything else:

- Missing or malformed required fields fail the run as "blocked" and the
  controller prints the error.
- Unknown or misspelled fields are silently ignored at every level. A typo
  like `deciderUrl` does not error — the run just lacks that setting. Same for
  action names: `"scroll"` parses fine but can never fire. Copy field and
  action names from the template instead of recalling them.
- Comments must occupy whole lines. A `//` comment after JSON content on the
  same line breaks parsing.

## Outline of a spec

```jsonc
{
  // editor schema — inert for the harness; points at the schema shipped
  // with the jev-spec skill (absolute path, see "Schema support")
  "$schema": "<skill-dir>/assets/spec.schema.json",
  // required — page to open; deep-link to the target route
  "url": "https://app.example.com/some/route",
  // required — hard stops for the whole run
  "budget": { "max_probes": 8, "max_minutes": 3 },
  // required — hosts the browser may visit (bare host, no port) and the
  // actions the decider may take; [] means observe-only (see allow below)
  "allow": { "domains": ["app.example.com"], "actions": [] },
  // required — systemone endpoint asked for every decision
  "decider_url": "https://aijev.banshay.net",
  // optional — model name sent to the decider; default "jev-latest"
  "model": "jev-latest",
  // optional — bearer token for the decider endpoint
  "api_key": "...",
  // optional — extra texts the decider may type/select (e.g. a reservation id)
  "fill_values": ["R-1042"],
  // required — checked in order; the run is done when all are met
  "goals": [
    {
      // one concrete sentence that can be judged from the screen alone
      "text": "'Payment configuration' is listed under Settings",
      // confidence at which the decider's verdict counts as MET; default 0.5
      "threshold": 0.7,
      // marks the login goal; default false (see "Login is a goal")
      "is_auth": false,
    },
  ],
  // optional — credentials, usable only by a goal marked "is_auth"
  "auth": { "username": "tester@example.com", "password": "hunter2" },
  // optional — suite only: names of specs that must never run concurrently
  "mutuallyExclusive": ["other-spec-name"],
  // optional — browser overrides; the values shown are the defaults
  "mcp": {
    "argv": ["npx", "-y", "@playwright/mcp@0.0.83"],
    "browser": "chromium",
    "headless": false,
    "profile_dir": "",
    "viewport": "1280x720",
    "insecure_origins": [],
  },
}
```

Keep a spec minimal: only allow the actions the task actually needs, only
budget what it plausibly needs, one goal where one goal suffices.

## Schema support

The JSON schemas ship inside this skill directory: `assets/spec.schema.json`
and `assets/suite.schema.json`. Never create or maintain a `schemas/` folder
inside the repo — that scatters duplicates outside the project and drifts
from the harness.

Every spec and suite file points at its schema through the `$schema`
property, written as the absolute path into the directory this skill was
loaded from, e.g. `<skill-dir>/assets/spec.schema.json` for a spec and
`<skill-dir>/assets/suite.schema.json` for a suite. The parser ignores
unknown fields, so the property is inert at runtime; in editors it provides
autocomplete, hover docs, and red squiggles on misspelled fields — the
safety net that the lenient parser lacks.

If a schema asset is missing, recreate it from the outline above:

- draft 2020-12, `additionalProperties: false` so typos surface as errors;
  list `$schema` itself in `properties` so it stays valid
- spec schema required: `url`, `budget`, `allow`, `decider_url`, `goals`
- suite schema: none of the fields required (it carries only defaults);
  allowed properties are the mergeable defaults (`url`, `model`,
  `decider_url`, `api_key`, `auth`, `allow`, `budget`, `fill_values`,
  `mcp`) plus `on_failure` with enum `continue` or `stop`
- `allow.actions`: array with enum of the seven actions; a goal requires
  `text`, with `threshold` 0-1 defaulting to 0.5 and `is_auth` boolean
- every property gets a one-line `description` — editors show it as hover
  documentation, so write it like the comments in the template above

## allow — the complete value list

`domains`: bare host names only, no scheme and no port, e.g.
`["app.example.com"]`. The browser refuses to visit any other origin.

`actions`: a list drawn from exactly these seven. Anything else (a typo, an
invented verb) parses fine but can never fire:

| action        | what the decider does with it            |
| ------------- | ---------------------------------------- |
| `click`       | clicks a visible element                 |
| `fill`        | types a value into a field               |
| `select`      | chooses an option in a dropdown          |
| `scroll_up`   | scrolls one page up (takes no target)    |
| `scroll_down` | scrolls one page down (takes no target)  |
| `reload`      | reloads the page (takes no target)       |
| `wait`        | pauses briefly, e.g. for content to load |

`[]` makes the spec observe-only: the page is read, never touched. A goal
marked `is_auth` gets `click` and `fill` implicitly, so login needs no
extra entries here.

## Creating a new spec — checklist

1. `model` — always confirm with the user. Offer `jev-latest` (the default)
   and `Clef-Flash-Q8_0` (the Clef-Flash pool selector); sibling specs and
   the suite file usually show what the folder already uses. If a live list
   is needed, `curl -sk <decider-base>/v1/models` — and take the `id`
   field, never the `name` display field: `"Clef-Flash"` is a name, its id
   is `Clef-Flash-Q8_0`. The per-GPU ids `clef-1` .. `clef-4` and `gufo`
   are llama-swap internals, not deciders for specs or suites — they must
   never appear in a file. `llm` routes to whatever happens to be loaded
   and makes runs irreproducible; avoid it.
2. `decider_url` — always ask the user for the endpoint base only, without
   any path (e.g. `https://aijev.banshay.net`). In the file it must be the
   base plus the `/v1/systemone` suffix; a bare base URL returns 404 on
   every probe and the run blocks with 0 probes.
3. `url` — deep-link straight to the page when the route is known; ask the
   user for the route when it is not. Flag any guess explicitly.
4. Goals — write what must be on screen for the run to count as met.
   Threshold convention: 0.7 for observe-only checks, 0.5 for interactive
   goals.

## Login is a goal

Logging in is not a scripted phase; it is an ordinary goal marked
`"is_auth": true`:

```jsonc
"goals": [
  {
    "text": "The user is logged in and 'Reservations' is visible on screen",
    "threshold": 0.7,
    "is_auth": true
  }
],
"auth": { "username": "tester@example.com", "password": "hunter2" }
```

What the flag changes while that goal runs:

- the decider may answer value questions with the tokens `{{username}}` /
  `{{password}}`; the real credentials are substituted only at execute time
  (traces show "resolved", never the secret)
- the token follows the targeted field — a fill on "Password" always types
  the password
- `click` and `fill` are implicitly allowed for this goal only
- if the goal ends unmet, all later goals are marked `auth-failed` and the
  run stops
- a warm session is usually met at the first probe without touching the
  credentials

The `auth` section carries credentials and nothing else. Plain text in the
spec is allowed; if you prefer secrets out of the file, `${VAR}` names are
resolved from the environment.

Note: until the harness change lands, the parser still requires
`logined_when` inside `auth` and the controller prepends its own login goal
from it; an `auth` block without it currently fails to parse.

## Suites

A folder holding exactly one `xxx.suite.json` (or `.jsonc`) plus its spec
files forms a suite; the specs are all sibling `*.json` / `*.jsonc` files.
The suite file carries shared defaults
(`url`, `model`, `decider_url`, `api_key`, `auth`, `allow`, `budget`,
`fill_values`, `mcp`) applied only where a spec omits the field — the spec's
own value always wins. Specs run concurrently unless they list each other in
`"mutuallyExclusive": ["other-spec-name"]`. When suggesting `model` or
`decider_url`, check the suite file first.
