defmodule MtgFavorites.Scryfall.Card do
  @moduledoc """
  The parts of a Scryfall card object that this app uses.

  Multi-face cards (transform, modal double-faced, split and so on) keep some
  fields only inside `card_faces`, so those are used as a fallback.
  """

  defstruct [
    :id,
    :oracle_id,
    :name,
    :mana_cost,
    :type_line,
    :oracle_text,
    :set_code,
    :set_name,
    :collector_number,
    :rarity,
    :image_url,
    :scryfall_uri
  ]

  @type t :: %__MODULE__{}

  @doc "Builds a card from a decoded Scryfall JSON object."
  @spec from_json(map()) :: t()
  def from_json(%{"id" => id, "name" => name} = json) do
    faces = json["card_faces"] || []
    front = List.first(faces) || %{}

    %__MODULE__{
      id: id,
      oracle_id: json["oracle_id"] || front["oracle_id"],
      name: name,
      mana_cost: json["mana_cost"] || join_faces(faces, "mana_cost", " // "),
      type_line: json["type_line"] || join_faces(faces, "type_line", " // "),
      oracle_text: json["oracle_text"] || join_faces(faces, "oracle_text", "\n//\n"),
      set_code: json["set"],
      set_name: json["set_name"],
      collector_number: json["collector_number"],
      rarity: json["rarity"],
      image_url:
        get_in(json, ["image_uris", "normal"]) || get_in(front, ["image_uris", "normal"]),
      scryfall_uri: json["scryfall_uri"]
    }
  end

  defp join_faces(faces, key, separator) do
    values =
      faces
      |> Enum.map(& &1[key])
      |> Enum.reject(&(&1 in [nil, ""]))

    if values == [], do: nil, else: Enum.join(values, separator)
  end
end
