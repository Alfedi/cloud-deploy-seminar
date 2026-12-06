import Config

config :mtg_favorites, MtgFavorites.Repo,
  username: System.get_env("POSTGRES_USER", "postgres"),
  password: System.get_env("POSTGRES_PASSWORD", "postgres"),
  hostname: System.get_env("POSTGRES_HOST", "localhost"),
  port: String.to_integer(System.get_env("POSTGRES_PORT", "5432")),
  database: "mtg_favorites_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :mtg_favorites, MtgFavoritesWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: String.to_integer(System.get_env("PORT", "4000"))],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  # Development only. Production reads SECRET_KEY_BASE in runtime.exs.
  secret_key_base: "jD3X1Tg9SNZzMM8vEyYC/fsOPcsu5xM7I1QQAiQ1zDCs7yo9eistdvuxVItUSHrN",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:mtg_favorites, ~w(--sourcemap=inline --watch)]}
  ]

config :mtg_favorites, MtgFavoritesWeb.Endpoint,
  live_reload: [
    patterns: [
      ~r"priv/static/.*(js|css|png|jpeg|jpg|gif|svg)$",
      ~r"lib/mtg_favorites_web/.*(ex|heex)$"
    ]
  ]

config :logger, :default_formatter, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  enable_expensive_runtime_checks: true
