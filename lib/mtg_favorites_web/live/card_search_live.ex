defmodule MtgFavoritesWeb.CardSearchLive do
  @moduledoc """
  Search page. The query and page number live in the URL (`/?q=bolt&page=2`),
  so searches can be bookmarked and the back button works.
  """

  use MtgFavoritesWeb, :live_view

  import MtgFavoritesWeb.CardComponents

  alias MtgFavorites.Favorites
  alias MtgFavorites.Scryfall

  require Logger

  # Scryfall rejects longer queries.
  @max_query_length 1000

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Search")}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    socket =
      socket
      |> assign(query: parse_query(params["q"]), page: parse_page(params["page"]))
      |> assign(cards: [], total_cards: 0, has_more: false, favorite_ids: MapSet.new())
      |> assign(error: nil, loading: false)
      |> start_search()

    {:noreply, socket}
  end

  @impl true
  def handle_event("search", %{"q" => query}, socket) do
    {:noreply, push_patch(socket, to: search_path(parse_query(query), 1))}
  end

  def handle_event("add_favorite", %{"id" => id}, socket) do
    # Only the id comes from the browser. The card data is the copy that the
    # server received from Scryfall.
    case Enum.find(socket.assigns.cards, &(&1.id == id)) do
      nil -> {:noreply, socket}
      card -> {:noreply, add_favorite(socket, card)}
    end
  end

  def handle_event("remove_favorite", %{"id" => id}, socket) do
    Favorites.remove_favorite(id)

    {:noreply,
     socket
     |> refresh_favorite_ids()
     |> put_flash(:info, "Removed from favorites.")}
  end

  @impl true
  def handle_async(
        :search,
        {:ok, {query, page, result}},
        %{assigns: %{query: query, page: page}} = socket
      ) do
    {:noreply, show_result(socket, result)}
  end

  # A reply for a search the user has already navigated away from.
  def handle_async(:search, {:ok, _stale}, socket), do: {:noreply, socket}

  def handle_async(:search, {:exit, reason}, socket) do
    Logger.error("Card search crashed: #{inspect(reason)}")

    {:noreply,
     assign(socket, loading: false, error: "Something went wrong while searching. Try again.")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <h1>Find a card</h1>

      <form id="search-form" class="search" phx-submit="search">
        <input
          type="search"
          id="search-q"
          name="q"
          value={@query}
          maxlength="1000"
          autocomplete="off"
          placeholder="Card name, e.g. Lightning Bolt"
          aria-label="Card name or Scryfall search"
        />
        <button type="submit">Search</button>
      </form>

      <p :if={@query == ""} class="status">
        Search by name, or use
        <a href="https://scryfall.com/docs/syntax" target="_blank" rel="noopener noreferrer">
          Scryfall syntax
        </a>
        such as <code>t:dragon c:r</code>.
      </p>
      <p :if={@loading} class="status" role="status">Searching Scryfall…</p>
      <p :if={@error} class="status error" role="alert">{@error}</p>
      <p :if={@query != "" and not @loading and is_nil(@error) and @cards == []} class="status">
        No cards match “{@query}”.
      </p>
      <p :if={@cards != []} class="status">Cards found: {@total_cards}</p>

      <div class="grid">
        <.card_tile :for={card <- @cards} id={"card-#{card.id}"} card={card}>
          <button
            :if={not MapSet.member?(@favorite_ids, card.id)}
            type="button"
            phx-click="add_favorite"
            phx-value-id={card.id}
            phx-disable-with="Saving…"
          >
            ☆ Add to favorites
          </button>
          <button
            :if={MapSet.member?(@favorite_ids, card.id)}
            type="button"
            class="secondary"
            phx-click="remove_favorite"
            phx-value-id={card.id}
          >
            ★ Remove from favorites
          </button>
        </.card_tile>
      </div>

      <nav :if={@page > 1 or @has_more} class="pagination" aria-label="Result pages">
        <.link :if={@page > 1} patch={search_path(@query, @page - 1)}>← Previous</.link>
        <span>Page {@page}</span>
        <.link :if={@has_more} patch={search_path(@query, @page + 1)}>Next →</.link>
      </nav>
    </Layouts.app>
    """
  end

  defp start_search(%{assigns: %{query: ""}} = socket), do: socket

  defp start_search(socket) do
    socket = assign(socket, loading: true)

    # Skip the API call during the first, static render.
    if connected?(socket) do
      %{query: query, page: page} = socket.assigns
      start_async(socket, :search, fn -> {query, page, Scryfall.search(query, page)} end)
    else
      socket
    end
  end

  defp show_result(socket, {:ok, result}) do
    socket
    |> assign(
      loading: false,
      cards: result.cards,
      total_cards: result.total_cards,
      has_more: result.has_more
    )
    |> refresh_favorite_ids()
  end

  defp show_result(socket, {:error, reason}) do
    assign(socket, loading: false, error: error_message(reason))
  end

  defp add_favorite(socket, card) do
    socket =
      case Favorites.add_favorite(card) do
        {:ok, _favorite} ->
          put_flash(socket, :info, "#{card.name} added to favorites.")

        {:error, _changeset} ->
          put_flash(socket, :error, "Could not add #{card.name}. It may already be a favorite.")
      end

    refresh_favorite_ids(socket)
  end

  defp refresh_favorite_ids(socket) do
    ids = Enum.map(socket.assigns.cards, & &1.id)
    assign(socket, favorite_ids: Favorites.favorite_ids(ids))
  end

  defp error_message(:rate_limited),
    do: "Scryfall is limiting requests. Wait 30 seconds and try again."

  defp error_message({:api_error, _status, details}) when is_binary(details), do: details
  defp error_message(_reason), do: "Could not reach Scryfall. Try again in a moment."

  defp parse_query(query) when is_binary(query) do
    query |> String.trim() |> String.slice(0, @max_query_length)
  end

  defp parse_query(_query), do: ""

  defp parse_page(page) when is_binary(page) do
    case Integer.parse(page) do
      {number, ""} when number > 0 -> number
      _ -> 1
    end
  end

  defp parse_page(_page), do: 1

  defp search_path("", _page), do: ~p"/"
  defp search_path(query, 1), do: ~p"/?#{[q: query]}"
  defp search_path(query, page), do: ~p"/?#{[q: query, page: page]}"
end
