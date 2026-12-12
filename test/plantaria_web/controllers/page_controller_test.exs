defmodule PlantariaWeb.PageControllerTest do
  use PlantariaWeb.ConnCase

  test "GET / shows the landing page", %{conn: conn} do
    conn = get(conn, ~p"/")
    html = html_response(conn, 200)
    assert html =~ "Plantaria"
    assert html =~ "Plant your seed"
  end
end
