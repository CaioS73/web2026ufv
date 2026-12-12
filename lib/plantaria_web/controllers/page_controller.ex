defmodule PlantariaWeb.PageController do
  use PlantariaWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
