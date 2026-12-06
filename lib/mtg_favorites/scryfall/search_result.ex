defmodule MtgFavorites.Scryfall.SearchResult do
  @moduledoc "One page of search results."

  defstruct cards: [], total_cards: 0, has_more: false

  @type t :: %__MODULE__{
          cards: [MtgFavorites.Scryfall.Card.t()],
          total_cards: non_neg_integer(),
          has_more: boolean()
        }
end
