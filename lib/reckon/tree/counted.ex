defmodule Reckon.Tree.Counted do
  @moduledoc false

  # What is counted from one moment to another, or in a period, by a tree that asks for it:
  # the slots that `Reckon.Temporal.Countdown.evaluate/3` takes.

  alias Reckon.Tree.{Fields, Period}

  defguardp is_sky(tree) when is_tuple(tree) and tuple_size(tree) == 4 and elem(tree, 0) == :sky

  @doc false
  @spec slots(Reckon.Tree.t(), Fields.context()) :: {:ok, :between | :within, map()} | :error
  def slots({:until, unit, moment}, context) do
    {:ok, :between, %{unit: unit, from: nil, to: Fields.of(moment, context), either?: false}}
  end

  def slots({:since, unit, moment}, context) do
    {:ok, :between, %{unit: unit, from: Fields.of(moment, context), to: nil, either?: false}}
  end

  # Two times are apart whichever is first, and a length of daylight is no time.
  def slots({:sub, {:sky, one, _, _} = from, {:sky, another, _, _} = to}, context)
      when one != :daylight and another != :daylight do
    between(:length, from, to, true, context)
  end

  def slots({:span, from, to}, context) when is_sky(from) or is_sky(to) do
    if Fields.moment?(from) and Fields.moment?(to) do
      between(:length, from, to, false, context)
    else
      :error
    end
  end

  def slots({:convert, {kind, from, to}, {:unit, unit}}, context) when kind in [:span, :sub] do
    if Fields.moment?(from) and Fields.moment?(to) and not (clock?(from) and clock?(to)) do
      between(unit, from, to, kind == :sub, context)
    else
      :error
    end
  end

  def slots({:convert, period, {:unit, unit}}, context) do
    if Period.period?(period) do
      {first, last} = Period.ends(period, period, context)

      {:ok, :within, %{unit: unit, first: first, last: last}}
    else
      :error
    end
  end

  def slots(_another, _context) do
    :error
  end

  # `hours between 9am and 5pm` has no day to count from, and is the length of `9am to 5pm`.
  defp clock?({:in_zone, time, _zone}) do
    clock?(time)
  end

  defp clock?(moment) do
    match?({:time, _hour, _minute, _second}, moment)
  end

  defp between(unit, from, to, either?, context) do
    slots = %{
      unit: unit,
      from: Fields.of(from, context),
      to: Fields.of(to, context),
      either?: either?
    }

    {:ok, :between, slots}
  end
end
