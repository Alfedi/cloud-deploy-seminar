import Config

config :mtg_favorites, MtgFavorites.Repo,
  username: System.get_env("POSTGRES_USER", "postgres"),
  password: System.get_env("POSTGRES_PASSWORD", "postgres"),
  hostname: System.get_env("POSTGRES_HOST", "localhost"),
  port: String.to_integer(System.get_env("POSTGRES_PORT", "5432")),
  database: "mtg_favorites_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

config :mtg_favorites, MtgFavoritesWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "ccsJnovXsJy4c6WCjszZdSkwbICLe8gY9BEZaYQW0vTAtOqFrktZ7o/Emsj2odmF",
  server: false

# Tests never call the real API: requests are answered by Req.Test stubs.
config :mtg_favorites, MtgFavorites.Scryfall,
  min_interval_ms: 0,
  penalty_ms: 0,
  cache_ttl_ms: 0,
  req_options: [plug: {Req.Test, MtgFavorites.Scryfall}]

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  enable_expensive_runtime_checks: true
