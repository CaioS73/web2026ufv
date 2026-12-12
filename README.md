# Plantaria

A Tamagotchi-style plant for the web. Each user owns one plant and keeps it alive by
watering it, fertilizing it and giving it sun. The plant's stats decay every 15 minutes
and it grows (and wilts) over time. Changes are broadcast live over Phoenix Channels.

Built with **Elixir / Phoenix** and **PostgreSQL**.

## Features

- **Accounts**: register, log in, log out, change email/password, delete account.
- **One plant per user** (enforced by a unique database index).
- **Care actions**: water, fertilize, sun. Each raises one stat.
- **Time decay**: water, light and nutrients drop every 15 minutes; a neglected plant wilts.
- **Growth**: size grows over time, faster when the plant is healthy, up to a cap.
- **Real-time**: every change is pushed to the user's open tabs via a Phoenix Channel —
  no polling.

## Architecture

Business rules are pure and deterministic (`Plantaria.Plants.Stats`); the context
(`Plantaria.Plants`) is the only place that touches the database, and it applies the rules
on read and broadcasts changes. A `Ticker` GenServer advances every plant every 15 minutes.

```
lib/plantaria/
  accounts.ex               # users context + auth
  plants.ex                 # plant context (persistence, actions, broadcasts)
  plants/plant.ex           # Ecto schema
  plants/stats.ex           # pure rules: decay, growth, stage, age
  plants/ticker.ex          # 15-minute decay/growth ticker
lib/plantaria_web/
  live/garden_live.ex       # the garden page (LiveView)
  channels/plant_channel.ex # real-time plant channel
```

## Prerequisites

- **Elixir 1.17+** (installs Erlang/OTP). See <https://elixir-lang.org/install.html>.
- **PostgreSQL** running locally.

## Setup

```sh
mix deps.get
mix ecto.create
mix ecto.migrate
```

`mix deps.get` downloads the dependencies. `mix ecto.create` and `mix ecto.migrate` create
and migrate the development database.

### Database connection

By default the app connects to a local PostgreSQL server as user `postgres` / password
`postgres`, database `plantaria_dev`. To point it at your own server, set any of these
environment variables before running:

```sh
export DB_USERNAME=your_user
export DB_PASSWORD=your_password
export DB_HOST=localhost
export DB_NAME=plantaria_dev
```

## Run

```sh
mix phx.server
```

Visit <http://localhost:4000>, register an account, and you'll land in your garden.

## Tests

```sh
mix test
```

Unit tests cover the pure rules (`Stats`), the context, the LiveView, and the channel.

End-to-end tests use Playwright (browser flows: register, water, log in, delete account):

```sh
npm install
npx playwright install chromium
npx playwright test
```

## Project layout

```
lib/        application code
test/       ExUnit tests
config/     environment configuration
priv/       database migrations + static assets
assets/     CSS/JS source
e2e/        Playwright tests
```
