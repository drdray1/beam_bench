defmodule BenchWeb.Responsive do
  @moduledoc """
  One set of columns, shown as stacked cards on a phone and a table from `md` up.
  """

  use Phoenix.Component

  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, required: true, doc: "function from row to a DOM id"
  attr :empty, :string, default: "Nothing here yet."

  slot :col, required: true do
    attr :label, :string, required: true
    attr :class, :string
  end

  def data_table(assigns) do
    ~H"""
    <div id={@id} class="min-w-0">
      <div class="space-y-3 md:hidden">
        <p :if={@rows == []} class="rounded-box border border-base-300 p-4 text-sm">{@empty}</p>
        <article
          :for={row <- @rows}
          id={"#{@row_id.(row)}-card"}
          class="rounded-box border border-base-300 bg-base-100 p-4"
        >
          <dl class="space-y-3">
            <div :for={col <- @col} class="min-w-0">
              <dt class="text-xs font-medium uppercase tracking-wide text-base-content/60">
                {col.label}
              </dt>
              <dd class={["break-words text-sm", col[:class]]}>{render_slot(col, row)}</dd>
            </div>
          </dl>
        </article>
      </div>

      <div class="hidden md:block">
        <table class="table">
          <thead>
            <tr>
              <th :for={col <- @col}>{col.label}</th>
            </tr>
          </thead>
          <tbody>
            <tr :if={@rows == []}>
              <td colspan={length(@col)}>{@empty}</td>
            </tr>
            <tr :for={row <- @rows} id={@row_id.(row)}>
              <td :for={col <- @col} class={["break-words", col[:class]]}>
                {render_slot(col, row)}
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
    """
  end
end
