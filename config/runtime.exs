import Config

if System.get_env("PHX_SERVER") do
  config :mtg_favorites, MtgFavoritesWeb.Endpoint, server: true
end

# Everything secret in production is read from the environment when the release
# starts, so none of it is stored in the code or in the Docker image.
if config_env() == :prod do
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise "SECRET_KEY_BASE is missing. Generate one with: openssl rand -hex 64"

  # Use DATABASE_URL if it is set. Otherwise use the separate variables, as
  # docker-compose does: they accept any characters in the password.
  database_config =
    case System.get_env("DATABASE_URL") do
      url when url in [nil, ""] ->
        [
          username: System.fetch_env!("POSTGRES_USER"),
          password: System.fetch_env!("POSTGRES_PASSWORD"),
          database: System.fetch_env!("POSTGRES_DB"),
          hostname: System.get_env("POSTGRES_HOST", "localhost"),
          port: String.to_integer(System.get_env("POSTGRES_PORT", "5432"))
        ]

      url ->
        [url: url]
    end

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  # Azure Database for PostgreSQL only accepts TLS connections. POSTGRES_SSL=true
  # encrypts the connection but does not check the server's certificate, which
  # is acceptable for a database reachable only inside a private network.
  maybe_ssl =
    if System.get_env("POSTGRES_SSL") in ~w(true 1),
      do: [ssl: [verify: :verify_none]],
      else: []

  config :mtg_favorites,
         MtgFavorites.Repo,
         database_config ++
           maybe_ssl ++
           [
             pool_size: String.to_integer(System.get_env("POOL_SIZE", "10")),
             socket_options: maybe_ipv6
           ]

  config :mtg_favorites, MtgFavoritesWeb.Endpoint,
    url: [
      host: System.get_env("PHX_HOST", "example.com"),
      port: String.to_integer(System.get_env("PHX_URL_PORT", "443")),
      scheme: System.get_env("PHX_SCHEME", "https")
    ],
    http: [ip: {0, 0, 0, 0}, port: String.to_integer(System.get_env("PORT", "4000"))],
    secret_key_base: secret_key_base
end
