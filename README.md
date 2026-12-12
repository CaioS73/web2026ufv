# Plantaria

Uma planta estilo Tamagotchi para a web. Cada usuário possui uma planta e a mantém viva regando, fertilizando e colocando-a no sol. Os atributos da planta decaem a cada 15 minutos e ela cresce (ou murcha) ao longo do tempo. As alterações são transmitidas em tempo real via Phoenix Channels.

Construído com **Elixir / Phoenix** e **PostgreSQL**.

## Funcionalidades

- **Contas**: cadastro, login, logout, alteração de e-mail/senha, exclusão de conta.
- **Uma planta por usuário** (garantido por um índice único no banco de dados).
- **Ações de cuidado**: regar, fertilizar e expor ao sol. Cada ação aumenta um atributo.
- **Decaimento temporal**: água, luz e nutrientes caem a cada 15 minutos; uma planta negligenciada murcha.
- **Crescimento**: o tamanho aumenta com o tempo — mais rápido quando a planta está saudável — até atingir um limite máximo.
- **Tempo real**: toda alteração é enviada para as abas abertas do usuário através de um Phoenix Channel — sem *polling*.

## Arquitetura

As regras de negócio são puras e determinísticas (`Plantaria.Plants.Stats`); o contexto (`Plantaria.Plants`) é o único lugar que acessa o banco de dados, aplicando as regras na leitura e fazendo o *broadcast* das alterações. Um `GenServer` (`Ticker`) atualiza o estado de todas as plantas a cada 15 minutos.

```text
lib/plantaria/
  accounts.ex               # contexto de usuários + autenticação
  plants.ex                 # contexto de plantas (persistência, ações, broadcasts)
  plants/plant.ex           # schema do Ecto
  plants/stats.ex           # regras puras: decaimento, crescimento, estágio, idade
  plants/ticker.ex          # ticker de decaimento/crescimento a cada 15 minutos
lib/plantaria_web/
  live/garden_live.ex       # página do jardim (LiveView)
  channels/plant_channel.ex # canal de comunicação em tempo real da planta
```

## Pré-requisitos

- **Elixir 1.17+** (já instala o Erlang/OTP). Veja <https://elixir-lang.org/install.html>.
- **PostgreSQL** rodando localmente.
- **Node.js** (opcional, necessário apenas para rodar os testes E2E com Playwright).

## Configuração (Setup)

```sh
mix deps.get
mix ecto.create
mix ecto.migrate
```

O comando `mix deps.get` baixa as dependências. Os comandos `mix ecto.create` e `mix ecto.migrate` criam e executam as migrações no banco de dados de desenvolvimento.

### Conexão com o banco de dados

Por padrão, a aplicação conecta-se a um servidor PostgreSQL local com o usuário `postgres` / senha `postgres`, no banco `plantaria_dev`. Para apontar para o seu próprio servidor, defina as variáveis de ambiente abaixo antes de rodar o projeto:

```sh
export DB_USERNAME=seu_usuario
export DB_PASSWORD=sua_senha
export DB_HOST=localhost
export DB_NAME=plantaria_dev
```

## Execução

```sh
mix phx.server
```

Acesse <http://localhost:4000>, crie uma conta e você será redirecionado para o seu jardim.

## Testes

```sh
mix test
```

Os testes automatizados (`ExUnit`) cobrem as regras puras (`Stats`), o contexto, a LiveView e o *channel*.

Os testes ponta a ponta (E2E) utilizam o Playwright (fluxos no navegador: cadastro, rega, login, exclusão de conta):

```sh
npm install
npx playwright install chromium
npx playwright test
```

## Estrutura do projeto

```text
lib/        código da aplicação
test/       testes ExUnit
config/     configurações de ambiente
priv/       migrações do banco + arquivos estáticos (assets)
assets/     código-fonte CSS/JS
e2e/        testes Playwright
```
