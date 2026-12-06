defmodule MtgFavoritesWeb.Layouts do
  use MtgFavoritesWeb, :html

  embed_templates "layouts/*"

  attr :flash, :map, required: true
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <header class="topbar">
      <.link navigate={~p"/"} class="brand">MTG Favorites</.link>
      <nav>
        <.link navigate={~p"/"}>Search</.link>
        <.link navigate={~p"/favorites"}>Favorites</.link>
      </nav>
    </header>

    <main class="container">
      {render_slot(@inner_block)}
    </main>

    <p
      :if={message = Phoenix.Flash.get(@flash, :info)}
      class="flash info"
      role="status"
      phx-click="lv:clear-flash"
      phx-value-key="info"
    >
      {message}
    </p>
    <p
      :if={message = Phoenix.Flash.get(@flash, :error)}
      class="flash error"
      role="alert"
      phx-click="lv:clear-flash"
      phx-value-key="error"
    >
      {message}
    </p>

    <footer>
      Card data and images from <a href="https://scryfall.com">Scryfall</a>.
      Not affiliated with Scryfall or Wizards of the Coast.
    </footer>
    """
  end
end
