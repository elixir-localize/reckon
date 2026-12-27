defmodule Reckon.Refusal do
  @moduledoc """
  Turns a refusal reason into something a reader can act on.

  A line that cannot be answered goes blank, which is correct — a wrong answer
  is far worse than no answer — but blankness alone does not say *why*, and a
  reader who cannot tell the difference between "this line is prose" and "this
  line needs one more fact from you" will assume the calculator is broken.

  Only reasons the reader can actually fix get a message. Everything else
  returns `nil` and stays quiet, because a message that says "no expression"
  next to a line of prose is noise on every sheet.

  """

  use Localize.Message.Sigils,
    backend: Reckon.Gettext,
    sigils: [domain: "answers"]

  @doc """
  A short, localized explanation of a refusal.

  A message that drops the reader's own words into a frame isolates them, as
  TR35's default bidi strategy asks: the `\\u2068` and `\\u2069` below are
  the isolates around `{$example}`, and they are what keeps a right-to-left
  name from reordering the sentence it sits in.

  ### Arguments

  * `reason` is the reason from `t:Reckon.Line.t/0`'s `:error`.

  ### Options

  * `:locale` is the locale to render in. Defaults to the current locale.

  ### Returns

  * A string, or `nil` when the reason is not one the reader can act on.

  ### Examples

      iex> Reckon.Refusal.message({:undeclared_rate, "VAT"}, locale: :en)
      "no rate declared — add \\u2068VAT = 20%\\u2069"

      iex> Reckon.Refusal.message({:interval, :order}, locale: :en)
      "ends before it starts — swap the ends"

      iex> Reckon.Refusal.message(:no_expression, locale: :en)
      nil

  """
  @spec message(term(), keyword()) :: String.t() | nil
  def message(reason, options \\ [])

  def message({:undeclared_rate, name}, options) when is_binary(name) do
    with_locale(options, fn -> ~t"no rate declared — add #{example = name <> " = 20%"}" end)
  end

  # This is what a line asking for sunrise says when nobody has said where the
  # reader is, with the `:zone` option. Naming a place is the fix.
  def message({:no_location, event}, options) when is_atom(event) do
    with_locale(options, fn -> ~t"which place? — try #{example = "#{event} in Sydney"}" end)
  end

  def message({:unknown_place, place}, options) when is_binary(place) do
    with_locale(options, fn -> ~t"where is #{name = place}?" end)
  end

  def message({:several_places, place, example}, options)
      when is_binary(place) and is_binary(example) do
    with_locale(options, fn -> ~t"which #{name = place}? — write #{example}" end)
  end

  # High latitudes, in season. Not a mistake to correct — the sun really does
  # not rise — so the message says which event did not happen rather than
  # suggesting a repair.
  #
  # One whole sentence per event rather than a frame with the event's name
  # dropped into it. A noun in a slot is a sentence assembled by this file
  # instead of by the translator, and the assembly is only ever correct in the
  # language it was written in: German wants `kein Sonnenaufgang`, French
  # `pas de lever de soleil`, and neither is `no` plus a word.
  def message({:no_event, :sunrise}, options) do
    with_locale(options, fn -> ~t"no sunrise there that day" end)
  end

  def message({:no_event, :sunset}, options) do
    with_locale(options, fn -> ~t"no sunset there that day" end)
  end

  def message({:no_event, :moonrise}, options) do
    with_locale(options, fn -> ~t"the moon does not rise there that day" end)
  end

  def message({:no_event, :moonset}, options) do
    with_locale(options, fn -> ~t"the moon does not set there that day" end)
  end

  # A stop with no trip above it. The itinerary is the thing that gives a stop
  # its dates, so naming one is the whole fix.
  def message(:no_trip, options) do
    with_locale(options, fn -> ~t"no trip yet — add #{example = "trip from March 3"}" end)
  end

  # A trip has to start somewhere, and a date is the one fact it cannot be
  # planned without.
  def message(:no_start_date, options) do
    with_locale(options, fn -> ~t"when? — add #{example = "trip from March 3"}" end)
  end

  # `francs`, `pesos`. Only a code says whose, unless they are the reader's own.
  def message({:several_currencies, name, code}, options)
      when is_binary(name) and is_atom(code) do
    with_locale(options, fn ->
      ~t"#{name = name} of which country? — write a code such as #{example = Atom.to_string(code)}"
    end)
  end

  # `June 31`, `2026-02-30`.
  def message({:no_such_day, day}, options) when is_integer(day) do
    with_locale(options, fn -> ~t"that month has no day #{day = day}" end)
  end

  # `10 days after mid-March`, `days until next month`.
  def message(:not_a_day, options) do
    with_locale(options, fn -> ~t"that is not one day — write a date" end)
  end

  # `€20 per day from June 1 to June 5`, `€900 per month until June 5`.
  def message(:dated_rate, options) do
    with_locale(options, fn -> ~t"how much of it is paid is not clear — multiply it instead" end)
  end

  # `the sixth week of March`.
  def message({:no_such_week, week}, options) when is_integer(week) do
    with_locale(options, fn -> ~t"that period has no week #{week = week}" end)
  end

  # `5キロ`, which is as often a length as a weight.
  def message({:several_units, name, first, second}, options)
      when is_binary(name) and is_binary(first) and is_binary(second) do
    with_locale(options, fn ->
      ~t"which #{name = name}? — write #{first = first} or #{second = second}"
    end)
  end

  # `100 EUR in bananas`, `5 miles in kilometrs`.
  def message({:unknown_target, word, nil}, options) when is_binary(word) do
    with_locale(options, fn ->
      ~t"what is #{name = word}? — write a unit or a currency code"
    end)
  end

  def message({:unknown_target, word, near}, options) when is_binary(word) and is_binary(near) do
    with_locale(options, fn -> ~t"what is #{name = word}? — did you mean #{example = near}?" end)
  end

  # A number no line is answered with. See `Reckon.Magnitude`.
  def message(:out_of_range, options) do
    with_locale(options, fn -> ~t"a number too large or too small to work with" end)
  end

  def message(:too_many_days, options) do
    with_locale(options, fn -> ~t"too many days to count — try a shorter time" end)
  end

  def message({:too_long, longest}, options) when is_integer(longest) do
    with_locale(options, fn ->
      ~t"too long to read — write at most #{count = longest} characters"
    end)
  end

  # An interval whose ends do not make a span. Unlike most refusals this one
  # always speaks: `:no_expression` fires on every line of prose, so a message
  # there would be noise on every sheet, but these fire only when the reader
  # has written something interval-shaped and it did not work.
  #
  # A span written back to front, which since the far end takes its year from
  # the near one is the only way left to write one: two years stated, the
  # second before the first.
  #
  # So the advice is to swap the ends and nothing else. It used to read "name
  # the years, or swap the ends", written when a span could also invert by its
  # ends being read into different years — `April 12 to June 15` asked in
  # December made April 2027 and June 2026. That cause is gone, which left the
  # message telling the reader to do the one thing that still produces it.
  def message({:interval, :order}, options) do
    with_locale(options, fn -> ~t"ends before it starts — swap the ends" end)
  end

  def message({:interval, :calendars}, options) do
    with_locale(options, fn -> ~t"two calendars in one span — write both ends in one" end)
  end

  def message({:interval, :zones}, options) do
    with_locale(options, fn -> ~t"two zones in one span — write both ends in one" end)
  end

  def message(:no_total, options) do
    with_locale(options, fn -> ~t"nothing above that adds up to a total" end)
  end

  def message(:no_dates, options) do
    with_locale(options, fn -> ~t"no dates before that end — write a later date" end)
  end

  def message({:interval, :past}, options) do
    with_locale(options, fn -> ~t"ends before today — write a later date" end)
  end

  # `:open`, `:duration`, `:empty` and `:not_values`: the ends are not two
  # points in time, and naming which is not something the reader can act on.
  # What they can act on is the shape the line wanted.
  def message({:interval, _reason}, options) do
    with_locale(options, fn -> ~t"not a span — try two dates, earliest first" end)
  end

  def message(_reason, _options) do
    nil
  end

  defp with_locale(options, fun) do
    options
    |> Reckon.Locales.from()
    |> Reckon.Gettext.in_language(fun)
  end
end
