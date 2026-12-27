defmodule Reckon.Tokenizer.SeveralPrices do
  @moduledoc false

  # Prices that are listed and not added up in so many words: `coffee €4.50 and
  # cake €6`, `3 for €10`, `コーヒー3杯450円とケーキ2個600円`, and a tip or a discount
  # after them, `bill was €64.20, tip 18%`.
  #
  # Each part of the line has one price, with words around it alone or with how
  # many it buys. The commas and the word for `and` then add them. Where a word
  # says that a part is no more of the same, `was €100, now €80`, `salary €3000,
  # rent €1200`, nothing is read here and the line is refused.

  alias Reckon.{Lexicon, Locales, Token}

  @languages [:en, :de, :fr, :es, :ja]

  # Before the price that so many have together.
  @together %{en: "for", de: "für", fr: "pour", es: "por", ja: "で"}

  @each %{
    en: ~w(each apiece),
    de: ~w(jeweils je stück),
    fr: ~w(chacun chacune pièce),
    es: ~w(cada),
    ja: ~w(ずつ)
  }

  # What Japanese counts things with.
  @counters ~w(個 杯 本 枚 冊 つ 皿 缶 袋 箱 匹 台 切れ 人 泊 パック 点 玉 丁)

  # Prices with one of these in the line are not added up.
  @apart %{
    en: ~w(
      between difference or versus vs each apiece per was were now instead before after not
      change refund refunded credit budget limit balance deposit salary income wage wages pay
      earn earned earnings savings saved save spent paid owe owed owes left reduced down up
      from cheaper dearer minus less except without of off worth
    ),
    de: ~w(
      zwischen unterschied differenz oder je jeweils pro war waren jetzt nun statt vorher nachher
      nicht rückgeld erstattung gutschrift budget limit saldo anzahlung gehalt lohn einkommen
      verdient gespart ausgegeben bezahlt gezahlt schulde übrig reduziert von ab ohne außer
      weniger
    ),
    fr: ~w(
      entre différence ou chacun chacune par était étaient maintenant avant après pas monnaie
      remboursement avoir budget limite solde acompte salaire revenu gagné économisé dépensé payé
      dois reste réduit sans sauf moins
    ),
    es: ~w(
      entre diferencia o u cada por era eran ahora antes después no cambio reembolso crédito
      presupuesto límite saldo anticipo salario sueldo ingreso ingresos ganado ahorrado gastado
      pagado debo queda rebajado sin salvo menos
    ),
    ja: ~w(
      または あるいは か ずつ それぞれ 今 元 前 後 予算 おつり お釣り 返金 残高 給料 収入 割引
      差 違い
    )
  }

  # A portion of all that is before it, and whether it is more or less.
  @more %{
    en: ~w(tip gratuity service surcharge markup),
    de: ~w(trinkgeld aufschlag zuschlag),
    fr: ~w(pourboire supplément majoration),
    es: ~w(propina recargo),
    ja: ~w(チップ サービス料)
  }

  @less %{
    en: ~w(discount reduction rebate),
    de: ~w(rabatt nachlass skonto ermäßigung),
    fr: ~w(remise réduction rabais),
    es: ~w(descuento rebaja reducción),
    ja: ~w(割引 値引き)
  }

  # Before such a portion, with a comma, a plus sign and the word for `and`.
  @with %{
    en: ~w(with plus),
    de: ~w(mit plus zuzüglich),
    fr: ~w(avec plus),
    es: ~w(con más),
    ja: ~w(に)
  }

  @commas ["、", "，", ","]

  # Words that the lexicon reads as something else between two values.
  @on_words [:to, :on, :of]

  @amounts [:number, :money, :line_ref]

  @doc false
  @spec arrange([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def arrange(tokens, variables, locale) do
    language = Locales.language(locale)
    context = %{variables: variables, language: language, locale: locale}

    if language in @languages and Enum.any?(tokens, &(&1.kind == :money)) do
      {sum, portion} = portion_apart(tokens, context)

      prices(sum, context) ++ portion
    else
      tokens
    end
  end

  # ── A tip or a discount at the end ──────────────────────────────────────

  defp portion_apart(tokens, context) do
    index = last_index(tokens, &before_portion?(&1, context))

    if is_nil(index) do
      {tokens, []}
    else
      {sum, [joiner | rest]} = Enum.split(tokens, index)

      case portion(rest, context) do
        {:ok, operator, portion} ->
          with_portion(sum, joiner, operator, portion, tokens)

        _no_portion ->
          {tokens, []}
      end
    end
  end

  defp with_portion([], _joiner, _operator, _portion, tokens) do
    {tokens, []}
  end

  defp with_portion(sum, joiner, operator, portion, _tokens) do
    {sum, [operator(joiner, operator) | portion]}
  end

  defp before_portion?(%Token{value: value} = token, context) do
    value in [:comma, :plus, :intersect] or token.source in @commas or
      lower(token) in Map.fetch!(@with, context.language)
  end

  # `tip 18%`, `18% tip`, `a tip of 18%`
  defp portion(tokens, context) do
    {portions, words} = Enum.split_with(tokens, &(&1.kind == :percentage))
    said = Enum.map(words, &lower/1)

    case portions do
      [%Token{}] ->
        cond do
          not Enum.all?(words, &words_or_article?/1) -> :error
          Enum.any?(said, &(&1 in @more[context.language])) -> {:ok, :plus, said_only(tokens)}
          Enum.any?(said, &(&1 in @less[context.language])) -> {:ok, :minus, said_only(tokens)}
          true -> :error
        end

      _several ->
        :error
    end
  end

  # The words before the share are skipped by none, so the share comes first.
  defp said_only(tokens) do
    {words, [share | rest]} = Enum.split_while(tokens, &(&1.kind != :percentage))

    [share | Enum.map(words ++ rest, &word/1)]
  end

  defp words_or_article?(%Token{kind: kind, value: value}) do
    kind == :word or value in [:per, :of]
  end

  # ── Prices ──────────────────────────────────────────────────────────────

  defp prices(tokens, context) do
    parts = parts(tokens, [], [])
    read = Enum.map(parts, fn {_joiner, part} -> price(part, context) end)

    cond do
      not Enum.all?(read, &match?({:ok, _part}, &1)) -> tokens
      match?([_one], parts) -> elem(hd(read), 1)
      apart?(tokens, context) -> tokens
      true -> added(parts, read)
    end
  end

  # The parts and what is before each, the first with nothing.
  defp parts([%Token{} = token | rest], part, done) do
    if joins?(token) and match?([_ | _], part) do
      {joiners, rest} = Enum.split_while(rest, &joins?/1)
      joiner = Token.covering(%{token | kind: :operator, value: :plus}, [token | joiners])

      parts(rest, [], [joiner, Enum.reverse(part) | done])
    else
      parts(rest, [token | part], done)
    end
  end

  defp parts([], part, done) do
    [Enum.reverse(part) | done]
    |> Enum.reverse()
    |> joined(nil)
  end

  defp joined([part, joiner | rest], before) do
    [{before, part} | joined(rest, joiner)]
  end

  defp joined([part], before) do
    [{before, part}]
  end

  defp joins?(%Token{value: value, source: source}) do
    value in [:comma, :intersect] or source in @commas
  end

  defp added(parts, read) do
    parts
    |> Enum.zip(read)
    |> Enum.flat_map(fn
      {{nil, _part}, {:ok, price}} -> price
      {{joiner, _part}, {:ok, price}} -> [%{joiner | alternatives: []} | price]
    end)
  end

  defp apart?(tokens, context) do
    apart = Map.fetch!(@apart, context.language)

    Enum.any?(tokens, fn token ->
      token.kind == :word and
        (lower(token) in apart or MapSet.member?(context.variables, token.source) or
           match?({:ok, _function}, Lexicon.aggregate(lower(token), context.locale)))
    end)
  end

  # One part of the line as the sum it is.
  defp price(tokens, context) do
    case Enum.split_while(tokens, &(&1.kind not in @amounts)) do
      {before, [%Token{kind: :money} = money | rest]} ->
        priced(before, money, rest, context)

      {before, [%Token{kind: :number} = count | rest]} ->
        if words?(before) do
          counted(before, count, rest, context)
        else
          :error
        end

      _no_price ->
        :error
    end
  end

  # `coffee €4.50`, `€45 to Sam`, `€5 for a coffee`
  defp priced(before, money, rest, context) do
    if words?(before) and remark?(rest, context) do
      {:ok, before ++ [money | Enum.map(rest, &word/1)]}
    else
      :error
    end
  end

  defp remark?([], _context) do
    true
  end

  defp remark?([%Token{} = first | rest], context) do
    (first.kind == :word or first.value in @on_words) and
      (match?([_ | _], rest) or first.kind == :word) and
      words?(without_article(rest, first, context))
  end

  # `for a coffee`
  defp without_article([%Token{value: :per} | rest], before, context) do
    if lower(before) == Map.fetch!(@together, context.language) do
      rest
    else
      [before | rest]
    end
  end

  defp without_article(tokens, _before, _context) do
    tokens
  end

  # `3 for €10`, `3 coffees at €4.50`
  defp counted(before, count, rest, %{language: :ja}) do
    japanese(before, count, rest)
  end

  defp counted(before, count, rest, context) do
    case Enum.split_while(rest, &(&1.kind != :money)) do
      {[_ | _] = things, [money | after_price]} ->
        {thing, [joining]} = Enum.split(things, -1)

        if how_often?(before, context.locale) do
          :error
        else
          bought({before, count, thing}, joining, {money, after_price}, context)
        end

      _no_price ->
        :error
    end
  end

  # The 2 of `every 2 weeks for €30` counts nothing that was bought.
  defp how_often?(before, locale) do
    words = before |> Enum.take(-2) |> Enum.map(&String.downcase(&1.source))

    Lexicon.every?(Enum.join(words, " "), locale) or
      Enum.any?(Enum.take(words, -1), &Lexicon.every?(&1, locale))
  end

  defp bought({before, count, thing}, joining, {money, after_price}, context) do
    each? = each?(after_price, context)

    cond do
      not things?(thing) or not (each? or words?(after_price)) ->
        :error

      lower(joining) != Map.fetch!(@together, context.language) ->
        at_price(before ++ [count | thing] ++ [joining, money | after_price], joining, context)

      told?({before, thing}, joining, each?, context) ->
        :error

      each? ->
        {:ok, before ++ [count | thing] ++ [at(joining), money | Enum.map(after_price, &word/1)]}

      true ->
        {:ok, Enum.map(before ++ [count | thing] ++ [joining], &word/1) ++ [money | after_price]}
    end
  end

  # `12 por 4 €` is as much 12 times €4 as the price of 12, and `multiplica 12 por
  # 4 €` is a product, which has made the word a sign.
  defp told?(_said, %Token{kind: :operator}, _each?, _context) do
    true
  end

  defp told?({before, thing}, _joining, each?, %{language: :es}) do
    match?([_ | _], before) or (Enum.empty?(thing) and not each?)
  end

  defp told?(_said, _joining, _each?, _context) do
    false
  end

  # `each`, `pro Stück`
  defp each?(tokens, context) do
    each = Map.fetch!(@each, context.language)

    Enum.any?(tokens, &(lower(&1) in each)) and
      Enum.all?(tokens, &(&1.kind == :word or &1.value == :per))
  end

  # `Reckon.Tokenizer.AtRate` reads the word.
  defp at_price(tokens, joining, context) do
    if lower(joining) in Lexicon.at_rate(context.locale) do
      {:ok, tokens}
    else
      :error
    end
  end

  defp things?([]) do
    true
  end

  # `3 nights for €100`, `2 lb for $5`
  defp things?([%Token{kind: :unit} | rest]) do
    words?(rest)
  end

  defp things?(tokens) do
    words?(tokens)
  end

  # ── Japanese ────────────────────────────────────────────────────────────

  # `1個30円の卵3個`
  defp japanese(
         before,
         %Token{value: 1} = one,
         [%Token{source: counter} = each, %Token{kind: :money} = money | rest]
       )
       when counter in @counters do
    case Enum.split_while(rest, &(&1.kind != :number)) do
      {of, [%Token{kind: :number} = count, %Token{source: counted} = with | words]}
      when counted in @counters ->
        if words?(Enum.reject(of, &(&1.source == "の"))) do
          remarks(before ++ [one, each], [money, times(of), count], [with | words])
        else
          :error
        end

      {[], []} ->
        remarks(before ++ [one, each], [money], [])

      _another ->
        :error
    end
  end

  defp japanese(before, count, [%Token{source: counter} = each | rest])
       when counter in @counters do
    priced_count(before, {count, each}, rest)
  end

  defp japanese(_before, _count, _rest) do
    :error
  end

  # `卵3個で1個30円`
  defp priced_count(before, {count, each}, [
         %Token{source: "で"} = by,
         %Token{value: 1} = one,
         %Token{source: counter} = apiece,
         %Token{kind: :money} = money | rest
       ])
       when counter in @counters do
    remarks(before, [count, times([by]), money], [each, one, apiece | rest])
  end

  # `3個で450円`
  defp priced_count(before, {count, each}, [
         %Token{source: "で"} = by,
         %Token{kind: :money} = money | rest
       ]) do
    remarks(before ++ [count, each, by], [money], rest)
  end

  # `りんご3個300円`
  defp priced_count([_ | _] = before, {count, each}, [%Token{kind: :money} = money | rest]) do
    remarks(before ++ [count, each], [money], rest)
  end

  defp priced_count(_before, _count, _rest) do
    :error
  end

  defp remarks(before, sum, rest) do
    if Enum.all?(rest, &(&1.kind in [:word, :number] or &1.source == "の")) and
         not Enum.any?(rest, &(lower(&1) in @each.ja)) do
      {:ok, Enum.map(before, &word/1) ++ sum ++ Enum.map(rest, &word/1)}
    else
      :error
    end
  end

  # ── Tokens ──────────────────────────────────────────────────────────────

  defp words?(tokens) do
    Enum.all?(tokens, &(&1.kind == :word))
  end

  defp last_index(tokens, wanted?) do
    tokens
    |> Enum.with_index()
    |> Enum.filter(fn {token, _index} -> wanted?.(token) end)
    |> Enum.map(fn {_token, index} -> index end)
    |> List.last()
  end

  defp operator(token, value) do
    %{token | kind: :operator, value: value, alternatives: []}
  end

  defp times([_ | _] = said) do
    Token.covering(Token.new(:operator, :times, ""), said)
  end

  defp times([]) do
    Token.new(:operator, :times, "")
  end

  defp at(token) do
    %{token | kind: :keyword, value: :at, alternatives: []}
  end

  defp word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  defp lower(%Token{source: source}) do
    String.downcase(source)
  end
end
