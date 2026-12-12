const { defineConfig } = require("@playwright/test");

module.exports = defineConfig({
  testDir: "./e2e",
  timeout: 30_000,
  fullyParallel: false,
  workers: 1,
  use: {
    baseURL: "http://localhost:4000",
    trace: "on-first-retry",
  },
  webServer: {
    command: "mix phx.server",
    url: "http://localhost:4000",
    reuseExistingServer: !process.env.CI,
    timeout: 90_000,
  },
});
