defmodule Reckon.Language.KanjiNumerals do
  @moduledoc false

  # Japanese numbers written in characters, put into digits: `二万五千円`,
  # `三時間`, `十二月二十五日`, and the half of `半日` and `2時間半`.
  #
  # The characters are in names as well, `三菱` and `四国`, so a run of them is a
  # number only before something that is counted or measured, or where it is all
  # there is between one operator and the next.

  alias Reckon.Tokenizer.Spelled

  @digits %{
    "〇" => 0,
    "一" => 1,
    "二" => 2,
    "三" => 3,
    "四" => 4,
    "五" => 5,
    "六" => 6,
    "七" => 7,
    "八" => 8,
    "九" => 9
  }

  @small %{"十" => 10, "百" => 100, "千" => 1000}
  @large %{"万" => 10_000, "億" => 100_000_000, "兆" => 1_000_000_000_000}

  # `一部`, `一番` and `三重` are words, so what may come after is listed.
  @number ~r/(?<![\p{N}一二三四五六七八九十百千万億兆])(?:(?<=[〜、・給年月日時分間朝昼夜晩])|(?<=午[前後])|(?<=[足引掛割][すくるけ]|[足引掛割][すくるけ]る)|(?<!\p{Han}))([〇一二三四五六七八九十百千万億兆]+)(?=円|等分|営業日|平日|時間|分|秒|日|週間|年|月|[ヶか]月|時(?!間)|個|人|泊|枚|本|冊|杯|回|歳|割|倍|の(?=[\d一二三四五六七八九十百千万])|の平方根|の倍|より|パーセント|キロ|グラム|メートル|センチ|ミリ|リットル|ドル|ユーロ|ポンド|[a-zA-Z%]|[足引掛割]|(?:かけ|たす|ひく|わる|に(?=[\d一二三四五六七八九十百千万]+を)|から(?=[\d一二三四五六七八九十百千万]+を[引ひ])|を(?=[\d一二三四五六七八九十百千万]+(?:[で倍]|[%％])))|\s*x\s*[\d一二三四五六七八九十]|\s*(?:$|[-+*\/×÷−–)^]))/u

  # `3割引` is 30% off, and `割る` divides.
  @tenths ~r/(?<![\p{N}.,一二三四五六七八九十百千万])([1-9]|[一二三四五六七八九])割(?![るりれっ])(?:([1-9]|[一二三四五六七八九])分)?/u

  # `半分` is a share, and `半年` half a year.
  @half ~r/(?<![\p{Han}\p{N}])半(?=時間|日(?!本)|年|月(?!板)|[ヶか]月)/u

  @and_a_half ~r/(?<![\p{N}.])(\d+|[一二三四五六七八九十]+)(時間|分|日|年|[ヶか]月|週間)半(?![分額])/u

  @doc false
  @spec digits(String.t(), MapSet.t(String.t())) ::
          {String.t(), [Reckon.Plain.replacement()]}
  def digits(text, names) do
    halves = Enum.flat_map(Regex.scan(@and_a_half, text, return: :index), &with_half(&1, text))
    taken = Enum.map(halves, fn {start, _length, _digits} -> start end)

    numbers =
      for [_whole, {start, length}] <- Regex.scan(@number, text, return: :index),
          start not in taken,
          written = binary_part(text, start, length),
          not named?(written, names) do
        {start, length, Integer.to_string(value(written))}
      end

    halved =
      for [{start, length}] <- Regex.scan(@half, text, return: :index) do
        {start, length, "0.5"}
      end

    [halves, tenths(text), numbers, halved]
    |> Enum.concat()
    |> Enum.sort_by(fn {start, length, _digits} -> {start, -length} end)
    |> Enum.dedup_by(fn {start, _length, _digits} -> start end)
    |> Spelled.written(text)
  end

  # `3割` is 30%, and `3割5分` 35%.
  defp tenths(text) do
    for [{start, length}, tenths | hundredths] <- Regex.scan(@tenths, text, return: :index) do
      parts = Enum.map([tenths | hundredths], &one_digit(text, &1))

      {start, length, "#{Enum.join(Enum.take(parts ++ [0], 2))}%"}
    end
  end

  defp one_digit(text, {start, length}) do
    text
    |> binary_part(start, length)
    |> digit()
  end

  defp digit(written) do
    case Integer.parse(written) do
      {digit, ""} -> digit
      :error -> Map.fetch!(@digits, written)
    end
  end

  defp with_half([_whole, {start, length}, {unit_start, unit_length}], text) do
    number = binary_part(text, start, length)

    whole =
      case Integer.parse(number) do
        {value, ""} -> value
        :error -> value(number)
      end

    [{start, length, "#{whole}.5"}, {unit_start + unit_length, byte_size("半"), ""}]
  end

  defp named?(written, names) do
    Enum.any?(names, &String.contains?(&1, written))
  end

  # A digit multiplies what comes after it, and a large scale everything since
  # the last one. Digits with no scale between them are read as places: `二〇二六`.
  defp value(written) do
    {total, section, digit} =
      written
      |> String.graphemes()
      |> Enum.reduce({0, 0, nil}, &add/2)

    total + section + (digit || 0)
  end

  defp add(character, {total, section, digit}) do
    cond do
      value = @digits[character] -> {total, section, (digit || 0) * 10 + value}
      scale = @small[character] -> {total, section + (digit || 1) * scale, nil}
      scale = @large[character] -> {total + max(section + (digit || 0), 1) * scale, 0, nil}
    end
  end
end
