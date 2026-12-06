defmodule MtgFavoritesWeb.CardComponents do
  @moduledoc "UI pieces shared by the search and favorites pages."

  use Phoenix.Component

  @doc """
  Shows one card. `card` can be a Scryfall card or a saved favorite, since both
  use the same field names. The inner block holds the action buttons.
  """
  attr :id, :string, required: true
  attr :card, :map, required: true
  slot :inner_block, required: true

  def card_tile(assigns) do
    ~H"""
    <article id={@id} class="card">
      <a href={@card.scryfall_uri} target="_blank" rel="noopener noreferrer">
        <%!-- Scryfall's image rules: never crop or distort card images. --%>
        <img
          :if={@card.image_url}
          src={@card.image_url}
          alt={@card.name}
          width="488"
          height="680"
          loading="lazy"
        />
        <span :if={!@card.image_url} class="no-image">No image available</span>
      </a>
      <h2>{@card.name}</h2>
      <p class="meta">{@card.type_line}</p>
      <p class="meta">{@card.set_name}, no. {@card.collector_number}</p>
      {render_slot(@inner_block)}
    </article>
    """
  end
end
