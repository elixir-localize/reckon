defmodule Reckon.Notes do
  @moduledoc false

  # What is written beside an amount to say when, where or what it was for:
  # `dinner €45 at 8pm`, `train €30 on June 5`, `taxi €15 from the station`,
  # `5 km run at 7am`. Nothing is done to the amount, so the rest is a note.
  #
  # It is asked for a line that has been refused, and only where the line has one
  # amount and no other value. A note that could be what the amount is converted
  # to, or how often it is paid, is left refused: `€20 to furlongs`, `€20 day`.

  alias Reckon.{Language, Token, Units}

  @out Language.words(:notes_out)

  # The refusals that a note causes. An unknown currency is not one.
  @reasons [
    :no_expression,
    :bare_zone,
    :zone_without_source,
    :unexpected,
    :not_a_calendar_unit,
    :cannot_convert,
    :unsupported_operation,
    :unsupported_phrase
  ]

  # The roles of `from`, `to`, `on` and `at`, and of the Japanese particles. `and`,
  # `per` and the rest join the amount to something.
  @placing [:after, :before, :to, :on, :at]

  @per [:per, :divide]

  @lengths_of_time ~w(year quarter month week day hour minute second)

  # What is said after a length: `20ユーロ後19時` says nothing.
  @trailing [:before, :after]

  @doc false
  @spec aside([Token.t()], term(), Enumerable.t()) :: {:ok, [Token.t()]} | :error
  def aside(tokens, reason, names) do
    if reason(reason) in @reasons do
      with {:ok, before, amount, after_it} <- one_amount(tokens) do
        noted(before, amount, after_it, names)
      end
    else
      :error
    end
  end

  defp noted(before, amount, after_it, names) do
    if no_name?(before ++ after_it, names) and leads?(before) and
         follows?(after_it, amount, before) do
      {:ok, Enum.map(before, &word/1) ++ amount ++ Enum.map(after_it, &word/1)}
    else
      :error
    end
  end

  defp reason(reason) when is_tuple(reason) do
    elem(reason, 0)
  end

  defp reason(reason) do
    reason
  end

  defp one_amount(tokens) do
    {before, rest} = Enum.split_while(tokens, &(&1.kind not in [:money, :number, :percentage]))

    case amount(rest) do
      {:ok, count} ->
        {amount, after_it} = Enum.split(rest, count)

        alone(before, amount, after_it)

      :error ->
        :error
    end
  end

  # How many tokens the amount is: `€45`, `20 km`, `40%`, `€20/hour`, `100 km/h`.
  defp amount([%Token{kind: :money}, %Token{value: per}, %Token{kind: :unit} | _])
       when per in @per do
    {:ok, 3}
  end

  defp amount([
         %Token{kind: :number},
         %Token{kind: :unit},
         %Token{value: per},
         %Token{kind: :unit} | _
       ])
       when per in @per do
    {:ok, 4}
  end

  defp amount([%Token{kind: :number}, %Token{kind: :unit} | _]) do
    {:ok, 2}
  end

  defp amount([%Token{kind: kind} | _]) when kind in [:money, :percentage] do
    {:ok, 1}
  end

  defp amount(_tokens) do
    :error
  end

  defp alone(before, amount, after_it) do
    if Enum.all?(before, &(note?(&1) or &1.value == :of_reversed)) and
         Enum.all?(after_it, &note?/1) and not out_of?(after_it) do
      {:ok, before, amount, after_it}
    else
      :error
    end
  end

  defp out_of?(tokens) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [out, of] -> String.downcase(out.source) in @out and of.value == :of end)
  end

  # `antes de`, `2 kg of apples`, and not the `out of 30` that a share is of.
  defp note?(%Token{kind: :keyword, value: :of}) do
    true
  end

  defp note?(%Token{kind: :keyword, value: role, said: said}) do
    role in @placing and said not in @trailing
  end

  defp note?(%Token{kind: :operator, value: value}) do
    value == :comma
  end

  defp note?(%Token{kind: kind}) do
    kind in [:word, :temporal, :zone, :unit]
  end

  defp no_name?(tokens, names) do
    names = Enum.map(names, &String.downcase/1)

    not Enum.any?(tokens, &(String.downcase(&1.source) in names))
  end

  defp leads?([]) do
    true
  end

  # `Bar 20 €`
  defp leads?([%Token{kind: :unit, value: unit}]) do
    Units.alike?(unit, "bar")
  end

  # `on June 5 train €30`, `train to Paris €30 on Friday`
  defp leads?(before) do
    List.last(before).kind != :keyword and not Enum.any?(before, &(&1.kind == :unit))
  end

  # `slept 7 hours on Monday`. Any other word may move the day by the hours.
  defp follows?(after_it, [%Token{kind: :number}, %Token{value: unit}], _before)
       when unit in @lengths_of_time do
    case after_it do
      [%Token{value: :on}, %Token{kind: :temporal} = day] -> not clock?(day)
      [%Token{kind: :temporal} = day] -> not clock?(day)
      _other -> false
    end
  end

  defp follows?([], _amount, before) do
    Enum.any?(before, &(&1.kind != :word))
  end

  # `2 kg of apples from the market`
  defp follows?(
         [%Token{value: :of}, %Token{kind: :word} = thing | rest],
         [%Token{kind: :number} | _] = amount,
         before
       ) do
    follows?([thing | rest], amount, before)
  end

  # `€20 bar`, `20 € luz`. `€20 day` may be a rate.
  defp follows?([%Token{kind: :unit, value: unit} | rest], [%Token{kind: :money}], _before) do
    not Units.alike?(unit, "hour") and Enum.all?(rest, &(&1.kind == :word))
  end

  # `dinner €45, Paris`
  defp follows?([%Token{value: :comma} | rest], _amount, _before) do
    match?([_ | _], rest) and Enum.all?(rest, &(&1.kind in [:word, :temporal, :zone]))
  end

  defp follows?([%Token{kind: :keyword} = placing | rest], _amount, before) do
    placed?(placing.value, rest, before)
  end

  defp follows?([%Token{kind: kind} | _rest] = after_it, _amount, _before)
       when kind in [:word, :temporal, :zone] do
    not Enum.any?(after_it, &(&1.kind == :unit))
  end

  defp follows?(_after_it, _amount, _before) do
    false
  end

  # `7pm`, with no day.
  defp clock?(%Token{value: %{hour: _hour} = fields}) do
    not Enum.any?([:year, :month, :day, :day_of_week, :relative], &Map.has_key?(fields, &1))
  end

  defp clock?(_token) do
    false
  end

  # `€20 to furlongs` and `€20 to 7pm` are not €20, and `taxi €20 to the airport`
  # and `dîner 45 € à 20h` are.
  defp placed?(:to, [%Token{kind: :word}, %Token{kind: :word} | rest], []) do
    Enum.all?(rest, &(&1.kind == :word))
  end

  defp placed?(:to, [%Token{kind: kind} | _rest], []) when kind != :zone do
    false
  end

  # `antes de` begins with `antes`.
  defp placed?(:of, _place, _before) do
    false
  end

  defp placed?(_role, [_ | _] = place, _before) do
    not Enum.any?(place, &(&1.kind == :unit))
  end

  defp placed?(_role, [], _before) do
    false
  end

  defp word(%Token{source: source} = token) do
    %{token | kind: :word, value: source, alternatives: []}
  end
end
