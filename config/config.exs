import Config

config :mtg_favorites,
  ecto_repos: [MtgFavorites.Repo]

config :mtg_favorites, MtgFavorites.Scryfall,
  base_url: "https://api.scryfall.com",
  # Scryfall requires a User-Agent that identifies your application.
  user_agent: "MtgFavorites/0.1",
  # /cards/search allows 2 requests per second.
  min_interval_ms: 500,
  # How long to back off after an HTTP 429.
  penalty_ms: 30_000,
  # Scryfall asks clients to cache responses for at least 24 hours.
  cache_ttl_ms: 24 * 60 * 60 * 1000,
  req_options: []

config :mtg_favorites, MtgFavoritesWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [formats: [html: MtgFavoritesWeb.ErrorHTML], layout: false],
  pubsub_server: MtgFavorites.PubSub,
  live_view: [signing_salt: "q7Vd2mXkPa"]

config :esbuild,
  version: "0.25.4",
  mtg_favorites: [
    args: ~w(js/app.js css/app.css --bundle --target=es2022 --outdir=../priv/static/assets),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => Path.expand("../deps", __DIR__)}
  ]

config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
