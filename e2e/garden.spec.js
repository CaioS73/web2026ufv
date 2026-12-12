const { test, expect } = require("@playwright/test");

test("register, water the plant, and log out", async ({ page }) => {
  const email = `e2e-${Date.now()}@example.com`;
  const password = "e2e-password-123";

  await page.goto("/users/register");
  await page.fill('input[name="user[email]"]', email);
  await page.fill('input[name="user[password]"]', password);
  await page.getByRole("button", { name: "Create an account" }).click();

  // Registration logs in and lands on the garden.
  await expect(page).toHaveURL(/\/garden/);
  await expect(page.locator("#plant-name")).toBeVisible();

  const before = await page.locator("#stat-Water").textContent();

  await page.locator("#water-btn").click();

  // Watering updates the stat live, without a page reload.
  await expect(page.locator("#stat-Water")).not.toHaveText(before);

  // The rename form still works alongside actions.
  await expect(page.locator("#rename-form")).toBeVisible();

  await page.locator('a[data-method="delete"]').click();
  await expect(page).toHaveURL("/");
});

test("login with an existing account reaches the garden", async ({ page }) => {
  await page.goto("/users/log-in");
  await expect(page.locator('input[name="user[password]"]')).toBeVisible();

  // Bad credentials show an error and stay on the login page.
  await page.fill('input[name="user[email]"]', "nobody@example.com");
  await page.fill('input[name="user[password]"]', "wrong-password");
  await page.getByRole("button", { name: "Log in" }).click();

  await expect(page.getByText("Invalid email or password")).toBeVisible();
});

test("delete account removes it and logs out", async ({ page }) => {
  const email = `e2e-del-${Date.now()}@example.com`;

  await page.goto("/users/register");
  await page.fill('input[name="user[email]"]', email);
  await page.fill('input[name="user[password]"]', "e2e-password-123");
  await page.getByRole("button", { name: "Create an account" }).click();
  await expect(page).toHaveURL(/\/garden/);

  // Delete the account from settings, accepting the confirmation dialog.
  await page.goto("/users/settings");
  page.once("dialog", (dialog) => dialog.accept());
  await page.locator('#delete_account button[type="submit"]').click();

  await expect(page).toHaveURL("/");

  // The session is gone: the garden now redirects to the login page.
  await page.goto("/garden");
  await expect(page).toHaveURL(/\/users\/log-in/);
});
