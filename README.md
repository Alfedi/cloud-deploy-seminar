# MTG Favorites

A Phoenix LiveView app to search Magic: The Gathering cards on
[Scryfall](https://scryfall.com/docs/api) and save favorites to PostgreSQL.

> **Not yet compiled or run.** This project was written in an environment
> without Elixir or a Docker daemon. The code, tests and image build have not
> been executed. Treat any failure as a bug to fix.

## Secrets (`.env`)

Docker Compose reads its settings from a `.env` file, which is ignored by Git
and by the Docker build.

```sh
cp .env.example .env
openssl rand -hex 24      # paste as POSTGRES_PASSWORD
openssl rand -hex 64      # paste as SECRET_KEY_BASE
```

| Variable | Required | Default | Meaning |
|---|---|---|---|
| `POSTGRES_PASSWORD` | yes | | Database password |
| `SECRET_KEY_BASE` | yes | | Signs and encrypts cookies, 64+ characters |
| `POSTGRES_USER` | no | `postgres` | Database user |
| `POSTGRES_DB` | no | `mtg_favorites_prod` | Database of the containerised app |
| `POSTGRES_PORT` | no | `5432` | Database port on your machine |
| `APP_PORT` | no | `4000` | App port on your machine |
| `PHX_HOST` | no | `localhost` | Host name you type in the browser |

Environment variables are visible to anyone who can run `docker inspect` on
this machine. For a shared server, consider Docker secrets or your platform's
secret manager.

## Run everything in Docker

Needs only Docker with Compose.

```sh
docker compose up -d --build
docker compose logs -f app
```

Open <http://localhost:4000>. Migrations run automatically before the server
starts. Use the host name in `PHX_HOST`: with the default, `127.0.0.1` will not
work because the LiveView connection is rejected.

Both ports are published on `127.0.0.1` only. The containers serve plain HTTP,
so a public deployment also needs HTTPS and authentication.

### If you already ran the earlier `docker-compose.yml`

PostgreSQL applies `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POSTGRES_DB` only
when it first creates its data volume. An existing volume keeps the old
password (`postgres`) and has no `mtg_favorites_prod` database. To keep your
data (these commands assume the user is `postgres`):

```sh
docker compose up -d db
docker compose exec db psql -U postgres -c '\password postgres'   # type the value from .env
docker compose exec db createdb -U postgres mtg_favorites_prod
```

Favorites saved with `mix phx.server` stay in `mtg_favorites_dev`. The
containerised app has its own database.

## Local development

Needs Elixir 1.15 or newer with Erlang/OTP, and PostgreSQL.

```sh
set -a; . ./.env; set +a   # export the values from .env (bash or zsh)
docker compose up -d db    # database only; skip if PostgreSQL already runs
mix setup                  # fetch deps, create and migrate the database, build assets
mix phx.server
```

Mix does not read `.env` by itself, so repeat the first line in each new
terminal. Without it, development and test settings fall back to user
`postgres`, password `postgres`, host `localhost`, port `5432`.

Stop the containerised app first (`docker compose stop app`), since both use
port 4000.

## Tests

```sh
mix test
```

Tests need PostgreSQL. They do not call Scryfall: responses are stubbed.

## The release files

`Dockerfile`, `.dockerignore`, `rel/overlays/bin/` and
`lib/mtg_favorites/release.ex` follow the output of
`mix phx.gen.release --docker`, but were written by hand. To compare with the
real generator, commit your work, run the command, and review `git diff` before
accepting any overwrite. Keep these changes:

- `COPY mix.exs mix.lock* ./` and the `chmod +x` line in the `Dockerfile`
- the `.env` entries in `.dockerignore`

The Elixir, Erlang and Debian versions are pinned at the top of the
`Dockerfile`.

## How it works

| Page | Path | What it does |
|---|---|---|
| Search | `/` | Searches Scryfall and adds or removes favorites |
| Favorites | `/favorites` | Lists saved cards and removes them |

| File | Role |
|---|---|
| `lib/mtg_favorites/scryfall.ex` | API client for `GET /cards/search` |
| `lib/mtg_favorites/scryfall/card.ex` | Turns Scryfall JSON into a struct, including double-faced cards |
| `lib/mtg_favorites/scryfall/rate_limiter.ex` | Keeps requests 500 ms apart and backs off after HTTP 429 |
| `lib/mtg_favorites/scryfall/cache.ex` | Caches results in memory for 24 hours |
| `lib/mtg_favorites/favorites.ex` | Reads, inserts and deletes favorites |
| `lib/mtg_favorites_web/live/` | The two LiveView pages |

## The `favorites` table

Each "Add to favorites" click inserts one row.

| Column | Type | Notes |
|---|---|---|
| `id` | bigserial | primary key |
| `scryfall_id` | uuid | unique: one row per card printing |
| `oracle_id` | uuid | the same for all printings of a card |
| `name`, `mana_cost`, `type_line`, `oracle_text` | text | |
| `set_code`, `set_name`, `collector_number`, `rarity` | text | |
| `image_url`, `scryfall_uri` | text | links to Scryfall |
| `inserted_at`, `updated_at` | timestamp | UTC |

## Limitations

- **There are no user accounts.** Everyone who can open the app shares one
  favorites list. For per-user favorites, add authentication with
  `mix phx.gen.auth`, add a `user_id` column, and make the unique index
  `[:user_id, :scryfall_id]`.
- Do not expose it to the internet without authentication.
- Saved card data is a snapshot taken when you added the card. Prices are not
  stored.
- There is no `mix.lock` yet. `mix setup` creates it; commit it afterwards so
  that the Docker image uses the same versions.

## Using Scryfall data

Follow Scryfall's [API guidelines](https://scryfall.com/docs/api): do not
paywall the data, and do not crop or alter card images. Before publishing the
app, change `user_agent` in `config/config.exs` to your own app name.
