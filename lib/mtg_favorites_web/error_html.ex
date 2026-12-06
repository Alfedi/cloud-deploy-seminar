defmodule MtgFavoritesWeb.ErrorHTML do
  @moduledoc "Plain-text error pages, such as \"Not Found\"."

  use MtgFavoritesWeb, :html

  def render(template, _assigns) do
    Phoenix.Controller.status_message_from_template(template)
  end
end
