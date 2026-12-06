import Config

config :mtg_favorites, MtgFavoritesWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json"

config :logger, level: :info
