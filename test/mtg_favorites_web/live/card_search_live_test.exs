defmodule MtgFavoritesWeb.CardSearchLiveTest do
  use MtgFavoritesWeb.ConnCase, async: false

  alias MtgFavorites.Favorites

  # The search runs in a separate process, so the stubs must be shared.
  setup {Req.Test, :set_req_test_to_shared}

  test "searching and adding a card creates a row in the database", %{conn: conn} do
    Req.Test.stub(MtgFavorites.Scryfall, &Req.Test.json(&1, search_json([card_json()])))

    {:ok, view, _html} = live(conn, ~p"/")

    view |> form("#search-form", %{q: "bolt"}) |> render_submit()
    assert_patch(view, ~p"/?#{[q: "bolt"]}")
    assert render_async(view, 1_000) =~ "Lightning Bolt"

    view |> element("button", "Add to favorites") |> render_click()

    assert [%{name: "Lightning Bolt"}] = Favorites.list_favorites()
    assert has_element?(view, "button", "Remove from favorites")
  end

  test "shows a message when nothing matches", %{conn: conn} do
    Req.Test.stub(MtgFavorites.Scryfall, fn conn ->
      conn |> Plug.Conn.put_status(404) |> Req.Test.json(%{"object" => "error"})
    end)

    {:ok, view, _html} = live(conn, ~p"/?#{[q: "zzzz"]}")

    assert render_async(view, 1_000) =~ "No cards match"
  end
end
