defmodule PlantariaWeb.GardenLive do
  @moduledoc """
  The garden: shows the signed-in user's plant and lets them care for it.

  This page is a LiveView, so it re-renders automatically whenever the `Plants`
  context broadcasts a change (the user's own actions, the 15-minute decay
  ticker, or another tab). It subscribes to the same PubSub topic that
  `PlantariaWeb.PlantChannel` serves.
  """

  use PlantariaWeb, :live_view

  alias Plantaria.Plants
  alias Plantaria.Plants.Stats

  # How often to refresh relative times in the UI (e.g. "last watered").
  @refresh_interval :timer.seconds(15)

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    {:ok, plant} = Plants.ensure_plant(scope.user.id)

    if connected?(socket) do
      Plants.subscribe(scope.user.id)
      Process.send_after(self(), :refresh, @refresh_interval)
    end

    {:ok,
     socket
     |> assign(:page_title, "Garden")
     |> assign_plant(plant)}
  end

  @impl true
  def handle_event("act", %{"action" => action}, socket) do
    action = String.to_existing_atom(action)

    case Plants.apply_action(socket.assigns.current_scope.user.id, action) do
      {:ok, plant} ->
        {:noreply, assign_plant(socket, plant, action)}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Could not take that action.")}
    end
  end

  def handle_event("rename", %{"name" => name}, socket) do
    case Plants.rename_plant(socket.assigns.plant, %{"name" => name}) do
      {:ok, plant} ->
        {:noreply, assign_plant(socket, plant)}

      {:error, _changeset} ->
        {:noreply, put_flash(socket, :error, "Name must be 1–40 characters.")}
    end
  end

  def handle_event("simulate", _params, socket) do
    case Plants.simulate_tick(socket.assigns.current_scope.user.id) do
      {:ok, plant} ->
        {:noreply, assign_plant(socket, plant)}

      {:error, _reason} ->
        {:noreply, put_flash(socket, :error, "Could not simulate decay.")}
    end
  end

  @impl true
  def handle_info({:plant, _event}, socket) do
    case Plants.get_plant(socket.assigns.current_scope.user.id) do
      {:ok, plant} -> {:noreply, assign_plant(socket, plant)}
      {:error, :not_found} -> {:noreply, socket}
    end
  end

  def handle_info(:refresh, socket) do
    Process.send_after(self(), :refresh, @refresh_interval)
    {:noreply, socket}
  end

  @impl true
  def render(assigns) do
    assigns =
      assigns
      |> assign(:health, Stats.health(Plants.Plant.stats(assigns.plant)))
      |> assign(:age, Stats.age(assigns.plant.inserted_at))

    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="garden" class="mx-auto max-w-xl px-4 py-8">
        <header class="mb-6">
          <h1 class="text-3xl font-bold tracking-tight" id="plant-name">{@plant.name}</h1>
          <div class="mt-3 flex flex-wrap gap-2 text-sm">
            <span class="rounded-full bg-base-200 px-3 py-1">
              Age: <span id="plant-age">{@age}</span>
            </span>
            <span class="rounded-full bg-base-200 px-3 py-1">
              Size: <span id="plant-size">{format_size(@plant.size)}</span>
            </span>
            <span class="rounded-full bg-base-200 px-3 py-1 capitalize">
              Stage: <span id="plant-stage">{@health.stage}</span>
            </span>
            <span class="rounded-full bg-base-200 px-3 py-1">
              Health: <span id="plant-health">{@health.score}</span>/100
            </span>
          </div>
        </header>

        <div
          id="plant"
          phx-hook=".Wilting"
          data-health={@health.score}
          class="mb-8 flex h-64 items-end justify-center overflow-hidden rounded-2xl border border-base-300 bg-gradient-to-b from-sky-100 via-emerald-50 to-amber-50 transition-colors duration-700"
        >
          <div id="plant-shape" class="mb-5 origin-bottom transition-transform duration-700">
            <.plant_illustration stage={@health.stage} />
          </div>
        </div>

        <div class="mb-8 grid grid-cols-3 gap-3">
          <.stat label="Water" value={@plant.water} bar="bg-sky-500" />
          <.stat label="Nutrients" value={@plant.nutrients} bar="bg-amber-500" />
          <.stat label="Sun" value={@plant.light} bar="bg-yellow-400" />
        </div>

        <div class="grid grid-cols-3 gap-3">
          <button
            id="water-btn"
            phx-click="act"
            phx-value-action="water"
            class="rounded-xl bg-sky-600 px-4 py-3 font-semibold text-white transition hover:bg-sky-500 active:scale-95"
          >
            Water
          </button>
          <button
            id="fertilize-btn"
            phx-click="act"
            phx-value-action="fertilize"
            class="rounded-xl bg-amber-600 px-4 py-3 font-semibold text-white transition hover:bg-amber-500 active:scale-95"
          >
            Fertilize
          </button>
          <button
            id="sun-btn"
            phx-click="act"
            phx-value-action="sun"
            class="rounded-xl bg-yellow-500 px-4 py-3 font-semibold text-white transition hover:bg-yellow-400 active:scale-95"
          >
            Sun
          </button>
        </div>

        <button
          id="simulate-btn"
          phx-click="simulate"
          class="mt-3 w-full rounded-xl border border-dashed border-base-300 px-4 py-2 text-sm font-medium opacity-70 transition hover:opacity-100"
          title="Demonstration helper: as if 15 minutes passed"
        >
          Simulate 15 minutes of decay
        </button>

        <.form
          for={to_form(%{"name" => @plant.name})}
          id="rename-form"
          phx-submit="rename"
          class="mt-8 flex gap-2"
        >
          <input
            type="text"
            name="name"
            value={@plant.name}
            maxlength="40"
            class="flex-1 rounded-xl border border-base-300 px-3 py-2"
          />
          <button type="submit" class="rounded-xl bg-base-300 px-4 py-2 font-semibold">
            Rename
          </button>
        </.form>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".Wilting">
        export default {
          mounted() { this.animate() },
          updated() { this.animate() },
          animate() {
            const health = Number(this.el.dataset.health || 100)
            const shape = this.el.querySelector("#plant-shape")
            if (!shape) return
            shape.style.transform = `scaleY(${0.85 + (health / 100) * 0.25})`
            shape.style.opacity = `${0.4 + (health / 100) * 0.6}`
          }
        }
      </script>
    </Layouts.app>
    """
  end

  defp assign_plant(socket, plant, _action \\ nil) do
    socket
    |> assign(:plant, plant)
    |> assign(:stats, Plants.Plant.stats(plant))
  end

  # The plant is drawn as a small inline SVG: a pot, a stem, leaves and (when
  # flowering) petals. Its stage controls stem height, leaf count/size and
  # colour. No emoji, no images.
  defp plant_parts(:seed),
    do: %{top: 104, leaves: [], flower: false, leaf: "#86efac", stem: "#16a34a"}

  defp plant_parts(:sprout),
    do: %{
      top: 88,
      leaves: [{55, 90, 8, -30}, {65, 90, 8, 30}],
      flower: false,
      leaf: "#4ade80",
      stem: "#16a34a"
    }

  defp plant_parts(:seedling),
    do: %{
      top: 66,
      leaves: [{50, 74, 9, -35}, {70, 74, 9, 35}, {53, 88, 8, -30}, {67, 88, 8, 30}],
      flower: false,
      leaf: "#22c55e",
      stem: "#15803d"
    }

  defp plant_parts(:mature),
    do: %{
      top: 44,
      leaves: [
        {48, 64, 11, -35},
        {72, 64, 11, 35},
        {50, 80, 10, -30},
        {70, 80, 10, 30},
        {54, 94, 9, -30},
        {66, 94, 9, 30}
      ],
      flower: false,
      leaf: "#16a34a",
      stem: "#166534"
    }

  defp plant_parts(:flowering),
    do: %{
      top: 38,
      leaves: [
        {48, 60, 11, -35},
        {72, 60, 11, 35},
        {50, 76, 10, -30},
        {70, 76, 10, 30},
        {54, 90, 9, -30},
        {66, 90, 9, 30}
      ],
      flower: true,
      leaf: "#16a34a",
      stem: "#166534"
    }

  defp plant_parts(:wilting),
    do: %{
      top: 90,
      leaves: [{53, 84, 7, -50}, {67, 90, 7, 50}],
      flower: false,
      leaf: "#a8a29e",
      stem: "#78716c"
    }

  defp flower_petals(top) do
    for deg <- [0, 72, 144, 216, 288] do
      rad = deg * :math.pi() / 180
      x = Float.round(60 + 7 * :math.cos(rad), 1)
      y = Float.round(top - 2 + 7 * :math.sin(rad), 1)
      {x, y, deg + 90}
    end
  end

  attr :stage, :atom, required: true

  defp plant_illustration(assigns) do
    parts = plant_parts(assigns.stage)

    assigns =
      assign(assigns,
        parts: parts,
        petals: if(parts.flower, do: flower_petals(parts.top), else: []),
        stem?: parts.top < 106
      )

    ~H"""
    <svg viewBox="0 0 120 160" class="h-44 w-auto" role="img" aria-label={Atom.to_string(@stage)}>
      <polygon points="30,150 90,150 82,106 38,106" fill="#b0653a" />
      <rect x="28" y="102" width="64" height="9" rx="4" fill="#8f4f2d" />
      <ellipse cx="60" cy="106" rx="25" ry="6" fill="#5b3a1e" />

      <%= if @stem? do %>
        <line
          x1="60"
          y1="106"
          x2="60"
          y2={@parts.top}
          stroke={@parts.stem}
          stroke-width="4"
          stroke-linecap="round"
        />
      <% end %>

      <%= for {x, y, r, a} <- @parts.leaves do %>
        <ellipse
          cx={x}
          cy={y}
          rx={r}
          ry={r * 1.5}
          fill={@parts.leaf}
          transform={"rotate(#{a} #{x} #{y})"}
        />
      <% end %>

      <%= for {x, y, a} <- @petals do %>
        <ellipse
          cx={x}
          cy={y}
          rx="3.5"
          ry="7"
          fill="#fbbf24"
          transform={"rotate(#{a} #{x} #{y})"}
        />
      <% end %>

      <%= if @parts.flower do %>
        <circle cx="60" cy={@parts.top - 2} r="4" fill="#f59e0b" />
      <% end %>

      <%= if @stage == :seed do %>
        <circle cx="60" cy="101" r="4" fill={@parts.leaf} />
      <% end %>
    </svg>
    """
  end

  defp format_size(size) when size >= 1000,
    do: "#{:erlang.float_to_binary(size / 1000, decimals: 1)}k m³"

  defp format_size(size), do: "#{:erlang.float_to_binary(size * 1.0, decimals: 1)} m³"

  attr :label, :string, required: true
  attr :value, :integer, required: true
  attr :bar, :string, required: true

  defp stat(assigns) do
    ~H"""
    <div class="rounded-xl bg-base-200 p-3">
      <div class="mb-1 flex justify-between text-xs font-medium">
        <span>{@label}</span>
        <span id={"stat-#{@label}"}>{@value}</span>
      </div>
      <div class="h-2 w-full overflow-hidden rounded-full bg-base-300">
        <div class={["h-full transition-all duration-500", @bar]} style={"width: #{@value}%"} />
      </div>
    </div>
    """
  end
end
