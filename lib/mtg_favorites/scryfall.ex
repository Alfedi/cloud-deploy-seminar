defmodule MtgFavorites.Scryfall do
  @moduledoc """
  Client for the Scryfall REST API (https://scryfall.com/docs/api).

  It follows Scryfall's usage rules: it identifies itself with a User-Agent,
  spaces out requests, backs off after an HTTP 429 and caches results.
  """

  alias MtgFavorites.Scryfall.{Cache, Card, RateLimiter, SearchResult}

  @type error ::
          :rate_limited
          | {:api_error, pos_integer(), String.t() | nil}
          | {:transport_error, Exception.t()}

  @doc """
  Searches cards. `query` accepts a card name or Scryfall's search syntax,
  such as `t:dragon c:r`. Each page holds up to 175 cards.
  """
  @spec search(String.t(), pos_integer()) :: {:ok, SearchResult.t()} | {:error, error()}
  def search(query, page \\ 1) when is_binary(query) and is_integer(page) and page > 0 do
    case String.trim(query) do
      "" -> {:ok, %SearchResult{}}
      query -> cached({:search, query, page}, fn -> fetch_search(query, page) end)
    end
  end

  defp cached(key, fun) do
    case Cache.fetch(key) do
      {:ok, value} ->
        {:ok, value}

      :error ->
        with {:ok, value} <- fun.() do
          Cache.put(key, value, config()[:cache_ttl_ms])
          {:ok, value}
        end
    end
  end

  defp fetch_search(query, page) do
    case request("/cards/search", q: query, page: page) do
      {:ok, %{status: 200, body: %{"data" => data} = body}} ->
        {:ok,
         %SearchResult{
           cards: Enum.map(data, &Card.from_json/1),
           total_cards: body["total_cards"] || length(data),
           has_more: body["has_more"] == true
         }}

      # Scryfall answers 404 when no card matches the query.
      {:ok, %{status: 404}} ->
        {:ok, %SearchResult{}}

      {:ok, %{status: 429}} ->
        RateLimiter.block(config()[:penalty_ms])
        {:error, :rate_limited}

      {:ok, %{status: status, body: body}} ->
        {:error, {:api_error, status, error_details(body)}}

      {:error, :rate_limited} ->
        {:error, :rate_limited}

      {:error, exception} ->
        {:error, {:transport_error, exception}}
    end
  end

  defp request(path, params) do
    config = config()

    with :ok <- RateLimiter.throttle(config[:min_interval_ms]) do
      [
        base_url: config[:base_url],
        url: path,
        params: params,
        headers: [
          {"user-agent", config[:user_agent]},
          {"accept", "application/json;q=0.9,*/*;q=0.8"}
        ],
        # No automatic retries: they would add load while we are rate limited.
        retry: false,
        receive_timeout: 10_000
      ]
      |> Keyword.merge(config[:req_options])
      |> Req.get()
    end
  end

  defp error_details(%{"details" => details}), do: details
  defp error_details(_body), do: nil

  defp config, do: Application.fetch_env!(:mtg_favorites, __MODULE__)
end
