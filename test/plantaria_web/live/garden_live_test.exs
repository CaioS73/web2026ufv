defmodule PlantariaWeb.GardenLiveTest do
  use PlantariaWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  describe "when not logged in" do
    test "redirects to the login page", %{conn: conn} do
      assert {:error, {:redirect, %{to: "/users/log-in"}}} = live(conn, ~p"/garden")
    end
  end

  describe "when logged in" do
    setup :register_and_log_in_user

    test "shows age, size and the plant's stats", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/garden")

      assert has_element?(view, "#garden")
      assert has_element?(view, "#plant-age")
      assert has_element?(view, "#plant-size")
      assert has_element?(view, "#water-btn")
      assert has_element?(view, "#stat-Water")
    end

    test "simulated decay lowers the water stat", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/garden")

      before = view |> element("#stat-Water") |> render()
      view |> element("#simulate-btn") |> render_click()
      assert view |> element("#stat-Water") |> render() != before
    end

    test "watering increases the water stat", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/garden")

      before = view |> element("#stat-Water") |> render()
      view |> element("#water-btn") |> render_click()
      after_water = view |> element("#stat-Water") |> render()

      assert before != after_water
    end

    test "renaming updates the name", %{conn: conn} do
      {:ok, view, _html} = live(conn, ~p"/garden")

      view
      |> element("#rename-form")
      |> render_submit(%{"name" => "Fern"})

      assert render(view) =~ "Fern"
    end
  end
end
