defmodule BenchWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use BenchWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates "layouts/*"

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://phoenix.hexdocs.pm/scopes.html)"

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="min-h-screen overflow-x-hidden">
      <header class="studio-nav sticky top-0 z-30 border-b">
        <div class="mx-auto flex max-w-6xl items-center gap-2 px-4 py-1">
          <.link navigate={~p"/"} class="brand-mark flex min-h-11 min-w-0 items-center gap-2">
            <span class="brand-dot" aria-hidden="true"></span>
            <span class="truncate">beam_bench</span>
          </.link>

          <nav class="ml-auto hidden items-center gap-1 md:flex" aria-label="Primary">
            <.primary_nav />
            <.theme_toggle />
          </nav>

          <button
            id="mobile-nav-toggle"
            type="button"
            class="btn btn-ghost ml-auto min-h-11 min-w-11 px-3 md:hidden"
            phx-click={JS.toggle(to: "#mobile-nav-panel")}
            aria-controls="mobile-nav-panel"
            aria-label="Menu"
          >
            <.icon name="hero-bars-3" class="size-6" />
          </button>
        </div>

        <div id="mobile-nav-panel" class="hidden border-t border-base-300 px-3 py-2 md:hidden">
          <nav class="flex flex-col" aria-label="Mobile">
            <.primary_nav item_class="btn btn-ghost min-h-11 w-full justify-start" />
          </nav>
          <div class="mt-3 flex justify-center">
            <.theme_toggle />
          </div>
        </div>
      </header>

      <main class="mx-auto min-w-0 max-w-6xl space-y-6 px-4 py-6">
        {render_slot(@inner_block)}
      </main>
    </div>

    <.flash_group flash={@flash} />
    """
  end

  attr :item_class, :string, default: "nav-link"

  defp primary_nav(assigns) do
    ~H"""
    <.link navigate={~p"/"} class={@item_class}>Leaderboard</.link>
    <.link navigate={~p"/tasks"} class={@item_class}>Tasks</.link>
    <.link navigate={~p"/runs"} class={@item_class}>Runs</.link>
    <.link navigate={~p"/hardware"} class={@item_class}>Hardware</.link>
    <.link navigate={~p"/workers"} class={@item_class}>Workers</.link>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title="We can't find the internet"
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        Attempting to reconnect
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title="Something went wrong!"
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        Attempting to reconnect
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Provides dark vs light theme toggle based on themes defined in app.css.

  See <head> in root.html.heex which applies the theme before page load.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div class="card relative flex min-w-40 flex-row items-center rounded-full border-2 border-base-300 bg-base-300">
      <div class="absolute w-1/3 h-full rounded-full border-1 border-base-200 bg-base-100 brightness-200 left-0 [[data-theme=light]_&]:left-1/3 [[data-theme=dark]_&]:left-2/3 [[data-theme-source=system]_&]:!left-0 transition-[left]" />

      <button
        class="flex min-h-11 w-1/3 cursor-pointer items-center justify-center"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="system"
        aria-label="System theme"
      >
        <.icon name="hero-computer-desktop-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex min-h-11 w-1/3 cursor-pointer items-center justify-center"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
        aria-label="Light theme"
      >
        <.icon name="hero-sun-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>

      <button
        class="flex min-h-11 w-1/3 cursor-pointer items-center justify-center"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
        aria-label="Dark theme"
      >
        <.icon name="hero-moon-micro" class="size-4 opacity-75 hover:opacity-100" />
      </button>
    </div>
    """
  end
end
