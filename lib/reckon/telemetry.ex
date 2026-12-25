defmodule Reckon.Telemetry do
  @moduledoc """
  What the engine reports about itself, and what it deliberately does not.

  ## Refusals are the interesting event

  A line that evaluates is unremarkable. A line that does not is somebody who
  expected a phrase to work, and there is no other way to learn which phrases
  those are — the language was designed against a hypothesis about how people
  write sums, and only refusals say where the hypothesis is wrong.

  ## No source text, ever

  This is the constraint the rest of the module is shaped by. A sheet can hold
  something private, and an application that promises never to store one must
  not find that its telemetry has been quietly making that untrue.

  So an event carries three things, none of which are what anyone typed:

  * the *category* of the failure — `:no_expression`, `:unexpected` — and not
    its payload. `{:unexpected, "in"}` names the word that stopped the parse,
    which is the single most useful thing here and is also, literally, user
    text. It is dropped.

  * the *shape* of the line, as the sequence of token kinds. `number keyword
    number word` says a phrase form failed without saying what the phrase was.

  * the language, narrowed to its subtag.

  The cost is real: shapes are a blunter instrument than phrases, and some
  refusals will be legible only as "a lot of `word word number` lines fail in
  German". That is the price of the promise, and the promise is load-bearing —
  it is why sharing needs no account and why a sheet can hold something private
  without anyone having to think about it.

  ## Attaching to it

  Nothing here handles the event. Attach a handler to the name
  `refused_event/0` gives, `[:reckon, :line, :refused]`.

  """

  @refused [:reckon, :line, :refused]

  @doc """
  Reports that a line did not evaluate.

  ### Arguments

  * `reason` is the error the line carried, of any shape. Only its category
    survives into the event.

  * `tokens` are the line's tokens, reduced to their kinds.

  * `locale` is the locale the line was read in.

  ### Returns

  * `:ok`.

  ### Example

      iex> Reckon.Telemetry.refused(:no_expression, [], :en)
      :ok

  """
  @spec refused(term(), [Reckon.Token.t()], term()) :: :ok
  def refused(reason, tokens, locale) do
    :telemetry.execute(
      @refused,
      %{count: 1},
      %{reason: category(reason), shape: shape(tokens), locale: language(locale)}
    )
  end

  @doc """
  The event name refusals are reported under.

  ### Returns

  * The `:telemetry` event name, as a list of atoms.

  ### Example

      iex> Reckon.Telemetry.refused_event()
      [:reckon, :line, :refused]

  """
  @spec refused_event() :: [:reckon | :line | :refused, ...]
  def refused_event do
    @refused
  end

  # Only the leading atom. Every payload these tuples carry is either the
  # user's own word or a unit name it resolved to, and neither belongs here.
  defp category(reason) when is_atom(reason) do
    reason
  end

  defp category(reason) when is_tuple(reason) and tuple_size(reason) > 0 do
    elem(reason, 0)
  end

  defp category(%module{}) do
    module
  end

  defp category(_reason) do
    :unknown
  end

  # The kinds in order, which describes the grammar of the line and nothing
  # about its content. Bounded length, because a metric label should not grow
  # with whatever someone pasted in.
  defp shape(tokens) do
    tokens
    |> Enum.take(12)
    |> Enum.map_join(" ", &to_string(&1.kind))
  end

  defp language(locale) do
    case Localize.validate_locale(locale) do
      {:ok, language_tag} -> to_string(language_tag.language)
      {:error, _reason} -> "unknown"
    end
  end
end
