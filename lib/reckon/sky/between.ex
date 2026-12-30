defmodule Reckon.Sky.Between do
  @moduledoc false

  # How long it is from one phase of the moon or turning point of the sun to another, or
  # between one and a day: `days between the spring equinox and the summer solstice`,
  # `weeks from Christmas to the next full moon`.
  #
  # `Reckon.Temporal.Countdown` reads the question, with a day in the place of each.

  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Countdown
  alias Reckon.Token
  alias Reckon.Tree.Build

  @doc false
  @spec match([Token.t()], Keyword.t()) :: {:ok, Reckon.Tree.t()} | :error
  def match(tokens, options) do
    tokens
    |> Phases.runs(options)
    |> Enum.find_value(:error, fn {before, phase, rest} ->
      begun = before ++ [in_place_of(phase, options)]

      asked(begun ++ rest, options) || with_another(begun, rest, options)
    end)
  end

  defp with_another(begun, tokens, options) do
    tokens
    |> Phases.runs(options)
    |> Enum.find_value(fn {before, phase, rest} ->
      asked(begun ++ before ++ [in_place_of(phase, options) | rest], options)
    end)
  end

  defp in_place_of(phase, options) do
    {:ok, phase} = Phases.match(phase, nil, options)

    Token.new(:temporal, {:event, phase}, "")
  end

  # Of one with a single end, `days until full moon`, `Reckon.Sky.Beside` has the answer.
  defp asked(tokens, options) do
    case Countdown.asked_of(tokens, options) do
      {:ok, %{from: from, to: to} = slots} when not is_nil(from) and not is_nil(to) ->
        {:ok, Build.counted(slots.unit, moment(from), moment(to), slots.either?)}

      _no_question ->
        nil
    end
  end

  defp moment({:event, phase}) do
    phase
  end

  defp moment(day) do
    Build.moment(day)
  end
end
