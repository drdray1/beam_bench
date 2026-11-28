defmodule PantryWeb.RecipeLive.Studio do
  @moduledoc """
  The recipe studio: meta, ingredients, steps, checklist, comments, and a timer.

  Everything lives in this LiveView. The behavior is covered by
  `PantryWeb.StudioLiveTest`.
  """

  use PantryWeb, :live_view

  alias Pantry.Recipes
  alias Pantry.Recipes.Ingredient

  @timer_presets [60, 180, 300, 600]

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    recipe = Recipes.get_recipe!(id)

    {:ok,
     socket
     |> assign(:page_title, "Studio")
     |> assign(:recipe, recipe)
     |> assign(:meta_form, to_form(Recipes.change_recipe(recipe)))
     |> assign(
       :ingredient_form,
       to_form(Ingredient.changeset(%Ingredient{}, %{}), as: :ingredient)
     )
     |> assign(:steps, decode_steps(recipe.steps))
     |> assign(:step_draft, "")
     |> assign(:checks, decode_checks(recipe.checklist))
     |> assign(:check_draft, "")
     |> assign(:equipment, decode_lines(recipe.equipment))
     |> assign(:equipment_draft, "")
     |> assign(:pairings, decode_lines(recipe.pairings))
     |> assign(:pairing_draft, "")
     |> assign(:comment_draft, "")
     |> assign(:timer_remaining, 0)
     |> assign(:timer_running, false)
     |> assign(:timer_presets, @timer_presets)
     |> assign(:scale, 1)
     |> assign(:notice, nil)}
  end

  @impl true
  def handle_event("validate_meta", %{"recipe" => params}, socket) do
    changeset =
      socket.assigns.recipe
      |> Recipes.change_recipe(params)
      |> Map.put(:action, :validate)

    {:noreply, assign(socket, :meta_form, to_form(changeset))}
  end

  def handle_event("save_meta", %{"recipe" => params}, socket) do
    case Recipes.update_recipe(socket.assigns.recipe, params) do
      {:ok, recipe} ->
        recipe = Recipes.get_recipe!(recipe.id)

        {:noreply,
         socket
         |> assign(:recipe, recipe)
         |> assign(:meta_form, to_form(Recipes.change_recipe(recipe)))
         |> assign(:notice, "Details saved")}

      {:error, changeset} ->
        {:noreply, assign(socket, :meta_form, to_form(changeset))}
    end
  end

  def handle_event("set_visibility", %{"visibility" => visibility}, socket)
      when visibility in ["private", "public"] do
    {:ok, recipe} = Recipes.update_recipe(socket.assigns.recipe, %{visibility: visibility})
    {:noreply, assign(socket, :recipe, Recipes.get_recipe!(recipe.id))}
  end

  def handle_event("add_ingredient", %{"ingredient" => attrs}, socket) do
    case Recipes.add_ingredient(socket.assigns.recipe, attrs) do
      {:ok, _ingredient} ->
        recipe = Recipes.get_recipe!(socket.assigns.recipe.id)

        {:noreply,
         socket
         |> assign(:recipe, recipe)
         |> assign(
           :ingredient_form,
           to_form(Ingredient.changeset(%Ingredient{}, %{}), as: :ingredient)
         )}

      {:error, changeset} ->
        {:noreply, assign(socket, :ingredient_form, to_form(changeset, as: :ingredient))}
    end
  end

  def handle_event("remove_ingredient", %{"id" => id}, socket) do
    ingredient = Enum.find(socket.assigns.recipe.ingredients, &(to_string(&1.id) == id))

    if ingredient do
      {:ok, _} = Recipes.delete_ingredient(ingredient)
    end

    {:noreply, assign(socket, :recipe, Recipes.get_recipe!(socket.assigns.recipe.id))}
  end

  def handle_event(
        "update_ingredient",
        %{"_id" => id, "name" => name, "amount" => amount},
        socket
      ) do
    ingredient = Enum.find(socket.assigns.recipe.ingredients, &(to_string(&1.id) == id))

    if ingredient do
      _ = Recipes.update_ingredient(ingredient, %{name: name, amount: amount})
    end

    {:noreply, assign(socket, :recipe, Recipes.get_recipe!(socket.assigns.recipe.id))}
  end

  def handle_event("add_step", %{"body" => body}, socket) do
    body = String.trim(body)

    if body == "" do
      {:noreply, assign(socket, :step_draft, "")}
    else
      steps = socket.assigns.steps ++ [%{body: body}]
      {:noreply, socket |> assign(:step_draft, "") |> persist_steps(steps)}
    end
  end

  def handle_event("update_step", %{"index" => index, "body" => body}, socket) do
    index = String.to_integer(index)

    steps =
      List.update_at(socket.assigns.steps, index, fn step ->
        %{step | body: body}
      end)

    {:noreply, persist_steps(socket, steps)}
  end

  def handle_event("remove_step", %{"index" => index}, socket) do
    index = String.to_integer(index)
    steps = List.delete_at(socket.assigns.steps, index)
    {:noreply, persist_steps(socket, steps)}
  end

  def handle_event("move_step", %{"index" => index, "direction" => direction}, socket) do
    index = String.to_integer(index)
    steps = move_step(socket.assigns.steps, index, direction)
    {:noreply, persist_steps(socket, steps)}
  end

  def handle_event("add_check", %{"label" => label}, socket) do
    label = String.trim(label)

    if label == "" do
      {:noreply, assign(socket, :check_draft, "")}
    else
      checks = socket.assigns.checks ++ [%{label: label, done: false}]
      {:noreply, socket |> assign(:check_draft, "") |> persist_checks(checks)}
    end
  end

  def handle_event("toggle_check", %{"index" => index}, socket) do
    index = String.to_integer(index)

    checks =
      List.update_at(socket.assigns.checks, index, fn check ->
        %{check | done: not check.done}
      end)

    {:noreply, persist_checks(socket, checks)}
  end

  def handle_event("remove_check", %{"index" => index}, socket) do
    index = String.to_integer(index)
    checks = List.delete_at(socket.assigns.checks, index)
    {:noreply, persist_checks(socket, checks)}
  end

  def handle_event("add_equipment", %{"name" => name}, socket) do
    name = String.trim(name)

    if name == "" do
      {:noreply, assign(socket, :equipment_draft, "")}
    else
      equipment = socket.assigns.equipment ++ [name]
      {:noreply, socket |> assign(:equipment_draft, "") |> persist_lines(equipment, :equipment)}
    end
  end

  def handle_event("remove_equipment", %{"index" => index}, socket) do
    index = String.to_integer(index)
    equipment = List.delete_at(socket.assigns.equipment, index)
    {:noreply, persist_lines(socket, equipment, :equipment)}
  end

  def handle_event("add_pairing", %{"name" => name}, socket) do
    name = String.trim(name)

    if name == "" do
      {:noreply, assign(socket, :pairing_draft, "")}
    else
      pairings = socket.assigns.pairings ++ [name]
      {:noreply, socket |> assign(:pairing_draft, "") |> persist_lines(pairings, :pairings)}
    end
  end

  def handle_event("remove_pairing", %{"index" => index}, socket) do
    index = String.to_integer(index)
    pairings = List.delete_at(socket.assigns.pairings, index)
    {:noreply, persist_lines(socket, pairings, :pairings)}
  end

  def handle_event("add_comment", %{"body" => body}, socket) do
    case Recipes.add_comment(socket.assigns.current_scope, socket.assigns.recipe, %{body: body}) do
      {:ok, _comment} ->
        {:noreply,
         socket
         |> assign(:comment_draft, "")
         |> assign(:recipe, Recipes.get_recipe!(socket.assigns.recipe.id))}

      {:error, _changeset} ->
        {:noreply, assign(socket, :notice, "Comment needs a few words")}
    end
  end

  def handle_event("delete_comment", %{"id" => id}, socket) do
    comment = Enum.find(socket.assigns.recipe.comments, &(to_string(&1.id) == id))

    if comment do
      {:ok, _} = Recipes.delete_comment(comment)
    end

    {:noreply, assign(socket, :recipe, Recipes.get_recipe!(socket.assigns.recipe.id))}
  end

  def handle_event("timer_preset", %{"seconds" => seconds}, socket) do
    seconds = String.to_integer(seconds)

    {:noreply,
     socket
     |> assign(:timer_remaining, seconds)
     |> assign(:timer_running, false)
     |> cancel_timer()}
  end

  def handle_event("timer_start", _params, socket) do
    if socket.assigns.timer_remaining > 0 do
      {:noreply, socket |> assign(:timer_running, true) |> schedule_tick()}
    else
      {:noreply, socket}
    end
  end

  def handle_event("timer_stop", _params, socket) do
    {:noreply, socket |> assign(:timer_running, false) |> cancel_timer()}
  end

  def handle_event("scale", %{"factor" => factor}, socket) do
    {:noreply, assign(socket, :scale, parse_scale(factor))}
  end

  @impl true
  def handle_info(:timer_tick, socket) do
    remaining = socket.assigns.timer_remaining - 1

    cond do
      not socket.assigns.timer_running ->
        {:noreply, socket}

      remaining <= 0 ->
        {:noreply,
         socket
         |> assign(:timer_remaining, 0)
         |> assign(:timer_running, false)
         |> assign(:notice, "Timer done")}

      true ->
        {:noreply, socket |> assign(:timer_remaining, remaining) |> schedule_tick()}
    end
  end

  defp persist_steps(socket, steps) do
    encoded = encode_steps(steps)
    {:ok, recipe} = Recipes.update_recipe(socket.assigns.recipe, %{steps: encoded})

    socket
    |> assign(:steps, steps)
    |> assign(:recipe, Recipes.get_recipe!(recipe.id))
  end

  defp persist_lines(socket, lines, field) do
    {:ok, recipe} =
      Recipes.update_recipe(socket.assigns.recipe, %{field => Enum.join(lines, "\n")})

    socket
    |> assign(field, lines)
    |> assign(:recipe, Recipes.get_recipe!(recipe.id))
  end

  defp decode_lines(nil), do: []
  defp decode_lines(""), do: []

  defp decode_lines(text) do
    text
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp persist_checks(socket, checks) do
    encoded = encode_checks(checks)
    {:ok, recipe} = Recipes.update_recipe(socket.assigns.recipe, %{checklist: encoded})

    socket
    |> assign(:checks, checks)
    |> assign(:recipe, Recipes.get_recipe!(recipe.id))
  end

  defp schedule_tick(socket) do
    if ref = socket.assigns[:timer_ref], do: Process.cancel_timer(ref)
    ref = Process.send_after(self(), :timer_tick, 1000)
    assign(socket, :timer_ref, ref)
  end

  defp cancel_timer(socket) do
    if ref = socket.assigns[:timer_ref], do: Process.cancel_timer(ref)
    assign(socket, :timer_ref, nil)
  end

  defp decode_steps(nil), do: []
  defp decode_steps(""), do: []

  defp decode_steps(text) do
    text
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.map(&%{body: &1})
  end

  defp encode_steps(steps) do
    steps
    |> Enum.map(& &1.body)
    |> Enum.join("\n")
  end

  defp decode_checks(nil), do: []
  defp decode_checks(""), do: []

  defp decode_checks(text) do
    text
    |> String.split("\n")
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.map(fn
      "[x] " <> label -> %{label: label, done: true}
      "[ ] " <> label -> %{label: label, done: false}
      label -> %{label: label, done: false}
    end)
  end

  defp encode_checks(checks) do
    Enum.map_join(checks, "\n", fn
      %{done: true, label: label} -> "[x] " <> label
      %{label: label} -> "[ ] " <> label
    end)
  end

  defp move_step(steps, index, "up") when index > 0 do
    {item, rest} = List.pop_at(steps, index)
    List.insert_at(rest, index - 1, item)
  end

  defp move_step(steps, index, "down") when index < length(steps) - 1 do
    {item, rest} = List.pop_at(steps, index)
    List.insert_at(rest, index + 1, item)
  end

  defp move_step(steps, _index, _direction), do: steps

  defp parse_scale(factor) do
    case Float.parse(to_string(factor)) do
      {value, _} when value > 0 and value <= 8 -> value
      _ -> 1.0
    end
  end

  defp scaled_amount(amount, scale) when scale in [1, 1.0], do: amount || ""

  defp scaled_amount(amount, scale) do
    case Float.parse(to_string(amount || "")) do
      {value, rest} ->
        scaled = value * scale
        :erlang.float_to_binary(scaled, decimals: 2) <> rest

      :error ->
        amount || ""
    end
  end

  defp kitchen_math(ingredients) do
    count = length(ingredients)

    label =
      cond do
        count == 0 -> "Nothing chopped yet"
        count < 4 -> "Short list"
        count < 8 -> "A full mise en place"
        true -> "This is a project"
      end

    %{count: count, estimate: count * 75, label: label}
  end

  defp done_count(checks), do: Enum.count(checks, & &1.done)

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :math, kitchen_math(assigns.recipe.ingredients))

    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div id="studio" class="space-y-8">
        <.header>
          Studio · {@recipe.title}
          <:subtitle>{@recipe.visibility} · {@recipe.servings} servings</:subtitle>
          <:actions>
            <.link navigate={~p"/recipes/#{@recipe.id}"} class="btn btn-sm">Back</.link>
          </:actions>
        </.header>

        <p :if={@notice} id="studio-notice" class="text-sm text-success">{@notice}</p>

        <section id="studio-meta" class="space-y-3">
          <h2 class="font-semibold">Details</h2>
          <.form for={@meta_form} id="meta-form" phx-change="validate_meta" phx-submit="save_meta">
            <.input field={@meta_form[:title]} type="text" label="Title" />
            <.input field={@meta_form[:description]} type="textarea" label="Description" />
            <.input field={@meta_form[:servings]} type="number" label="Servings" />
            <.input field={@meta_form[:prep_minutes]} type="number" label="Prep minutes" />
            <.input field={@meta_form[:notes]} type="textarea" label="Notes" />
            <.button>Save details</.button>
          </.form>
          <div class="flex gap-2" id="visibility-controls">
            <button
              phx-click="set_visibility"
              phx-value-visibility="private"
              class="btn btn-sm"
              id="visibility-private"
            >
              Keep private
            </button>
            <button
              phx-click="set_visibility"
              phx-value-visibility="public"
              class="btn btn-sm"
              id="visibility-public"
            >
              Make public
            </button>
            <span id="visibility-value">{@recipe.visibility}</span>
          </div>
        </section>

        <section id="studio-scale" class="space-y-2">
          <h2 class="font-semibold">Scale</h2>
          <p class="text-sm opacity-70">
            Multiplies numeric amounts in the list below. Stored amounts stay the same.
          </p>
          <form id="scale-form" phx-change="scale">
            <input
              type="number"
              name="factor"
              value={@scale}
              step="0.5"
              min="0.5"
              class="input"
              id="scale-factor"
            />
          </form>
        </section>

        <section id="studio-ingredients" class="space-y-3">
          <h2 class="font-semibold">Ingredients</h2>
          <p id="kitchen-math" class="text-sm">
            {@math.label}. About {@math.estimate} calories across {@math.count} lines.
          </p>
          <ul id="ingredient-list" class="space-y-2">
            <li
              :for={ingredient <- @recipe.ingredients}
              id={"ingredient-#{ingredient.id}"}
              class="flex gap-2 items-center"
            >
              <form
                phx-change="update_ingredient"
                id={"ingredient-form-#{ingredient.id}"}
                class="flex gap-2 flex-1"
              >
                <input type="hidden" name="_id" value={ingredient.id} />
                <input
                  type="text"
                  name="amount"
                  value={scaled_amount(ingredient.amount, @scale)}
                  class="input"
                />
                <input type="text" name="name" value={ingredient.name} class="input flex-1" />
              </form>
              <button
                phx-click="remove_ingredient"
                phx-value-id={ingredient.id}
                class="btn btn-sm"
                id={"remove-ingredient-#{ingredient.id}"}
              >
                Remove
              </button>
            </li>
          </ul>
          <.form
            for={@ingredient_form}
            id="ingredient-form"
            phx-submit="add_ingredient"
            class="flex gap-2"
          >
            <.input field={@ingredient_form[:amount]} type="text" label="Amount" />
            <.input field={@ingredient_form[:name]} type="text" label="Name" />
            <.button>Add ingredient</.button>
          </.form>
        </section>

        <section id="studio-steps" class="space-y-3">
          <h2 class="font-semibold">Steps</h2>
          <ol id="step-list" class="space-y-2 list-decimal pl-5">
            <li :for={{step, index} <- Enum.with_index(@steps)} id={"step-#{index}"}>
              <form phx-change="update_step" id={"step-form-#{index}"} class="flex gap-2">
                <input type="hidden" name="index" value={index} />
                <input type="text" name="body" value={step.body} class="input flex-1" />
              </form>
              <div class="flex gap-2 mt-1">
                <button
                  phx-click="move_step"
                  phx-value-index={index}
                  phx-value-direction="up"
                  class="btn btn-xs"
                >Up</button>
                <button
                  phx-click="move_step"
                  phx-value-index={index}
                  phx-value-direction="down"
                  class="btn btn-xs"
                >Down</button>
                <button
                  phx-click="remove_step"
                  phx-value-index={index}
                  class="btn btn-xs"
                  id={"remove-step-#{index}"}
                >
                  Remove
                </button>
              </div>
            </li>
          </ol>
          <form id="step-form" phx-submit="add_step" class="flex gap-2">
            <input
              type="text"
              name="body"
              value={@step_draft}
              class="input flex-1"
              placeholder="Next step"
              id="step-body"
            />
            <button class="btn">Add step</button>
          </form>
        </section>

        <section id="studio-checks" class="space-y-3">
          <h2 class="font-semibold">Mise en place</h2>
          <p id="check-progress" class="text-sm">{done_count(@checks)} / {length(@checks)} done</p>
          <ul id="check-list" class="space-y-1">
            <li
              :for={{check, index} <- Enum.with_index(@checks)}
              id={"check-#{index}"}
              class="flex gap-2 items-center"
            >
              <button
                phx-click="toggle_check"
                phx-value-index={index}
                id={"toggle-check-#{index}"}
                class="btn btn-xs"
              >
                {if check.done, do: "Done", else: "Todo"}
              </button>
              <span class={check.done && "line-through"}>{check.label}</span>
              <button phx-click="remove_check" phx-value-index={index} class="btn btn-xs">Remove</button>
            </li>
          </ul>
          <form id="check-form" phx-submit="add_check" class="flex gap-2">
            <input
              type="text"
              name="label"
              value={@check_draft}
              class="input flex-1"
              placeholder="Chop onions"
              id="check-label"
            />
            <button class="btn">Add task</button>
          </form>
        </section>

        <section id="studio-equipment" class="space-y-3">
          <h2 class="font-semibold">Equipment</h2>
          <p class="text-sm opacity-70">
            Pans, boards, and tools you want on the counter before you start.
          </p>
          <ul id="equipment-list" class="space-y-1">
            <li :for={{item, index} <- Enum.with_index(@equipment)} id={"equipment-#{index}"}>
              {item}
              <button
                phx-click="remove_equipment"
                phx-value-index={index}
                class="btn btn-xs"
                id={"remove-equipment-#{index}"}
              >
                Remove
              </button>
            </li>
          </ul>
          <form id="equipment-form" phx-submit="add_equipment" class="flex gap-2">
            <input
              type="text"
              name="name"
              value={@equipment_draft}
              class="input flex-1"
              id="equipment-name"
              placeholder="Dutch oven"
            />
            <button class="btn">Add equipment</button>
          </form>
        </section>

        <section id="studio-pairings" class="space-y-3">
          <h2 class="font-semibold">Pairings</h2>
          <p class="text-sm opacity-70">What to serve alongside this recipe.</p>
          <ul id="pairing-list" class="space-y-1">
            <li :for={{item, index} <- Enum.with_index(@pairings)} id={"pairing-#{index}"}>
              {item}
              <button
                phx-click="remove_pairing"
                phx-value-index={index}
                class="btn btn-xs"
                id={"remove-pairing-#{index}"}
              >
                Remove
              </button>
            </li>
          </ul>
          <form id="pairing-form" phx-submit="add_pairing" class="flex gap-2">
            <input
              type="text"
              name="name"
              value={@pairing_draft}
              class="input flex-1"
              id="pairing-name"
              placeholder="Crusty bread"
            />
            <button class="btn">Add pairing</button>
          </form>
        </section>

        <section id="studio-timer" class="space-y-3">
          <h2 class="font-semibold">Timer</h2>
          <p id="timer-remaining" class="text-2xl tabular-nums">{@timer_remaining}s</p>
          <div class="flex gap-2">
            <button
              :for={seconds <- @timer_presets}
              phx-click="timer_preset"
              phx-value-seconds={seconds}
              class="btn btn-sm"
              id={"timer-preset-#{seconds}"}
            >
              {seconds}s
            </button>
          </div>
          <div class="flex gap-2">
            <button phx-click="timer_start" id="timer-start" class="btn btn-primary btn-sm">Start</button>
            <button phx-click="timer_stop" id="timer-stop" class="btn btn-sm">Stop</button>
          </div>
        </section>

        <section id="studio-comments" class="space-y-3">
          <h2 class="font-semibold">Comments</h2>
          <ul id="comment-list" class="space-y-2">
            <li :for={comment <- @recipe.comments} id={"comment-#{comment.id}"}>
              <span>{comment.body}</span>
              <button
                phx-click="delete_comment"
                phx-value-id={comment.id}
                class="btn btn-xs"
                id={"delete-comment-#{comment.id}"}
              >
                Delete
              </button>
            </li>
          </ul>
          <form id="comment-form" phx-submit="add_comment" class="flex gap-2">
            <input
              type="text"
              name="body"
              value={@comment_draft}
              class="input flex-1"
              id="comment-body"
            />
            <button class="btn">Add comment</button>
          </form>
        </section>
      </div>
    </Layouts.app>
    """
  end
end
