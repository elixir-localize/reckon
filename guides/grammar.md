# Grammar

This is what Reckon reads, as rules that hold in every language. Each rule is one thing that can be asked. It has the ways each language says it and the tree it makes, which is a [`Reckon.Tree`](https://hexdocs.pm/reckon/Reckon.Tree.html) and the same whatever the language. The guide is written from `Reckon.Grammar`, and the tests read every phrase that the rules make, in every language, and check both the tree and the answer.

## Notation

* **`{day}`** — a slot, whose values are listed with the rule. A form of it is written after a point, `{day.many}`.

* **`[the]`** — can be left out.

* **`(of|in)`** — one of these has to be there.

* **`⏎`** — begins another line of the sheet.

* **`\(`** — a bracket that is part of the phrase.

In a tree, a slot is written `{:slot, :day}` and stands for the tree of its value.

## What is around a phrase

A line may have a label, `Lunch: $20`, words around the phrase, `$20 with Ana`, a tag, `$20 #food`, and a comment, `$20 // cash`. It may begin with a capital and end in a mark. None of them changes the tree.

## Slots

Each kind of slot is written as the language writes it. This is one value of each.

| Kind | English | German | French | Spanish | Italian | Japanese |
|---|---|---|---|---|---|---|
| `conversion` | `5 kilometers`, `5 km` | `5 Kilometer`, `5 km` | `5 kilomètres`, `5 km` | `5 kilómetros`, `5 km` | `5 chilometri`, `5 km` | `5キロメートル`, `5 km` |
| `date` | `June 5, 2027`, `5 June 2027`, `June 5th, 2027`, `5th June 2027`, `5th of June 2027`, `the 5th of June 2027`, `2027-06-05` | `5. Juni 2027`, `05.06.2027`, `2027-06-05` | `5 juin 2027`, `05/06/2027`, `2027-06-05` | `5 de junio de 2027`, `05/06/2027`, `2027-06-05` | `5 giugno 2027`, `05/06/2027`, `2027-06-05` | `2027年6月5日`, `2027/06/05`, `2027-06-05` |
| `length` | `1 minute`, `a minute` | `1 Minute`, `eine Minute` | `1 minute`, `une minute` | `1 minuto`, `un minuto` | `1 minuto`, `un minuto` | `1分`, `一分` |
| `measure` | `1 meter`, `1 m` | `1 Meter`, `1 m` | `1 mètre`, `1 m` | `1 metro`, `1 m` | `1 metro`, `1 m` | `1メートル`, `1 m` |
| `money` | `€300`, `300 EUR`, `300 euros` | `300 €`, `300 EUR`, `300 Euro` | `300 €`, `300 EUR`, `300 euros` | `300 €`, `300 EUR`, `300 euros` | `300 €`, `300 EUR`, `300 euro` | `€300`, `300 EUR`, `300ユーロ` |
| `month` | `January` | `Januar` | `janvier` | `enero` | `gennaio` | `1月` |
| `name` | `price` | `Preis` | `prix` | `precio` | `prezzo` | `価格` |
| `number` | `2`, `two` | `2`, `zwei` | `2`, `deux` | `2`, `dos` | `2`, `due` | `2`, `二` |
| `percent` | `5%` | `5 %`, `5%` | `5 %`, `5%` | `5 %`, `5%` | `5%` | `5%` |
| `period` | `week` | `Woche` | `semaine` | `semana` | `settimana` | `週間` |
| `place` | `Tokyo` | `Tokio` | `Tokyo` | `Tokio` | `Tokyo` | `東京` |
| `position` | `1st` | `1.` | `1er` | `1.er` | `1º` | `第1` |
| `time` | `1 am`, `1am`, `1:00 am`, `1:00` | `1 Uhr`, `1:00`, `1:00 Uhr`, `1.00 Uhr` | `1:00`, `1h00`, `1 h 00`, `1 heures`, `1h`, `1 h` | `1:00`, `1:00 h`, `1:00 a. m.` | `1:00` | `1時`, `1:00`, `午前1時` |
| `unit` | `hour` | `Stunde` | `heure` | `hora` | `ora` | `時間` |
| `weekday` | `Monday` | `Montag` | `lundi` | `lunes` | `lunedì` | `月曜日` |
| `year` | `1984` | `1984` | `1984` | `1984` | `1984` | `1984` |

## Amounts

Numbers, units, percentages and money.

### `number`

A number, in digits or in words.

* `{number}` is a `number`: `[2, 3, 5, 10, 12, 21, 100, 250, 1000, 1234, 1234567, 1234.5]`.

* **English** — `{number}`.

* **German** — `{number}`.

* **French** — `{number}`.

* **Spanish** — `{number}`.

* **Italian** — `{number}`.

* **Japanese** — `{number}`.

```elixir
{:slot, :number}
```

### `negative`

A number less than nothing.

* `{number}` is a `choice`: `[-5]`.

* **English** — `(-|−)5`; `(minus|negative) 5`.

* **German** — `(-|−)5`; `(minus|negativ) 5`.

* **French** — `(-|−)5`; `moins 5`.

* **Spanish** — `(-|−)5`; `menos 5`.

* **Italian** — `(-|−)5`; `meno 5`.

* **Japanese** — `(-|−)5`; `マイナス5`.

```elixir
{:number, {:slot, :number}}
```

### `negative_measure`

A measurement or an amount of money less than nothing.

* `{what}` is a `choice`: `[:length, :money]`.

* **English** — where `what` is `:length`, `(minus|negative) 5 km`, `-5 km`; where `what` is `:money`, `(minus|negative) €5`, `-€5`.

* **German** — where `what` is `:length`, `minus 5 km`, `-5 km`; where `what` is `:money`, `minus €5`, `-€5`.

* **French** — where `what` is `:length`, `moins 5 km`, `-5 km`; where `what` is `:money`, `moins €5`, `-€5`.

* **Spanish** — where `what` is `:length`, `menos 5 km`, `-5 km`; where `what` is `:money`, `menos €5`, `-€5`.

* **Italian** — where `what` is `:length`, `meno 5 km`, `-5 km`; where `what` is `:money`, `meno 5 €`, `-€5`.

* **Japanese** — where `what` is `:length`, `マイナス5 km`, `-5 km`; where `what` is `:money`, `マイナス€5`, `-€5`.

```elixir
# where what is :length
{:quantity, -5, "kilometer"}

# where what is :money
{:neg, {:money, :EUR, 5}}
```

### `less_a_negative`

A sum whose second number is less than nothing.

* `{operator}` is a `choice`: `[:add, :mul]`.

* **English** — where `operator` is `:add`, `8 + -5`, `8 + minus 5`; where `operator` is `:mul`, `8 * -5`, `8 times minus 5`.

* **German** — where `operator` is `:add`, `8 + -5`, `8 plus minus 5`; where `operator` is `:mul`, `8 * -5`, `8 mal minus 5`.

* **French** — where `operator` is `:add`, `8 + -5`, `8 + moins 5`; where `operator` is `:mul`, `8 * -5`, `8 fois moins 5`.

* **Spanish** — where `operator` is `:add`, `8 + -5`, `8 + menos 5`; where `operator` is `:mul`, `8 * -5`, `8 * menos 5`.

* **Italian** — where `operator` is `:add`, `8 + -5`, `8 + meno 5`; where `operator` is `:mul`, `8 * -5`, `8 * meno 5`.

* **Japanese** — where `operator` is `:add`, `8 + -5`, `8 + マイナス5`; where `operator` is `:mul`, `8 * -5`, `8 * マイナス5`.

```elixir
{{:slot, :operator}, {:number, 8}, {:number, -5}}
```

### `scale`

A number of thousands, millions or more.

* `{power}` is a `choice`: `[3, 6, 9]`.

* **English** — where `power` is `3`, `(2|two) thousand`; where `power` is `6`, `(2|two) million`; where `power` is `9`, `(2|two) billion`.

* **German** — where `power` is `3`, `2 Tausend`, `zweitausend`; where `power` is `6`, `(2|zwei) Millionen`, `2 Mio.`; where `power` is `9`, `(2|zwei) Milliarden`, `2 Mrd.`.

* **French** — where `power` is `3`, `(2|deux) mille`; where `power` is `6`, `(2|deux) millions`; where `power` is `9`, `(2|deux) milliards`.

* **Spanish** — where `power` is `3`, `(2|dos) mil`; where `power` is `6`, `(2|dos) millones`; where `power` is `9`, `(2|dos) mil millones`.

* **Italian** — where `power` is `3`, `(2|due) mila`; where `power` is `6`, `(2|due) milioni`; where `power` is `9`, `(2|due) miliardi`.

* **Japanese** — where `power` is `3`, `2千`, `二千`; where `power` is `6`, `200万`, `二百万`; where `power` is `9`, `20億`, `二十億`.

```elixir
# where power is 3
{:number, 2000}

# where power is 6
{:number, 2_000_000}

# where power is 9
{:number, 2_000_000_000}
```

### `sum`

Two numbers joined by a sign.

* `{operator}` is a `choice`: `[:add, :sub, :mul, :div, :pow]`.

* `{left}` is a `number`: `[12]`.

* `{right}` is a `number`: `[5]`.

* **English** — where `operator` is `:add`, `{left} + {right}`, `{left.digits}+{right.digits}`; where `operator` is `:sub`, `{left} (-|−|–) {right}`; where `operator` is `:mul`, `{left} (*|×|x) {right}`; where `operator` is `:div`, `{left} (/|÷) {right}`; where `operator` is `:pow`, `{left.digits}[ ]^[ ]{right.digits}`.

* **German** — where `operator` is `:add`, `{left} + {right}`, `{left.digits}+{right.digits}`; where `operator` is `:sub`, `{left} (-|−|–) {right}`; where `operator` is `:mul`, `{left} (*|×|x) {right}`; where `operator` is `:div`, `{left} (/|÷) {right}`; where `operator` is `:pow`, `{left.digits}[ ]^[ ]{right.digits}`.

* **French** — where `operator` is `:add`, `{left} + {right}`, `{left.digits}+{right.digits}`; where `operator` is `:sub`, `{left} (-|−|–) {right}`; where `operator` is `:mul`, `{left} (*|×|x) {right}`; where `operator` is `:div`, `{left} (/|÷) {right}`; where `operator` is `:pow`, `{left.digits}[ ]^[ ]{right.digits}`.

* **Spanish** — where `operator` is `:add`, `{left} + {right}`, `{left.digits}+{right.digits}`; where `operator` is `:sub`, `{left} (-|−|–) {right}`; where `operator` is `:mul`, `{left} (*|×|x) {right}`; where `operator` is `:div`, `{left} (/|÷) {right}`; where `operator` is `:pow`, `{left.digits}[ ]^[ ]{right.digits}`.

* **Italian** — where `operator` is `:add`, `{left} + {right}`, `{left.digits}+{right.digits}`; where `operator` is `:sub`, `{left} (-|−|–) {right}`; where `operator` is `:mul`, `{left} (*|×|x) {right}`; where `operator` is `:div`, `{left} (/|÷) {right}`; where `operator` is `:pow`, `{left.digits}[ ]^[ ]{right.digits}`.

* **Japanese** — where `operator` is `:add`, `{left} + {right}`, `{left.digits}+{right.digits}`; where `operator` is `:sub`, `{left} (-|−|–) {right}`; where `operator` is `:mul`, `{left} (*|×|x) {right}`; where `operator` is `:div`, `{left} (/|÷) {right}`; where `operator` is `:pow`, `{left.digits}[ ]^[ ]{right.digits}`.

```elixir
{{:slot, :operator}, {:slot, :left}, {:slot, :right}}
```

### `sum_in_words`

Two numbers joined by a word.

* `{operator}` is a `choice`: `[:add, :sub, :mul, :div]`.

* `{left}` is a `number`: `[12]`.

* `{right}` is a `number`: `[5]`.

* **English** — where `operator` is `:add`, `{left} plus {right}`; where `operator` is `:sub`, `{left} minus {right}`; where `operator` is `:mul`, `{left} times {right}`, `{left} multiplied by {right}`; where `operator` is `:div`, `{left} divided by {right}`.

* **German** — where `operator` is `:add`, `{left} plus {right}`; where `operator` is `:sub`, `{left} minus {right}`; where `operator` is `:mul`, `{left} mal {right}`; where `operator` is `:div`, `{left} (geteilt durch|durch) {right}`.

* **French** — where `operator` is `:add`, `{left} plus {right}`; where `operator` is `:sub`, `{left} moins {right}`; where `operator` is `:mul`, `{left} fois {right}`; where `operator` is `:div`, `{left} divisé par {right}`.

* **Spanish** — where `operator` is `:add`, `{left} más {right}`; where `operator` is `:sub`, `{left} menos {right}`; where `operator` is `:mul`, `{left} por {right}`; where `operator` is `:div`, `{left} (entre|dividido por|dividido entre) {right}`.

* **Italian** — where `operator` is `:add`, `{left} più {right}`; where `operator` is `:sub`, `{left} meno {right}`; where `operator` is `:mul`, `{left} (per|moltiplicato per) {right}`; where `operator` is `:div`, `{left} (diviso|diviso per) {right}`.

* **Japanese** — where `operator` is `:add`, `{left}足す{right}`; where `operator` is `:sub`, `{left}引く{right}`; where `operator` is `:mul`, `{left}(掛ける|かける){right}`; where `operator` is `:div`, `{left}割る{right}`.

```elixir
{{:slot, :operator}, {:slot, :left}, {:slot, :right}}
```

### `precedence`

Multiplication before addition, and brackets before both.

* `{brackets}` is a `choice`: `[false, true]`.

* **English** — where `brackets` is `false`, `2 + 3 * 4`; where `brackets` is `true`, `\(2 + 3\) * 4`, `\[2 + 3\] * 4`, `\{2 + 3\} * 4`.

* **German** — where `brackets` is `false`, `2 + 3 * 4`; where `brackets` is `true`, `\(2 + 3\) * 4`, `\[2 + 3\] * 4`, `\{2 + 3\} * 4`.

* **French** — where `brackets` is `false`, `2 + 3 * 4`; where `brackets` is `true`, `\(2 + 3\) * 4`, `\[2 + 3\] * 4`, `\{2 + 3\} * 4`.

* **Spanish** — where `brackets` is `false`, `2 + 3 * 4`; where `brackets` is `true`, `\(2 + 3\) * 4`, `\[2 + 3\] * 4`, `\{2 + 3\} * 4`.

* **Italian** — where `brackets` is `false`, `2 + 3 * 4`; where `brackets` is `true`, `\(2 + 3\) * 4`, `\[2 + 3\] * 4`, `\{2 + 3\} * 4`.

* **Japanese** — where `brackets` is `false`, `2 + 3 * 4`; where `brackets` is `true`, `\(2 + 3\) * 4`, `\[2 + 3\] * 4`, `\{2 + 3\} * 4`.

```elixir
# where brackets is false
{:add, {:number, 2}, {:mul, {:number, 3}, {:number, 4}}}

# where brackets is true
{:mul, {:add, {:number, 2}, {:number, 3}}, {:number, 4}}
```

### `sign_of_power`

A minus sign before a power, which is taken after it unless in brackets.

* `{brackets}` is a `choice`: `[false, true]`.

* **English** — where `brackets` is `false`, `-3^2`, `-3²`; where `brackets` is `true`, `\(-3\)^2`, `\(-3\)²`.

* **German** — where `brackets` is `false`, `-3^2`, `-3²`; where `brackets` is `true`, `\(-3\)^2`, `\(-3\)²`.

* **French** — where `brackets` is `false`, `-3^2`, `-3²`; where `brackets` is `true`, `\(-3\)^2`, `\(-3\)²`.

* **Spanish** — where `brackets` is `false`, `-3^2`, `-3²`; where `brackets` is `true`, `\(-3\)^2`, `\(-3\)²`.

* **Italian** — where `brackets` is `false`, `-3^2`, `-3²`; where `brackets` is `true`, `\(-3\)^2`, `\(-3\)²`.

* **Japanese** — where `brackets` is `false`, `-3^2`, `-3²`; where `brackets` is `true`, `\(-3\)^2`, `\(-3\)²`.

```elixir
# where brackets is false
{:neg, {:pow, {:number, 3}, {:number, 2}}}

# where brackets is true
{:pow, {:number, -3}, {:number, 2}}
```

### `from_left`

Subtraction and division from the left, and powers from the right.

* `{operator}` is a `choice`: `[:sub, :div, :pow]`.

* **English** — where `operator` is `:sub`, `20 - 5 - 3`; where `operator` is `:div`, `100 / 5 / 2`; where `operator` is `:pow`, `2 ^ 3 ^ 2`.

* **German** — where `operator` is `:sub`, `20 - 5 - 3`; where `operator` is `:div`, `100 / 5 / 2`; where `operator` is `:pow`, `2 ^ 3 ^ 2`.

* **French** — where `operator` is `:sub`, `20 - 5 - 3`; where `operator` is `:div`, `100 / 5 / 2`; where `operator` is `:pow`, `2 ^ 3 ^ 2`.

* **Spanish** — where `operator` is `:sub`, `20 - 5 - 3`; where `operator` is `:div`, `100 / 5 / 2`; where `operator` is `:pow`, `2 ^ 3 ^ 2`.

* **Italian** — where `operator` is `:sub`, `20 - 5 - 3`; where `operator` is `:div`, `100 / 5 / 2`; where `operator` is `:pow`, `2 ^ 3 ^ 2`.

* **Japanese** — where `operator` is `:sub`, `20 - 5 - 3`; where `operator` is `:div`, `100 / 5 / 2`; where `operator` is `:pow`, `2 ^ 3 ^ 2`.

```elixir
# where operator is :sub
{:sub, {:sub, {:number, 20}, {:number, 5}}, {:number, 3}}

# where operator is :div
{:div, {:div, {:number, 100}, {:number, 5}}, {:number, 2}}

# where operator is :pow
{:pow, {:number, 2}, {:pow, {:number, 3}, {:number, 2}}}
```

### `share`

A share of a number, in words.

* `{share}` is a `choice`: `[{1, 2}, {1, 3}, {2, 3}, {1, 4}, ...]`.

* `{number}` is a `number`: `[60]`.

* **English** — where `share` is `{1, 2}`, `[a] half of {number}`; where `share` is `{1, 3}`, `(a|one) third of {number}`; where `share` is `{2, 3}`, `two thirds of {number}`; where `share` is `{1, 4}`, `(a|one) quarter of {number}`; where `share` is `{3, 4}`, `three quarters of {number}`.

* **German** — where `share` is `{1, 2}`, `[die] Hälfte von {number}`; where `share` is `{1, 3}`, `ein Drittel von {number}`; where `share` is `{2, 3}`, `zwei Drittel von {number}`; where `share` is `{1, 4}`, `ein Viertel von {number}`; where `share` is `{3, 4}`, `drei Viertel von {number}`.

* **French** — where `share` is `{1, 2}`, `[la] moitié de {number}`; where `share` is `{1, 3}`, `un tiers de {number}`; where `share` is `{2, 3}`, `deux tiers de {number}`; where `share` is `{1, 4}`, `un quart de {number}`; where `share` is `{3, 4}`, `trois quarts de {number}`.

* **Spanish** — where `share` is `{1, 2}`, `[la] mitad de {number}`; where `share` is `{1, 3}`, `un tercio de {number}`; where `share` is `{2, 3}`, `dos tercios de {number}`; where `share` is `{1, 4}`, `un cuarto de {number}`; where `share` is `{3, 4}`, `tres cuartos de {number}`.

* **Italian** — where `share` is `{1, 2}`, `[la] metà di {number}`; where `share` is `{1, 3}`, `un terzo di {number}`; where `share` is `{2, 3}`, `due terzi di {number}`; where `share` is `{1, 4}`, `un quarto di {number}`; where `share` is `{3, 4}`, `tre quarti di {number}`.

* **Japanese** — where `share` is `{1, 2}`, `{number}の半分`; where `share` is `{1, 3}`, `{number}の3分の1`; where `share` is `{2, 3}`, `{number}の3分の2`; where `share` is `{1, 4}`, `{number}の4分の1`; where `share` is `{3, 4}`, `{number}の4分の3`.

```elixir
# where share is {1, 2}
{:of, {:div, {:number, 1}, {:number, 2}}, {:slot, :number}}

# where share is {1, 3}
{:of, {:div, {:number, 1}, {:number, 3}}, {:slot, :number}}

# where share is {2, 3}
{:of, {:div, {:number, 2}, {:number, 3}}, {:slot, :number}}

# where share is {1, 4}
{:of, {:div, {:number, 1}, {:number, 4}}, {:slot, :number}}

# where share is {3, 4}
{:of, {:div, {:number, 3}, {:number, 4}}, {:slot, :number}}
```

### `percent`

A percentage.

* `{percent}` is a `percent`: `[5, 20, 12.5]`.

* **English** — `{percent}`.

* **German** — `{percent}`.

* **French** — `{percent}`.

* **Spanish** — `{percent}`.

* **Italian** — `{percent}`.

* **Japanese** — `{percent}`.

```elixir
{:slot, :percent}
```

### `percent_of`

A percentage of a number.

* `{percent}` is a `percent`: `[10, 12.5]`.

* `{number}` is a `number`: `[200, 1000]`.

* **English** — `{percent} of {number}`.

* **German** — `{percent} von {number}`.

* **French** — `{percent} de {number}`.

* **Spanish** — `[el] {percent} de {number}`.

* **Italian** — `[il] {percent} di {number}`.

* **Japanese** — `{number}の{percent}`.

```elixir
{:of, {:slot, :percent}, {:slot, :number}}
```

### `percent_in_words`

A percentage written with a word.

* `{number}` is a `number`: `[200]`.

* **English** — `(20|twenty) percent of {number}`.

* **German** — `(20|zwanzig) Prozent von {number}`.

* **French** — `(20|vingt) pour cent de {number}`.

* **Spanish** — `(20|veinte) por ciento de {number}`.

* **Italian** — `(20|venti) per cento di {number}`.

* **Japanese** — `{number}の20パーセント`.

```elixir
{:of, {:percent, 20}, {:slot, :number}}
```

### `percent_plus`

A number with a percentage added or taken away.

* `{number}` is a `number`: `[200]`.

* `{sign}` is a `choice`: `[:add, :sub]`.

* `{percent}` is a `percent`: `[10, 12.5]`.

* **English** — where `sign` is `:add`, `{number} + {percent}`; where `sign` is `:sub`, `{number} - {percent}`.

* **German** — where `sign` is `:add`, `{number} + {percent}`; where `sign` is `:sub`, `{number} - {percent}`.

* **French** — where `sign` is `:add`, `{number} + {percent}`; where `sign` is `:sub`, `{number} - {percent}`.

* **Spanish** — where `sign` is `:add`, `{number} + {percent}`; where `sign` is `:sub`, `{number} - {percent}`.

* **Italian** — where `sign` is `:add`, `{number} + {percent}`; where `sign` is `:sub`, `{number} - {percent}`.

* **Japanese** — where `sign` is `:add`, `{number} + {percent}`; where `sign` is `:sub`, `{number} - {percent}`.

```elixir
{{:slot, :sign}, {:slot, :number}, {:slot, :percent}}
```

### `percent_off`

A percentage left out of an amount, or put on it.

* `{side}` is a `choice`: `[:off, :on]`.

* `{percent}` is a `percent`: `[25]`.

* `{money}` is a `money`: `[EUR: 300]`.

* **English** — where `side` is `:off`, `{percent} off {money}`; where `side` is `:on`, `{percent} on {money}`.

* **German** — where `side` is `:off`, `{percent} Rabatt auf {money}`; where `side` is `:on`, `{percent} auf {money}`.

* **French** — where `side` is `:off`, `{percent} de (réduction|remise) sur {money}`; where `side` is `:on`, `{percent} sur {money}`.

* **Spanish** — where `side` is `:off`, `{percent} de descuento (en|sobre) {money}`; where `side` is `:on`, `{percent} sobre {money}`.

* **Italian** — where `side` is `:off`, `{percent} di sconto su {money}`; where `side` is `:on`, `{percent} su {money}`.

* **Japanese** — where `side` is `:off`, `{money}の{percent}(引き|オフ)`; where `side` is `:on`, `{money}の{percent}増し`.

```elixir
{{:slot, :side}, {:slot, :percent}, {:slot, :money}}
```

### `what_percent`

What percentage one number is of another.

* `{part}` is a `number`: `[20]`.

* `{whole}` is a `number`: `[200]`.

* **English** — `{part.digits} is what (%|percent) of {whole.digits}[?]`; `what (%|percent) of {whole.digits} is {part.digits}[?]`.

* **German** — `{part.digits} ist wie viel (%|Prozent) von {whole.digits}[?]`; `wie viel Prozent von {whole.digits} ist {part.digits}[?]`.

* **French** — `{part.digits} est quel (%|pourcentage) de {whole.digits}[?]`.

* **Spanish** — `{part.digits} es qué (%|porcentaje) de {whole.digits}[?]`; `qué porcentaje de {whole.digits} es {part.digits}[?]`.

* **Italian** — `{part.digits} è (che %|quale percentuale) di {whole.digits}[?]`; `(che|quale) percentuale di {whole.digits} è {part.digits}[?]`.

* **Japanese** — `{part.digits}は{whole.digits}の何(%|パーセント)[?]`.

```elixir
{:what_percent, :percent_of, {:slot, :part}, {:slot, :whole}}
```

### `whole_of_percent`

The number a percentage of which is given.

* `{part}` is a `number`: `[20]`.

* `{percent}` is a `percent`: `[10]`.

* **English** — `{part.digits} is {percent} of what[?]`.

* **German** — `{part.digits} ist {percent} von was[?]`; `{part.digits} sind {percent} von wie viel[?]`.

* **French** — `{part.digits} est {percent} de quoi[?]`; `{part.digits} est {percent} de combien[?]`.

* **Spanish** — `{part.digits} es [el] {percent} de qué[?]`; `{part.digits} es el {percent} de cuánto[?]`.

* **Italian** — `{part.digits} è [il] {percent} di (che cosa|quanto)[?]`.

* **Japanese** — `{part.digits}は何の{percent}[?]`; `{part.digits}はいくつの{percent}[?]`.

```elixir
{:whole, {:slot, :part}, {:slot, :percent}}
```

### `measure`

A quantity.

* `{measure}` is a `measure`: `[{1, "meter"}, {5, "meter"}, {1, "kilometer"}, {5, "kilometer"}, ...]`.

* **English** — `{measure}`.

* **German** — `{measure}`.

* **French** — `{measure}`.

* **Spanish** — `{measure}`.

* **Italian** — `{measure}`.

* **Japanese** — `{measure}`.

```elixir
{:slot, :measure}
```

### `length_of_time`

A length of time.

* `{length}` is a `length`: `[{1, :minute}, {3, :minute}, {1, :hour}, {3, :hour}, ...]`.

* **English** — `{length.alone}`.

* **German** — `{length.alone}`.

* **French** — `{length.alone}`.

* **Spanish** — `{length.alone}`.

* **Italian** — `{length.alone}`.

* **Japanese** — `{length.alone}`.

```elixir
{:slot, :length}
```

### `convert`

A quantity in another unit.

* `{pair}` is a `conversion`: `[{{5, "kilometer"}, "mile"}, {{10, "mile"}, "kilometer"}, {{...}, ...}, ...]`.

* **English** — `{pair.from} (in|to|as) {pair.to}`.

* **German** — `{pair.from} (in|zu) {pair.to}`.

* **French** — `{pair.from} en {pair.to}`.

* **Spanish** — `{pair.from} (en|a) {pair.to}`.

* **Italian** — `{pair.from} in {pair.to}`.

* **Japanese** — `{pair.from}を{pair.to}[(で|に)]`.

```elixir
{:slot, :pair}
```

### `add_measures`

Two quantities of one kind added, answered in the unit of the first.

* `{left}` is a `measure`: `[{5, "kilometer"}]`.

* `{right}` is a `measure`: `[{300, "meter"}]`.

* **English** — `{left} + {right}`.

* **German** — `{left} + {right}`.

* **French** — `{left} + {right}`.

* **Spanish** — `{left} + {right}`.

* **Italian** — `{left} + {right}`.

* **Japanese** — `{left} + {right}`.

```elixir
{:add, {:slot, :left}, {:slot, :right}}
```

### `add_lengths`

Two lengths of time added.

* `{left}` is a `length`: `[{2, :hour}]`.

* `{right}` is a `length`: `[{30, :minute}]`.

* **English** — `{left} + {right}`.

* **German** — `{left} + {right}`.

* **French** — `{left} + {right}`.

* **Spanish** — `{left} + {right}`.

* **Italian** — `{left} + {right}`.

* **Japanese** — `{left} + {right}`.

```elixir
{:add, {:slot, :left}, {:slot, :right}}
```

### `mixed_lengths`

A length of time in two units.

* **English** — `2 hours [and] 30 minutes`; `two and a half hours`; `2h 30m`.

* **German** — `2 Stunden [und] 30 Minuten`; `zweieinhalb Stunden`; `2 Std. 30 Min.`.

* **French** — `2 heures [et] 30 minutes`; `deux heures et demie`; `2 h 30 min`.

* **Spanish** — `2 horas [y] 30 minutos`; `dos horas y media`; `2 h 30 min`.

* **Italian** — `2 ore [e] 30 minuti`; `due ore e mezza`; `2 h 30 min`.

* **Japanese** — `2時間30分`; `2時間半`.

```elixir
{:quantity, 2.5, "hour"}
```

### `scaled_measure`

A quantity multiplied or divided by a number.

* `{operator}` is a `choice`: `[:mul, :div]`.

* `{measure}` is a `measure`: `[{12, "kilogram"}]`.

* `{number}` is a `number`: `[3]`.

* **English** — where `operator` is `:mul`, `{measure} * {number}`; where `operator` is `:div`, `{measure} / {number}`.

* **German** — where `operator` is `:mul`, `{measure} * {number}`; where `operator` is `:div`, `{measure} / {number}`.

* **French** — where `operator` is `:mul`, `{measure} * {number}`; where `operator` is `:div`, `{measure} / {number}`.

* **Spanish** — where `operator` is `:mul`, `{measure} * {number}`; where `operator` is `:div`, `{measure} / {number}`.

* **Italian** — where `operator` is `:mul`, `{measure} * {number}`; where `operator` is `:div`, `{measure} / {number}`.

* **Japanese** — where `operator` is `:mul`, `{measure} * {number}`; where `operator` is `:div`, `{measure} / {number}`.

```elixir
{{:slot, :operator}, {:slot, :measure}, {:slot, :number}}
```

### `local_units`

A quantity in the units of the reader's country.

* `{measure}` is a `measure`: `[{42, "kilometer"}]`.

* **English** — `{measure} in (local|preferred) units`.

* **German** — `{measure} in (lokalen|bevorzugten) Einheiten`.

* **French** — `{measure} en unités (locales|préférées)`.

* **Spanish** — `{measure} en unidades (locales|preferidas)`.

* **Italian** — `{measure} in unità (locali|preferite)`.

* **Japanese** — `{measure}を(現地|優先)単位で`.

```elixir
{:convert, {:slot, :measure}, {:preferred, :default}}
```

### `feet_and_inches`

A height or a length in feet and inches.

* **English** — `5'3" in cm`; `5 ft 3 in in cm`; `5 feet 3 inches in centimeters`.

* **German** — `5'3" in cm`.

* **French** — `5'3" en cm`.

* **Spanish** — `5'3" en cm`.

* **Italian** — `5'3" in cm`.

* **Japanese** — `5'3" をcmで`; `5フィート3インチをセンチで`.

```elixir
{:convert, {:quantity, 5.25, "foot"}, {:unit, "centimeter"}}
```

### `money_by_code_in_small_letters`

An amount by the code of its currency, however it is written.

* **English** — `20 (EUR|eur)`.

* **German** — `20 (EUR|eur)`.

* **French** — `20 (EUR|eur)`.

* **Spanish** — `20 (EUR|eur)`.

* **Italian** — `20 (EUR|eur)`.

* **Japanese** — `20 (EUR|eur)`.

```elixir
{:money, :EUR, 20}
```

### `money_in_currency`

An amount of money in another currency, which needs a rate of exchange.

* `{money}` is a `money`: `[EUR: 20]`.

* **English** — `{money} (in|to) (USD|dollars)`.

* **German** — `{money} in (USD|Dollar)`.

* **French** — `{money} en (USD|dollars)`.

* **Spanish** — `{money} (en|a) (USD|dólares)`.

* **Italian** — `{money} in (USD|dollari)`.

* **Japanese** — `{money}を(USD|ドル)で`.

```elixir
{:convert, {:slot, :money}, {:currency, :USD}}
```

### `rate`

An amount for each hour, day or other unit.

* `{money}` is a `money`: `[EUR: 20]`.

* `{unit}` is a `unit`: `[:hour, :day, :week, :month, :year]`.

* **English** — `{money}/{unit}`; `{money} per {unit}`; `{money} (a|an) {unit}`.

* **German** — `{money}/{unit}`; `{money} pro {unit}`.

* **French** — `{money}/{unit}`; `{money} par {unit}`.

* **Spanish** — `{money}/{unit}`; `{money} por {unit}`.

* **Italian** — `{money}/{unit}`; `{money} per {unit}`.

* **Japanese** — `{money}/{unit}`.

```elixir
{:div, {:slot, :money}, {:unit, {:slot, :unit}}}
```

### `time_at_rate`

A length of time at a price for each unit of it.

* `{length}` is a `length`: `[{8, :hour}]`.

* `{money}` is a `money`: `[EUR: 20]`.

* **English** — `{length} at {money}/hour`; `{length} at {money} (an|per) hour`.

* **German** — `{length} (zu|à) {money}/Stunde`; `{length} zu {money} pro Stunde`.

* **French** — `{length} à {money}/heure`; `{length} à {money} (par heure|l'heure)`.

* **Spanish** — `{length} a {money}/hora`; `{length} a {money} (por hora|la hora)`.

* **Italian** — `{length} a {money}/ora`; `{length} a {money} (per ora|all'ora)`.

* **Japanese** — `{length}で1時間{money}`; `{length} @ {money}/時間`.

```elixir
{:at_price, {:slot, :length}, {:div, {:slot, :money}, {:unit, "hour"}}}
```

### `things_at_price`

A number of things at a price for each.

* `{money}` is a `money`: `[EUR: 12]`.

* **English** — `3 tickets at {money}`; `3 tickets at {money} each`.

* **German** — `3 Tickets (zu|à) {money}`; `3 Tickets zu je {money}`.

* **French** — `3 billets à {money}`; `3 billets à {money} chacun`.

* **Spanish** — `3 entradas a {money}`; `3 entradas a {money} cada una`.

* **Italian** — `3 biglietti a {money}`; `3 biglietti a {money} ciascuno`.

* **Japanese** — `チケット3枚 @ {money}`.

```elixir
{:at_price, {:number, 3}, {:slot, :money}}
```

### `rate_times_length`

A rate multiplied by a length of time.

* `{money}` is a `money`: `[EUR: 20]`.

* `{length}` is a `length`: `[{8, :hour}]`.

* **English** — `{money}/hour * {length}`.

* **German** — `{money}/Stunde * {length}`.

* **French** — `{money}/heure * {length}`.

* **Spanish** — `{money}/hora * {length}`.

* **Italian** — `{money}/ora * {length}`.

* **Japanese** — `{money}/時間 * {length}`.

```elixir
{:mul, {:div, {:slot, :money}, {:unit, "hour"}}, {:slot, :length}}
```

### `money`

An amount of money.

* `{money}` is a `money`: `[EUR: 20, EUR: 1500, USD: 20, USD: 1500, JPY: 20, JPY: 1500, EUR: 12.5, USD: 1234.5]`.

* **English** — `{money}`.

* **German** — `{money}`.

* **French** — `{money}`.

* **Spanish** — `{money}`.

* **Italian** — `{money}`.

* **Japanese** — `{money}`.

```elixir
{:slot, :money}
```

### `money_sum`

Two amounts of money added or subtracted.

* `{operator}` is a `choice`: `[:add, :sub]`.

* `{left}` is a `money`: `[EUR: 1500]`.

* `{right}` is a `money`: `[EUR: 20]`.

* **English** — where `operator` is `:add`, `{left} + {right}`; where `operator` is `:sub`, `{left} - {right}`.

* **German** — where `operator` is `:add`, `{left} + {right}`; where `operator` is `:sub`, `{left} - {right}`.

* **French** — where `operator` is `:add`, `{left} + {right}`; where `operator` is `:sub`, `{left} - {right}`.

* **Spanish** — where `operator` is `:add`, `{left} + {right}`; where `operator` is `:sub`, `{left} - {right}`.

* **Italian** — where `operator` is `:add`, `{left} + {right}`; where `operator` is `:sub`, `{left} - {right}`.

* **Japanese** — where `operator` is `:add`, `{left} + {right}`; where `operator` is `:sub`, `{left} - {right}`.

```elixir
{{:slot, :operator}, {:slot, :left}, {:slot, :right}}
```

### `money_scaled`

An amount of money multiplied or divided.

* `{operator}` is a `choice`: `[:mul, :div]`.

* `{money}` is a `money`: `[EUR: 1500]`.

* `{number}` is a `number`: `[3]`.

* **English** — where `operator` is `:mul`, `{money} * {number}`; where `operator` is `:div`, `{money} / {number}`.

* **German** — where `operator` is `:mul`, `{money} * {number}`; where `operator` is `:div`, `{money} / {number}`.

* **French** — where `operator` is `:mul`, `{money} * {number}`; where `operator` is `:div`, `{money} / {number}`.

* **Spanish** — where `operator` is `:mul`, `{money} * {number}`; where `operator` is `:div`, `{money} / {number}`.

* **Italian** — where `operator` is `:mul`, `{money} * {number}`; where `operator` is `:div`, `{money} / {number}`.

* **Japanese** — where `operator` is `:mul`, `{money} * {number}`; where `operator` is `:div`, `{money} / {number}`.

```elixir
{{:slot, :operator}, {:slot, :money}, {:slot, :number}}
```

### `money_and_percent`

An amount of money with a percentage of it, added or taken away.

* `{operator}` is a `choice`: `[:add, :sub]`.

* `{money}` is a `money`: `[EUR: 80]`.

* `{percent}` is a `percent`: `[15]`.

* **English** — where `operator` is `:add`, `{money} + {percent}`; where `operator` is `:sub`, `{money} - {percent}`.

* **German** — where `operator` is `:add`, `{money} + {percent}`; where `operator` is `:sub`, `{money} - {percent}`.

* **French** — where `operator` is `:add`, `{money} + {percent}`; where `operator` is `:sub`, `{money} - {percent}`.

* **Spanish** — where `operator` is `:add`, `{money} + {percent}`; where `operator` is `:sub`, `{money} - {percent}`.

* **Italian** — where `operator` is `:add`, `{money} + {percent}`; where `operator` is `:sub`, `{money} - {percent}`.

* **Japanese** — where `operator` is `:add`, `{money} + {percent}`; where `operator` is `:sub`, `{money} - {percent}`.

```elixir
{{:slot, :operator}, {:slot, :money}, {:slot, :percent}}
```

### `percent_of_money`

A percentage of an amount of money.

* `{percent}` is a `percent`: `[15]`.

* `{money}` is a `money`: `[EUR: 80]`.

* **English** — `{percent} of {money}`.

* **German** — `{percent} von {money}`.

* **French** — `{percent} de {money}`.

* **Spanish** — `[el] {percent} de {money}`.

* **Italian** — `[il] {percent} di {money}`.

* **Japanese** — `{money}の{percent}`.

```elixir
{:of, {:slot, :percent}, {:slot, :money}}
```

### `interest`

The interest on an amount over some years, compounded yearly.

* `{money}` is a `money`: `[EUR: 1000]`.

* `{length}` is a `length`: `[{3, :year}]`.

* `{percent}` is a `percent`: `[7]`.

* **English** — `interest on {money.main} (for|over|after) {length} (at|@) {percent}`.

* **German** — `Zinsen auf {money.main} für {length} zu {percent}`.

* **French** — `intérêts sur {money.main} pendant {length} à {percent}`.

* **Spanish** — `interés sobre {money.main} durante {length} al {percent}`.

* **Italian** — `interessi su {money.main} per {length} al {percent}`.

* **Japanese** — `{money.main}の{length}後の利息 {percent}`.

```elixir
{:finance, :interest,
 %{
   compounding: :annually,
   principal: {:slot, :money},
   rate: {:slot, :percent},
   years: {:number, 3}
 }}
```

### `future_value`

An amount after some years at a rate, compounded yearly.

* `{money}` is a `money`: `[EUR: 1000]`.

* `{length}` is a `length`: `[{3, :year}]`.

* `{percent}` is a `percent`: `[7]`.

* **English** — `{money.main} (after|for|over) {length} (at|@) {percent}`.

* **German** — `{money.main} nach {length.dative} zu {percent}`.

* **French** — `{money.main} après {length} à {percent}`.

* **Spanish** — `{money.main} después de {length} al {percent}`.

* **Italian** — `{money.main} dopo {length} al {percent}`.

* **Japanese** — `{money.main} {length}後 {percent}`.

```elixir
{:finance, :future_value,
 %{
   compounding: :annually,
   principal: {:slot, :money},
   rate: {:slot, :percent},
   years: {:number, 3}
 }}
```

### `repayment`

What is paid back each month on a loan.

* `{money}` is a `money`: `[EUR: 10000]`.

* `{length}` is a `length`: `[{6, :year}]`.

* `{percent}` is a `percent`: `[6]`.

* **English** — `monthly (repayment|payment) on {money.main} over {length} (at|@) {percent}`; `monthly payment on a {money.main} (loan|mortgage) over {length} at {percent}`.

* **German** — `monatliche Rate für {money.main} über {length} zu {percent}`.

* **French** — `mensualité de {money.main} sur {length} à {percent}`.

* **Spanish** — `cuota mensual de {money.main} durante {length} al {percent}`.

* **Italian** — `rata mensile di {money.main} per {length} al {percent}`.

* **Japanese** — `{money.main} {length} {percent} 毎月の返済`.

```elixir
{:finance, :repayment,
 %{
   compounding: :annually,
   frequency: :monthly,
   principal: {:slot, :money},
   rate: {:slot, :percent},
   years: {:number, 6}
 }}
```

### `more_after_a_tip`

A sum that goes on after the name of a percentage.

* **English** — `€90 with a 20% tip plus €5`; `€90 + 20% tip plus €5`.

* **German** — `90 € plus 20 % Trinkgeld plus 5 €`.

* **French** — `90 € plus 20 % de pourboire plus 5 €`.

* **Spanish** — `90 € más 20 % de propina más 5 €`.

* **Italian** — `90 € più 20% di mancia più 5 €`.

* **Japanese** — not said: puts the verb last.

```elixir
{:add, {:add, {:money, :EUR, 90}, {:percent, 20}}, {:money, :EUR, 5}}
```

### `price_of_so_many`

So many things at a price, with the price first.

* **English** — not said: has the count first.

* **German** — not said: has the count first.

* **French** — not said: has the count first.

* **Spanish** — not said: has the count first.

* **Italian** — not said: has the count first.

* **Japanese** — `450円が3個`; `450円で3個`; `りんご450円が3個`.

```elixir
{:mul, {:money, :JPY, 450}, {:number, 3}}
```

### `per_thing`

A price for each of something, and how many of it there are.

* **English** — `€10(/| per | a )ticket for 3 tickets`; `€10(/| per )ticket (×|*) 3`.

* **German** — `10 €(/| pro )Karte für 3 Karten`; `10 € pro Karte × 3`.

* **French** — `10 €(/| par )billet pour 3 billets`; `10 € par billet × 3`.

* **Spanish** — `10 €(/| por )entrada para 3 entradas`; `10 € por entrada × 3`.

* **Italian** — `10 €(/| per )biglietto per 3 biglietti`; `10 € per biglietto × 3`.

* **Japanese** — not said: has the count first.

```elixir
{:mul, {:money, :EUR, 10}, {:number, 3}}
```

### `article_and_amount`

An amount with an article, taken from another or added to it.

* **English** — `€80 (less|minus) (a|the) €15 voucher`.

* **German** — `80 € (minus|abzüglich) (ein|den) 15 € Gutschein`.

* **French** — `80 € moins (un|le) 15 €`.

* **Spanish** — `80 € menos (un|el) 15 €`.

* **Italian** — `80 € meno (un|il) 15 €`.

* **Japanese** — not said: has no articles.

```elixir
{:sub, {:money, :EUR, 80}, {:money, :EUR, 15}}
```

### `monthly_for_months`

A price for each of an abbreviated length of time.

* **English** — `€10/mo for 24 months`; `€10 (per|a) mo for 24 mos`.

* **German** — `10 €/(Mon|Mon.|Mt.) für 24 Monate`.

* **French** — not said: writes the whole word.

* **Spanish** — not said: writes the whole word.

* **Italian** — not said: writes the whole word.

* **Japanese** — not said: writes the whole word.

```elixir
{:mul, {:div, {:money, :EUR, 10}, {:unit, "month"}}, {:quantity, 24, "month"}}
```

### `hours_each_week`

Hours worked each week for some weeks.

* **English** — `40 hours a week for 6 weeks`.

* **German** — `40 Stunden pro Woche für 6 Wochen`.

* **French** — `40 heures par semaine pendant 6 semaines`.

* **Spanish** — `40 horas a la semana durante 6 semanas`.

* **Italian** — `40 ore alla settimana per 6 settimane`.

* **Japanese** — `週40時間(で|×)6週間`.

```elixir
{:mul, {:div, {:quantity, 40, "hour"}, {:unit, "week"}}, {:quantity, 6, "week"}}
```

### `amount_doubled`

Twice an amount.

* **English** — `€45 doubled`.

* **German** — `45 € verdoppelt`.

* **French** — `45 € doublé`.

* **Spanish** — `45 € (duplicado|doblado)`.

* **Italian** — `45 € raddoppiati`.

* **Japanese** — `45ユーロの倍`.

```elixir
{:mul, {:money, :EUR, 45}, {:number, 2}}
```

### `amount_halved`

Half of an amount.

* **English** — `€45 (halved|in half)`.

* **German** — `45 € halbiert`.

* **French** — `45 € en deux`.

* **Spanish** — `45 € a la mitad`.

* **Italian** — `45 € (dimezzati|a metà)`.

* **Japanese** — `45ユーロを半分に`.

```elixir
{:mul, {:money, :EUR, 45}, {:number, 0.5}}
```

### `shared_in_words`

An amount shared, with how many said in words.

* **English** — `€90 split (into three|three ways|between three people)`.

* **German** — `90 € geteilt durch drei [Personen]`.

* **French** — `90 € partagés en trois`.

* **Spanish** — `90 € repartidos en tres`.

* **Italian** — `90 € divisi in tre`.

* **Japanese** — `90ユーロを三等分`.

```elixir
{:div, {:money, :EUR, 90}, {:number, 3}}
```

### `overtime_rate`

An amount at one and a half times.

* **English** — `time and a half (on|at) €20`.

* **German** — not said: 1,5 × 20 €, as in the rule for products.

* **French** — not said: 1,5 × 20 €, as in the rule for products.

* **Spanish** — not said: 1,5 × 20 €, as in the rule for products.

* **Italian** — not said: 1,5 × 20 €, as in the rule for products.

* **Japanese** — not said: 20ユーロの1.5倍, as in the rule for multiples.

```elixir
{:mul, {:number, 1.5}, {:money, :EUR, 20}}
```

### `price_each_for`

A price for each of some people.

* **English** — `€240 each for 4 people`.

* **German** — `je 240 € für 4 Personen`.

* **French** — `240 € chacun pour 4 personnes`.

* **Spanish** — `240 € cada uno para 4 personas`.

* **Italian** — `240 € ciascuno per 4 persone`.

* **Japanese** — `1人240ユーロで4人`.

```elixir
{:mul, {:money, :EUR, 240}, {:number, 4}}
```

### `money_by_rate`

How long money lasts at so much an hour.

* **English** — `€1000 / €20/hour`; `€1000 / €20 (per|an) hour`.

* **German** — `1000 € / 20 €/Std.`.

* **French** — `1000 € / 20 €/h`.

* **Spanish** — `1000 € / 20 €/h`.

* **Italian** — `1000 € / 20 €/h`.

* **Japanese** — `1000ユーロ÷時給20ユーロ`; `€1000 ÷ €20/時間`.

```elixir
{:div, {:money, :EUR, 1000}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `distance_by_speed`

How long a distance takes at a speed.

* **English** — `300 km / 100 km/h`; `300 km / 100 km per hour`.

* **German** — `300 km / 100 km/h`.

* **French** — `300 km / 100 km/h`.

* **Spanish** — `300 km / 100 km/h`.

* **Italian** — `300 km / 100 km/h`.

* **Japanese** — `300km÷(100km/h|時速100km)`.

```elixir
{:div, {:quantity, 300, "kilometer"}, {:div, {:quantity, 100, "kilometer"}, {:unit, "hour"}}}
```

### `priced_things_counted`

So many of a thing at its price.

* **English** — not said: 3 apples at €2, as in the rule for an amount at a price.

* **German** — not said: 3 Äpfel zu je 2 €, as in the rule for an amount at a price.

* **French** — not said: 3 pommes à 2 €, as in the rule for an amount at a price.

* **Spanish** — not said: 3 manzanas a 2 €, as in the rule for an amount at a price.

* **Italian** — not said: 3 mele a 2 €, as in the rule for an amount at a price.

* **Japanese** — `2ユーロの(りんご|パン)[を]3個`.

```elixir
{:mul, {:money, :EUR, 2}, {:number, 3}}
```

### `price_a_head`

What each of some people pays.

* **English** — `€300 for 12 people per person`.

* **German** — `300 € für 12 Personen pro Person`.

* **French** — `300 € pour 12 personnes par personne`.

* **Spanish** — `300 € para 12 personas por persona`.

* **Italian** — `300 € per 12 persone a persona`.

* **Japanese** — not said: 300ユーロを12人で割る, as in the rule for sharing.

```elixir
{:div, {:money, :EUR, 300}, {:number, 12}}
```

### `times_a_week`

How many times in each week.

* **English** — `(3|three) times a week`.

* **German** — `(3|drei) Mal pro Woche`.

* **French** — `(3|trois) fois par semaine`.

* **Spanish** — `(3|tres) veces (por|a la) semana`.

* **Italian** — `(3|tre) volte (a|alla) settimana`.

* **Japanese** — not said: refused, as `週に3回`.

```elixir
{:div, {:number, 3}, {:unit, "week"}}
```

### `amount_times_a_day`

An amount that is taken some times in each day.

* **English** — `500 mg (twice|2 times|two times) a day`; `500 mg twice daily`.

* **German** — `500 mg (zweimal|2 Mal) am Tag`; `500 mg zweimal täglich`.

* **French** — `500 mg (deux|2) fois par jour`.

* **Spanish** — `500 mg (dos|2) veces al día`.

* **Italian** — `500 mg (due|2) volte al giorno`.

* **Japanese** — `500mgを1日2回`; `500mgを毎日2回`.

```elixir
{:div, {:mul, {:quantity, 500, "milligram"}, {:number, 2}}, {:unit, "day"}}
```

### `shared_by_people`

An amount shared by some people.

* **English** — `split €90 between (3|three) [people]`; `€90 split between (3|three) [people]`; `share €90 between (3|three)`.

* **German** — `90 € geteilt durch (3|drei)`.

* **French** — `(partager|diviser) 90 € entre (3|trois)`; `90 € partagés entre (3|trois)`.

* **Spanish** — `dividir 90 € entre (3|tres)`.

* **Italian** — `dividere 90 € (tra|fra) (3|tre)`.

* **Japanese** — `90ユーロを3人で割る`.

```elixir
{:div, {:money, :EUR, 90}, {:number, 3}}
```

### `priced_notes`

How many of what has its price before it.

* **English** — `(3|three) €20 (notes|tickets)`.

* **German** — not said: as `3 Scheine zu 20 €`.

* **French** — not said: as `3 billets à 20 €`.

* **Spanish** — not said: as `3 billetes a 20 €`.

* **Italian** — not said: as `3 biglietti a 20 €`.

* **Japanese** — not said: as `20ユーロのチケット3枚`.

```elixir
{:mul, {:number, 3}, {:money, :EUR, 20}}
```

### `rate_changed`

A rate with a percentage of it added or taken away.

* **English** — `€20/hour + 20%`.

* **German** — `20 €/Stunde + 20 %`.

* **French** — `20 €/heure + 20 %`.

* **Spanish** — `20 €/hora + 20 %`.

* **Italian** — `20 €/ora + 20%`.

* **Japanese** — `時給20ユーロ+20%`.

```elixir
{:add, {:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:percent, 20}}
```

### `rate_part`

A percentage of a rate.

* **English** — `20% of €20/hour`.

* **German** — `20 % von 20 €/Stunde`.

* **French** — `20 % de 20 €/heure`.

* **Spanish** — `20 % de 20 €/hora`.

* **Italian** — `20% di 20 €/ora`.

* **Japanese** — `時給20ユーロの20%`.

```elixir
{:of, {:percent, 20}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `rate_divided`

A rate divided by a number.

* **English** — `€20/hour / 2`.

* **German** — `20 €/Stunde / 2`.

* **French** — `20 €/heure / 2`.

* **Spanish** — `20 €/hora / 2`.

* **Italian** — `20 €/ora / 2`.

* **Japanese** — `時給20ユーロ÷2`.

```elixir
{:div, {:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:number, 2}}
```

### `rates_apart`

How far one rate is from another.

* **English** — `€30/hour - €20/hour`.

* **German** — `30 €/Stunde - 20 €/Stunde`.

* **French** — `30 €/heure - 20 €/heure`.

* **Spanish** — `30 €/hora - 20 €/hora`.

* **Italian** — `30 €/ora - 20 €/ora`.

* **Japanese** — `時給30ユーロ-時給20ユーロ`.

```elixir
{:sub, {:div, {:money, :EUR, 30}, {:unit, "hour"}}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `rates_compared`

How many times one rate is another.

* **English** — `€30/hour / €20/hour`.

* **German** — `30 €/Stunde / 20 €/Stunde`.

* **French** — `30 €/heure / 20 €/heure`.

* **Spanish** — `30 €/hora / 20 €/hora`.

* **Italian** — `30 €/ora / 20 €/ora`.

* **Japanese** — `時給30ユーロ÷時給20ユーロ`.

```elixir
{:div, {:div, {:money, :EUR, 30}, {:unit, "hour"}}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `noted_amount`

An amount with when, where or what it was for.

* **English** — `[dinner] €45 at 8pm`; `[train] €45 on June 5`; `taxi €45 (from the station|to the airport)`; `€45 (at the bar|for petrol)`; `dinner for 2 €45`; `dinner €45, Paris`.

* **German** — `[Abendessen] 45 € um 20 Uhr`; `[Zug] 45 € am 5. Juni`; `Taxi 45 € (vom Bahnhof|zum Flughafen)`.

* **French** — `dîner 45 € à 20h`; `[train] 45 € le 5 juin`; `taxi 45 € (de la gare|depuis la gare)`.

* **Spanish** — `cena 45 € a las 20:00`; `[tren] 45 € el 5 de junio`; `taxi 45 € (desde la estación|al aeropuerto)`; `cena 45 € sin vino`.

* **Italian** — `cena 45 € alle 20:00`; `[treno] 45 € il 5 giugno`; `taxi 45 € (dalla stazione|all'aeroporto)`; `cena 45 € senza vino`.

* **Japanese** — `20時に夕食45ユーロ`; `6月5日の電車45ユーロ`; `駅からタクシー45ユーロ`.

```elixir
{:money, :EUR, 45}
```

### `noted_length`

How far or how heavy, with when or where.

* **English** — `[run] 5 km at 7pm`; `5 km (run at 7am|before breakfast|on June 5)`.

* **German** — `5 km (um 19 Uhr|am 5. Juni)`.

* **French** — `5 km (le 5 juin|dans le parc)`.

* **Spanish** — `5 km (el 5 de junio|en el parque)`.

* **Italian** — `5 km (il 5 giugno|nel parco)`.

* **Japanese** — `6月5日に5km`.

```elixir
{:quantity, 5, "kilometer"}
```

### `hours_a_week`

How long in each day or week.

* **English** — `8 hours a week`.

* **German** — `8 Stunden (pro|in der) Woche`.

* **French** — `8 heures par semaine`.

* **Spanish** — `8 horas (a la|por) semana`.

* **Italian** — `8 ore (a|alla) settimana`.

* **Japanese** — `週8時間`.

```elixir
{:div, {:quantity, 8, "hour"}, {:unit, "week"}}
```

### `minutes_a_day_for_a_month`

A length of time in each day over a month, by the mean month.

* **English** — `20 minutes a day for (1|a) month`.

* **German** — `20 Minuten am Tag für (1|einen) Monat`.

* **French** — `20 minutes par jour pendant (1|un) mois`.

* **Spanish** — `20 minutos al día durante (1|un) mes`.

* **Italian** — `20 minuti al giorno per (1|un) mese`.

* **Japanese** — `1日20分で1か月`.

```elixir
{:mul, {:div, {:quantity, 20, "minute"}, {:unit, "day"}}, {:quantity, 1, "month"}}
```

### `liters_a_day_for_days`

An amount in each day over a longer time.

* **English** — `2 liters a day for 10 days`.

* **German** — `2 Liter am Tag für 10 Tage`.

* **French** — `2 litres par jour pendant 10 jours`.

* **Spanish** — `2 litros al día durante 10 días`.

* **Italian** — `2 litri al giorno per 10 giorni`.

* **Japanese** — `1日2リットルで10日`.

```elixir
{:mul, {:div, {:quantity, 2, "liter"}, {:unit, "day"}}, {:quantity, 10, "day"}}
```

### `lengths_of_time_lasting`

A length of time, with the word for lasting that Japanese has.

* **English** — `90 minutes`.

* **German** — `90 Minuten`.

* **French** — `90 minutes`.

* **Spanish** — `90 minutos`.

* **Italian** — `90 minuti`.

* **Japanese** — `90分間[の会議]`; `会議は90分間`.

```elixir
{:quantity, 90, "minute"}
```

### `months_lasting`

Months, with the word for lasting that Japanese has.

* **English** — `3 months`.

* **German** — `3 Monate`.

* **French** — `3 mois`.

* **Spanish** — `3 meses`.

* **Italian** — `3 mesi`.

* **Japanese** — `3(か月間|ヶ月間|カ月間|ヵ月間)`.

```elixir
{:quantity, 3, "month"}
```

### `every_month`

An amount every month.

* **English** — `[rent] €30 (every|each) month`; `every month €30`.

* **German** — `[Miete] 30 € (jeden Monat|alle Monate)`; `jeden Monat 30 €`.

* **French** — `[loyer] 30 € (chaque mois|tous les mois)`; `chaque mois 30 €`.

* **Spanish** — `[alquiler] 30 € (cada mes|todos los meses)`; `cada mes 30 €`.

* **Italian** — `[affitto] 30 € (ogni mese|tutti i mesi)`; `ogni mese 30 €`.

* **Japanese** — `毎月30ユーロ`; `30ユーロ毎月`.

```elixir
{:div, {:money, :EUR, 30}, {:unit, "month"}}
```

### `every_month_for_a_year`

An amount every month, over a year.

* **English** — `€45 (every|each) month for a year`.

* **German** — `45 € jeden Monat für ein Jahr`.

* **French** — `45 € chaque mois pendant un an`.

* **Spanish** — `45 € cada mes durante un año`.

* **Italian** — `45 € ogni mese per un anno`.

* **Japanese** — `毎月45ユーロで1年`.

```elixir
{:mul, {:div, {:money, :EUR, 45}, {:unit, "month"}}, {:quantity, 1, "year"}}
```

### `distance_every_day`

A distance every day.

* **English** — `5 km every day`; `every day 5 km`.

* **German** — `5 km jeden Tag`; `jeden Tag 5 km`.

* **French** — `5 km (chaque jour|tous les jours)`.

* **Spanish** — `5 km (cada día|todos los días)`.

* **Italian** — `5 km (ogni giorno|tutti i giorni)`.

* **Japanese** — `毎日5km`.

```elixir
{:div, {:quantity, 5, "kilometer"}, {:unit, "day"}}
```

### `rate_asked_by_month`

What an amount a day comes to in a month, in a question.

* **English** — `(what is|how much is) €20/day per month`; `what is €20/day in €/month`.

* **German** — `was sind 20 €/Tag (pro|im) Monat`.

* **French** — `combien font 20 €/jour par mois`.

* **Spanish** — `cuánto son 20 €/día (al|por) mes`.

* **Italian** — `quanto sono 20 €/giorno al mese`.

* **Japanese** — not said: asks it after the rate, as a rate of its own.

```elixir
{:convert, {:div, {:money, :EUR, 20}, {:unit, "day"}},
 {:div, {:currency, :EUR}, {:unit, "month"}}}
```

### `rate_then_by_month`

An amount a day, and what it comes to in a month.

* **English** — `€20/day is how much a month`.

* **German** — not said: asks it before the rate.

* **French** — not said: asks it before the rate.

* **Spanish** — not said: asks it before the rate.

* **Italian** — not said: asks it before the rate.

* **Japanese** — `20ユーロ/日は月にいくら`; `1日20ユーロは月(に|で|)いくら`.

```elixir
{:per, {:div, {:money, :EUR, 20}, {:unit, "day"}}, "month"}
```

### `numbered_thing`

The price of a thing that has a number.

* **English** — `item #3 €20`.

* **German** — not said: writes the number after `Nr.`.

* **French** — `article n° 3 20 €`.

* **Spanish** — `artículo n.º 3 20 €`.

* **Italian** — `articolo n. 3 20 €`.

* **Japanese** — not said: writes the number after `第`.

```elixir
{:money, :EUR, 20}
```

### `halved_in_words`

An amount shared by two, with nobody named.

* **English** — `split €90 in (2|two)`; `€90 (between|among) (2|two)`; `cut €90 in two`.

* **German** — `90 € auf (2|zwei) aufteilen`; `90 € durch (2|zwei) teilen`.

* **French** — `90 € entre (2|deux)`; `partager 90 € en (2|deux)`.

* **Spanish** — `90 € entre (2|dos)`; `90 € dividido en (2|dos)`.

* **Italian** — `90 € diviso (2|due)`; `90 € diviso in (2|due)`.

* **Japanese** — `90ユーロを(2|二)人で割る`.

```elixir
{:div, {:money, :EUR, 90}, {:number, 2}}
```

## Arithmetic

Remainders, factorials, parts of a whole and products with no sign.

### `remainder`

What is left when one number is divided by another.

* **English** — `10 (mod|modulo) 3`; `[the] remainder of 10 (divided by|/|÷) 3`.

* **German** — `10 (mod|modulo) 3`; `[der] Rest von 10 (geteilt durch|durch|÷) 3`.

* **French** — `10 (mod|modulo) 3`; `[le] reste de 10 (divisé par|÷) 3`.

* **Spanish** — `10 (mod|módulo) 3`; `[el] resto de 10 (dividido por|entre|÷) 3`.

* **Italian** — `10 (mod|modulo) 3`; `[il] resto di 10 (diviso|diviso per|÷) 3`.

* **Japanese** — `10 mod 3`; `10÷3の余り`.

```elixir
{:mod, {:number, 10}, {:number, 3}}
```

### `remainder_of_a_negative`

The remainder of a negative number, which has the sign of what it is divided by.

* **English** — `-7 mod 3`.

* **German** — `-7 mod 3`.

* **French** — `-7 mod 3`.

* **Spanish** — `-7 mod 3`.

* **Italian** — `-7 mod 3`.

* **Japanese** — `-7 mod 3`.

```elixir
{:mod, {:number, -7}, {:number, 3}}
```

### `remainder_in_a_sum`

A remainder is taken before a sum is made.

* **English** — `20 + 10 mod 3`.

* **German** — `20 + 10 mod 3`.

* **French** — `20 + 10 mod 3`.

* **Spanish** — `20 + 10 mod 3`.

* **Italian** — `20 + 10 mod 3`.

* **Japanese** — `20 + 10 mod 3`.

```elixir
{:add, {:number, 20}, {:mod, {:number, 10}, {:number, 3}}}
```

### `factorial`

The product of the numbers up to one.

* **English** — `5!`; `5 factorial`; `[the] factorial of 5`.

* **German** — `5!`; `5 Fakultät`; `[die] Fakultät von 5`.

* **French** — `5!`; `[la] factorielle de 5`; `factorielle 5`.

* **Spanish** — `5!`; `5 factorial`; `[el] factorial de 5`.

* **Italian** — `5!`; `5 fattoriale`; `[il] fattoriale di 5`.

* **Japanese** — `5!`; `5の階乗`.

```elixir
{:factorial, {:number, 5}}
```

### `factorials_divided`

A sum of factorials.

* **English** — `5! / 3!`; `5!/3!`.

* **German** — `5! / 3!`; `5!/3!`.

* **French** — `5! / 3!`; `5!/3!`.

* **Spanish** — `5! / 3!`; `5!/3!`.

* **Italian** — `5! / 3!`; `5!/3!`.

* **Japanese** — `5! / 3!`; `5!/3!`.

```elixir
{:div, {:factorial, {:number, 5}}, {:factorial, {:number, 3}}}
```

### `factorial_of_a_sum`

The factorial of what is in brackets.

* **English** — `\(2 + 1\)!`.

* **German** — `\(2 + 1\)!`.

* **French** — `\(2 + 1\)!`.

* **Spanish** — `\(2 + 1\)!`.

* **Italian** — `\(2 + 1\)!`.

* **Japanese** — `\(2 + 1\)!`.

```elixir
{:factorial, {:add, {:number, 2}, {:number, 1}}}
```

### `factorial_and_power`

A factorial is worked out before a power, and before a sign.

* **English** — `2^3!`.

* **German** — `2^3!`.

* **French** — `2^3!`.

* **Spanish** — `2^3!`.

* **Italian** — `2^3!`.

* **Japanese** — `2^3!`.

```elixir
{:pow, {:number, 2}, {:factorial, {:number, 3}}}
```

### `sign_of_factorial`

The sign is of the factorial.

* **English** — `-3!`.

* **German** — `-3!`.

* **French** — `-3!`.

* **Spanish** — `-3!`.

* **Italian** — `-3!`.

* **Japanese** — `-3!`.

```elixir
{:neg, {:factorial, {:number, 3}}}
```

### `number_beside_brackets`

A product whose sign is left out.

* **English** — `2\(3 + 4\)`; `2 \(3 + 4\)`.

* **German** — `2\(3 + 4\)`; `2 \(3 + 4\)`.

* **French** — `2\(3 + 4\)`; `2 \(3 + 4\)`.

* **Spanish** — `2\(3 + 4\)`; `2 \(3 + 4\)`.

* **Italian** — `2\(3 + 4\)`; `2 \(3 + 4\)`.

* **Japanese** — `2\(3 + 4\)`; `2（3＋4）`.

```elixir
{:mul, {:number, 2}, {:add, {:number, 3}, {:number, 4}}}
```

### `brackets_beside_brackets`

Two sums in brackets with no sign between.

* **English** — `\(2 + 3\)\(4 + 5\)`; `\(2 + 3\) \(4 + 5\)`.

* **German** — `\(2 + 3\)\(4 + 5\)`; `\(2 + 3\) \(4 + 5\)`.

* **French** — `\(2 + 3\)\(4 + 5\)`; `\(2 + 3\) \(4 + 5\)`.

* **Spanish** — `\(2 + 3\)\(4 + 5\)`; `\(2 + 3\) \(4 + 5\)`.

* **Italian** — `\(2 + 3\)\(4 + 5\)`; `\(2 + 3\) \(4 + 5\)`.

* **Japanese** — `\(2 + 3\)\(4 + 5\)`; `\(2 + 3\) \(4 + 5\)`.

```elixir
{:mul, {:add, {:number, 2}, {:number, 3}}, {:add, {:number, 4}, {:number, 5}}}
```

### `out_of`

How large a part one number is of another.

* **English** — `30 (out of|of) 120`; `30 out of 120 people`; `score 30 out of 120`.

* **German** — `30 von 120 [Personen]`.

* **French** — `30 sur 120 [personnes]`.

* **Spanish** — `30 de 120 [personas]`.

* **Italian** — `30 su 120 [persone]`.

* **Japanese** — `120(のうち|中)30`; `120人(のうち|中)30人`.

```elixir
{:what_percent, :percent_of, {:number, 30}, {:number, 120}}
```

### `money_out_of_money`

How large a part one amount is of another.

* **English** — `€30 out of €120`.

* **German** — `30 € von 120 €`.

* **French** — `30 € sur 120 €`.

* **Spanish** — `30 € de 120 €`.

* **Italian** — `30 € su 120 €`.

* **Japanese** — `120ユーロ(のうち|中)30ユーロ`.

```elixir
{:what_percent, :percent_of, {:money, :EUR, 30}, {:money, :EUR, 120}}
```

### `sum_of_numbers_through`

The sum of the whole numbers from one to another.

* **English** — `[the] sum of 1 to 10`; `sum of the [whole] numbers [from] 1 to 10`; `sum from 1 to 10`.

* **German** — `[die] Summe von 1 bis 10`; `Summe der Zahlen von 1 bis 10`.

* **French** — `[la] somme de 1 à 10`; `somme des [nombres] entiers de 1 à 10`.

* **Spanish** — `[la] suma de 1 a 10`; `suma de los números [enteros] del 1 al 10`.

* **Italian** — `[la] somma da 1 a 10`; `somma dei numeri [interi] da 1 a 10`.

* **Japanese** — `1から10[まで]の合計`.

```elixir
{:aggregate, :sum, {:through, 1, 10}}
```

### `average_of_numbers_through`

The average of the whole numbers from one to another.

* **English** — `average of 1 to 10`.

* **German** — `Durchschnitt von 1 bis 10`.

* **French** — `moyenne de 1 à 10`.

* **Spanish** — `promedio de 1 a 10`.

* **Italian** — `media da 1 a 10`.

* **Japanese** — `1から10[まで]の平均`.

```elixir
{:aggregate, :average, {:through, 1, 10}}
```

## Dates

Days, weeks, months, quarters and years, and what is counted from them.

### `after_now`

A length of time counted forward from now.

* `{length}` is a `length`: `[{1, :day}, {2, :day}, {12, :day}, {1, :week}, ...]`.

* **English** — `in {length}`; `{length} from (today|now)`.

* **German** — `in {length.dative}`; `heute in {length.dative}`.

* **French** — `dans {length}`.

* **Spanish** — `(en|dentro de) {length}`.

* **Italian** — `(tra|fra) {length}`.

* **Japanese** — `{length}後[に]`; `今日から{length}後`.

```elixir
{:add, {:relative, :day, 0}, {:slot, :length}}
```

### `before_now`

A length of time counted back from now.

* `{length}` is a `length`: `[{1, :day}, {2, :day}, {12, :day}, {1, :week}, ...]`.

* **English** — `{length} ago`.

* **German** — `vor {length.dative}`.

* **French** — `il y a {length}`.

* **Spanish** — `hace {length}`.

* **Italian** — `{length} fa`.

* **Japanese** — `{length}前[に]`.

```elixir
{:sub, {:relative, :day, 0}, {:slot, :length}}
```

### `near_day`

A day named by how far it is from today.

* `{offset}` is a `choice`: `[-2, -1, 0, 1, 2]`.

* **English** — where `offset` is `-2`, `the day before yesterday`; where `offset` is `-1`, `yesterday`; where `offset` is `0`, `today`; where `offset` is `1`, `tomorrow`; where `offset` is `2`, `the day after tomorrow`.

* **German** — where `offset` is `-2`, `vorgestern`; where `offset` is `-1`, `gestern`; where `offset` is `0`, `heute`; where `offset` is `1`, `morgen`; where `offset` is `2`, `übermorgen`.

* **French** — where `offset` is `-2`, `avant-hier`; where `offset` is `-1`, `hier`; where `offset` is `0`, `aujourd'hui`; where `offset` is `1`, `demain`; where `offset` is `2`, `après-demain`.

* **Spanish** — where `offset` is `-2`, `anteayer`, `antes de ayer`; where `offset` is `-1`, `ayer`; where `offset` is `0`, `hoy`; where `offset` is `1`, `mañana`; where `offset` is `2`, `pasado mañana`.

* **Italian** — where `offset` is `-2`, `l'altro ieri`, `avantieri`; where `offset` is `-1`, `ieri`; where `offset` is `0`, `oggi`; where `offset` is `1`, `domani`; where `offset` is `2`, `dopodomani`.

* **Japanese** — where `offset` is `-2`, `一昨日`, `おととい`; where `offset` is `-1`, `昨日`; where `offset` is `0`, `今日`, `本日`; where `offset` is `1`, `明日`; where `offset` is `2`, `明後日`, `あさって`.

```elixir
{:relative, :day, {:slot, :offset}}
```

### `near_period`

A week, a month or a year named by how far it is from this one.

* `{unit}` is a `period`: `[:week, :month, :year]`.

* `{offset}` is a `choice`: `[-2, -1, 0, 1, 2]`.

* **English** — where `offset` is `-2`, `the {unit} before last`; where `offset` is `-1`, `last {unit}`; where `offset` is `0`, `this {unit}`; where `offset` is `1`, `next {unit}`; where `offset` is `2`, `the {unit} after next`.

* **German** — where `unit` is `:week` and `offset` is `-2`, `vorletzte Woche`; where `unit` is `:week` and `offset` is `-1`, `letzte Woche`, `in der letzten Woche`; where `unit` is `:week` and `offset` is `0`, `diese Woche`, `in dieser Woche`; where `unit` is `:week` and `offset` is `1`, `(nächste|kommende) Woche`, `in der nächsten Woche`; where `unit` is `:week` and `offset` is `2`, `übernächste Woche`, `in der übernächsten Woche`; where `unit` is `:month` and `offset` is `-2`, `[im] vorletzten Monat`; where `unit` is `:month` and `offset` is `-1`, `[im] letzten Monat`, `letzter Monat`; where `unit` is `:month` and `offset` is `0`, `diesen Monat`, `in diesem Monat`, `dieser Monat`; where `unit` is `:month` and `offset` is `1`, `[im] (nächsten|kommenden) Monat`, `nächster Monat`; where `unit` is `:month` and `offset` is `2`, `[im] übernächsten Monat`; where `unit` is `:year` and `offset` is `-2`, `vorletztes Jahr`, `im vorletzten Jahr`; where `unit` is `:year` and `offset` is `-1`, `(letztes|voriges) Jahr`, `im letzten Jahr`; where `unit` is `:year` and `offset` is `0`, `dieses Jahr`, `in diesem Jahr`; where `unit` is `:year` and `offset` is `1`, `(nächstes|kommendes) Jahr`, `im nächsten Jahr`; where `unit` is `:year` and `offset` is `2`, `übernächstes Jahr`, `im übernächsten Jahr`.

* **French** — where `offset` is `-2` or `2`, not said: counted from now, as in the rule after_now; where `unit` is `:week` and `offset` is `-1`, `la semaine (dernière|passée)`; where `unit` is `:week` and `offset` is `0`, `cette semaine`; where `unit` is `:week` and `offset` is `1`, `la semaine prochaine`; where `unit` is `:month` and `offset` is `-1`, `le mois (dernier|passé)`; where `unit` is `:month` and `offset` is `0`, `ce mois[-ci]`; where `unit` is `:month` and `offset` is `1`, `le mois prochain`; where `unit` is `:year` and `offset` is `-1`, `l'année (dernière|passée)`, `l'an dernier`; where `unit` is `:year` and `offset` is `0`, `cette année`; where `unit` is `:year` and `offset` is `1`, `l'année prochaine`, `l'an prochain`.

* **Spanish** — where `offset` is `2`, not said: counted from now, as in the rule after_now; where `unit` is `:week` and `offset` is `-2`, `la semana antepasada`; where `unit` is `:week` and `offset` is `-1`, `la semana pasada`; where `unit` is `:week` and `offset` is `0`, `esta semana`; where `unit` is `:week` and `offset` is `1`, `la próxima semana`, `la semana (que viene|próxima)`; where `unit` is `:month` and `offset` is `-2`, `el mes antepasado`; where `unit` is `:month` and `offset` is `-1`, `el mes pasado`; where `unit` is `:month` and `offset` is `0`, `este mes`; where `unit` is `:month` and `offset` is `1`, `el próximo mes`, `el mes (que viene|próximo)`; where `unit` is `:year` and `offset` is `-2`, `el año antepasado`; where `unit` is `:year` and `offset` is `-1`, `el año pasado`; where `unit` is `:year` and `offset` is `0`, `este año`; where `unit` is `:year` and `offset` is `1`, `el próximo año`, `el año (que viene|próximo)`.

* **Italian** — where `offset` is `-2` or `2`, not said: counted from now, as in the rule after_now; where `unit` is `:week` and `offset` is `-1`, `la settimana scorsa`, `la scorsa settimana`; where `unit` is `:week` and `offset` is `0`, `questa settimana`; where `unit` is `:week` and `offset` is `1`, `la prossima settimana`, `la settimana prossima`; where `unit` is `:month` and `offset` is `-1`, `il mese scorso`, `lo scorso mese`; where `unit` is `:month` and `offset` is `0`, `questo mese`; where `unit` is `:month` and `offset` is `1`, `il prossimo mese`, `il mese prossimo`; where `unit` is `:year` and `offset` is `-1`, `l'anno scorso`, `lo scorso anno`; where `unit` is `:year` and `offset` is `0`, `quest'anno`; where `unit` is `:year` and `offset` is `1`, `il prossimo anno`, `l'anno prossimo`.

* **Japanese** — where `unit` is `:week` and `offset` is `-2`, `先々週`; where `unit` is `:week` and `offset` is `-1`, `先週`; where `unit` is `:week` and `offset` is `0`, `今週`; where `unit` is `:week` and `offset` is `1`, `来週`; where `unit` is `:week` and `offset` is `2`, `再来週`; where `unit` is `:month` and `offset` is `-2`, `先々月`; where `unit` is `:month` and `offset` is `-1`, `先月`; where `unit` is `:month` and `offset` is `0`, `今月`; where `unit` is `:month` and `offset` is `1`, `来月`; where `unit` is `:month` and `offset` is `2`, `再来月`; where `unit` is `:year` and `offset` is `-2`, `一昨年`, `おととし`; where `unit` is `:year` and `offset` is `-1`, `昨年`, `去年`; where `unit` is `:year` and `offset` is `0`, `今年`; where `unit` is `:year` and `offset` is `1`, `来年`; where `unit` is `:year` and `offset` is `2`, `再来年`.

```elixir
{:relative, {:slot, :unit}, {:slot, :offset}}
```

### `near_quarter`

A quarter named by how far it is from this one.

* `{offset}` is a `choice`: `[-1, 0, 1]`.

* **English** — where `offset` is `-1`, `last quarter`; where `offset` is `0`, `this quarter`; where `offset` is `1`, `next quarter`.

* **German** — where `offset` is `-1`, `letztes Quartal`, `im letzten Quartal`; where `offset` is `0`, `dieses Quartal`, `in diesem Quartal`; where `offset` is `1`, `nächstes Quartal`, `im nächsten Quartal`.

* **French** — where `offset` is `-1`, `le trimestre dernier`; where `offset` is `0`, `ce trimestre`; where `offset` is `1`, `le trimestre prochain`.

* **Spanish** — where `offset` is `-1`, `el trimestre pasado`; where `offset` is `0`, `este trimestre`; where `offset` is `1`, `el próximo trimestre`.

* **Italian** — where `offset` is `-1`, `lo scorso trimestre`; where `offset` is `0`, `questo trimestre`; where `offset` is `1`, `il prossimo trimestre`.

* **Japanese** — where `offset` is `-1`, `前四半期`; where `offset` is `0`, `今四半期`; where `offset` is `1`, `来四半期`.

```elixir
{:relative, :quarter, {:slot, :offset}}
```

### `weekday`

A weekday: the coming one, the next or the last.

* `{day}` is a `weekday`: `[1, 2, 3, 4, 5, 6, 7]`.

* `{side}` is a `choice`: `[:coming, :next, :last]`.

* **English** — where `side` is `:coming`, `[(on|this)] {day}`; where `side` is `:next`, `next {day}`; where `side` is `:last`, `last {day}`.

* **German** — where `side` is `:coming`, `[(am|diesen)] {day}`; where `side` is `:next`, `(nächsten|nächster) {day}`; where `side` is `:last`, `(letzten|letzter) {day}`.

* **French** — where `side` is `:coming`, `[ce] {day}`; where `side` is `:next`, `{day} prochain`; where `side` is `:last`, `{day} dernier`.

* **Spanish** — where `side` is `:coming`, `[(el|este)] {day}`; where `side` is `:next`, `el próximo {day}`, `el {day} (próximo|que viene)`; where `side` is `:last`, `el {day} pasado`, `el pasado {day}`.

* **Italian** — where `side` is `:coming`, `[questo] {day}`; where `side` is `:next`, `{day} prossimo`, `[il] prossimo {day}`; where `side` is `:last`, `{day} scorso`, `[lo] scorso {day}`.

* **Japanese** — where `side` is `:coming`, `{day}`; where `side` is `:next`, `次の{day}`; where `side` is `:last`, `前の{day}`.

```elixir
{:weekday, {:slot, :side}, {:slot, :day}}
```

### `weekday_of_week`

A weekday of the next week or the last.

* `{day}` is a `weekday`: `[1, 5, 7]`.

* `{offset}` is a `choice`: `[-1, 1]`.

* **English** — where `offset` is `-1`, `{day} [of] last week`; where `offset` is `1`, `{day} [of] next week`.

* **German** — where `offset` is `-1`, `{day} letzter Woche`; where `offset` is `1`, `{day} nächster Woche`.

* **French** — where `offset` is `-1`, `{day} de la semaine dernière`; where `offset` is `1`, `{day} de la semaine prochaine`.

* **Spanish** — where `offset` is `-1`, `{day} de la semana pasada`; where `offset` is `1`, `{day} de la (próxima semana|semana que viene)`.

* **Italian** — where `offset` is `-1`, `{day} della settimana scorsa`; where `offset` is `1`, `{day} della (prossima settimana|settimana prossima)`.

* **Japanese** — where `offset` is `-1`, `先週[の]{day}`; where `offset` is `1`, `来週[の]{day}`.

```elixir
{:weekday_in, {:slot, :day}, {:relative, :week, {:slot, :offset}}}
```

### `named_day`

A date with its weekday, which has to be the right one.

* `{weekday}` is a `weekday`: `[6, 2]`.

* `{date}` is a `date`: `[{2027, 6, 5}, {2027, 1, 12}, {2027, 6, 1}]`.

* **English** — `{weekday}[,] {date}`.

* **German** — `{weekday}, [den] {date}`.

* **French** — `[le] {weekday} {date}`.

* **Spanish** — `[el] {weekday}[,] {date}`.

* **Italian** — `{weekday}[,] {date}`.

* **Japanese** — `{date}{weekday}`; `{date}\({weekday.short}\)`.

```elixir
# where weekday is 6 and date is {2027, 6, 5}
{:named_day, 6, {:slot, :date}}

# where weekday is 2 and date is [{2027, 1, 12}, {2027, 6, 1}]
{:named_day, 2, {:slot, :date}}

# where 
:refused
```

### `date`

A day of a month, in the year that puts it nearest.

* `{date}` is a `date`: `[{:nearest, 1, 1}, {:nearest, 1, 2}, {:nearest, 1, 23}, ...]`.

* **English** — `[on] {date}`.

* **German** — `[(am|der)] {date}`.

* **French** — `[le] {date}`.

* **Spanish** — `[el] {date}`.

* **Italian** — `{date}`; `{date.il}`.

* **Japanese** — `{date}[に]`.

```elixir
{:slot, :date}
```

### `date_of_year`

A day of a month of a year.

* `{date}` is a `date`: `[{1984, 1, 1}, {1984, 1, 28}, {1984, 2, 1}, ...]`.

* **English** — `[on] {date}`.

* **German** — `[am] {date}`.

* **French** — `[le] {date}`.

* **Spanish** — `[el] {date}`.

* **Italian** — `{date}`; `{date.il}`.

* **Japanese** — `{date}[に]`.

```elixir
{:slot, :date}
```

### `date_of_an_era`

A day of a year in the common era, or before it.

* `{year}` is a `choice`: `[325, -43]`.

* **English** — where `year` is `325`, `June 5[,] AD 325`, `June 5, 325 (AD|CE)`, `June 5[,] CE 325`, `5 June 325 AD`; where `year` is `-43`, `June 5, 44 (BC|BCE)`, `5 June 44 BC`.

* **German** — where `year` is `325`, `5. Juni 325 n. Chr.`; where `year` is `-43`, `5. Juni 44 v. Chr.`.

* **French** — where `year` is `325`, `5 juin 325 ap. J.-C.`; where `year` is `-43`, `5 juin 44 av. J.-C.`.

* **Spanish** — where `year` is `325`, `5 de junio de 325 (d. C.|d.C.)`; where `year` is `-43`, `5 de junio de 44 (a. C.|a.C.)`.

* **Italian** — where `year` is `325`, `5 giugno 325 (d.C.|d. C.)`; where `year` is `-43`, `5 giugno 44 (a.C.|a. C.)`.

* **Japanese** — where `year` is `325`, `西暦325年6月5日`; where `year` is `-43`, `紀元前44年6月5日`.

```elixir
# where year is 325
{:date, 325, 6, 5}

# where year is -43
{:date, -43, 6, 5}
```

### `month_of_an_era`

A month of a year before the common era.

* **English** — `March 44 (BC|BCE)`.

* **German** — `März 44 v. Chr.`.

* **French** — `mars 44 av. J.-C.`.

* **Spanish** — `marzo de 44 (a. C.|a.C.)`.

* **Italian** — `marzo 44 (a.C.|a. C.)`.

* **Japanese** — `紀元前44年3月`.

```elixir
{:month, -43, 3}
```

### `impossible_date`

A day that the month does not have, which is refused.

* `{date}` is a `date`: `[{:nearest, 2, 30}, {:nearest, 4, 31}, {:nearest, 6, 31}, ...]`.

* **English** — `{date}`.

* **German** — `{date}`.

* **French** — `{date}`.

* **Spanish** — `{date}`.

* **Italian** — `{date}`.

* **Japanese** — `{date}`.

```elixir
:refused
```

### `month`

A month, in the year that puts it nearest.

* `{month}` is a `month`: `[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]`.

* **English** — `[in] {month}`.

* **German** — `[im] {month}`.

* **French** — `[en] {month}`; `au mois {month.of}`.

* **Spanish** — `[en] {month}`.

* **Italian** — `[a] {month}`.

* **Japanese** — `{month}[に]`.

```elixir
{:month, :nearest, {:slot, :month}}
```

### `month_of_year`

A month of a year.

* `{month}` is a `month`: `[1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]`.

* `{year}` is a `year`: `[1984, 2027]`.

* **English** — `[in] {month} {year}`.

* **German** — `[im] {month} {year}`.

* **French** — `[en] {month} {year}`.

* **Spanish** — `[en] {month} de[l] {year}`.

* **Italian** — `[a] {month} [del ]{year}`.

* **Japanese** — `{year}年{month}[に]`.

```elixir
{:month, {:slot, :year}, {:slot, :month}}
```

### `near_month`

The next month of a name, or the last.

* `{month}` is a `month`: `[1, 3, 6, 12]`.

* `{side}` is a `choice`: `[:next, :last]`.

* **English** — where `side` is `:next`, `next {month}`; where `side` is `:last`, `last {month}`.

* **German** — where `side` is `:next`, `(nächsten|nächster) {month}`; where `side` is `:last`, `(letzten|letzter) {month}`.

* **French** — where `side` is `:next`, `{month} prochain`; where `side` is `:last`, `{month} dernier`.

* **Spanish** — where `side` is `:next`, `próximo {month}`, `{month} próximo`; where `side` is `:last`, `{month} pasado`, `pasado {month}`.

* **Italian** — where `side` is `:next`, `{month} prossimo`, `prossimo {month}`; where `side` is `:last`, `{month} scorso`, `scorso {month}`.

* **Japanese** — where `side` is `:next`, `次の{month}`; where `side` is `:last`, `前の{month}`.

```elixir
{:month, {:slot, :side}, {:slot, :month}}
```

### `month_of_near_year`

A month, or a day of one, of last year or the next.

* `{date}` is a `date`: `[{:nearest, 6, 1}, {:nearest, 10, 23}]`.

* `{offset}` is a `choice`: `[-1, 1]`.

* **English** — where `offset` is `-1`, `{date} last year`; where `offset` is `1`, `{date} next year`.

* **German** — where `offset` is `-1`, `{date} letztes Jahr`, `{date} letzten Jahres`; where `offset` is `1`, `{date} nächstes Jahr`, `{date} nächsten Jahres`.

* **French** — where `offset` is `-1`, `{date} [de] l'année dernière`; where `offset` is `1`, `{date} [de] l'année prochaine`.

* **Spanish** — where `offset` is `-1`, `{date} del año pasado`; where `offset` is `1`, `{date} del (año que viene|próximo año)`.

* **Italian** — where `offset` is `-1`, `{date} dell'anno scorso`; where `offset` is `1`, `{date} (dell'anno prossimo|del prossimo anno)`.

* **Japanese** — where `offset` is `-1`, `(去年|昨年)[の]{date}`; where `offset` is `1`, `来年[の]{date}`.

```elixir
# where date is {:nearest, 6, 1}
{:date, {:relative, {:slot, :offset}}, 6, 1}

# where 
{:date, {:relative, {:slot, :offset}}, 10, 23}
```

### `year`

A year, after the word for in.

* `{year}` is a `year`: `[1999, 2027]`.

* **English** — `in {year}`.

* **German** — `in {year}`; `im Jahr {year}`.

* **French** — `en {year}`.

* **Spanish** — `en {year}`.

* **Italian** — `nel {year}`.

* **Japanese** — `{year}年[に]`.

```elixir
{:year, {:slot, :year}}
```

### `quarter`

A quarter, in the year that puts it nearest.

* `{quarter}` is a `position`: `[1, 2, 3, 4]`.

* **English** — `[in] [the] ({quarter}|{quarter.digits}) quarter`; `Q{quarter.number}`.

* **German** — `{quarter.es} Quartal`; `im {quarter.en} Quartal`; `{quarter.digits} Quartal`; `Q{quarter.number}`.

* **French** — `[(le|au)] {quarter.m} trimestre`; `T{quarter.number}`.

* **Spanish** — `[(el|en el)] {quarter.m} trimestre`; `T{quarter.number}`.

* **Italian** — `[(il|nel)] {quarter.m} trimestre`; `T{quarter.number}`.

* **Japanese** — `{quarter}四半期`.

```elixir
{:quarter, :nearest, {:slot, :quarter}}
```

### `quarter_of_year`

A quarter of a year.

* `{quarter}` is a `position`: `[1, 2, 3, 4]`.

* `{year}` is a `year`: `[1999, 2027]`.

* **English** — `Q{quarter.number} {year}`; `[in the] {quarter} quarter of {year}`.

* **German** — `Q{quarter.number} {year}`; `{quarter.digits} Quartal {year}`; `{quarter.es} Quartal {year}`.

* **French** — `T{quarter.number} {year}`; `[au] {quarter.m} trimestre [de] {year}`.

* **Spanish** — `T{quarter.number} {year}`; `{quarter.m} trimestre de {year}`.

* **Italian** — `T{quarter.number} {year}`; `{quarter.m} trimestre (del|) {year}`.

* **Japanese** — `{year}年第{quarter.number}四半期`.

```elixir
{:quarter, {:slot, :year}, {:slot, :quarter}}
```

### `quarter_of_near_year`

A quarter of this year, the last or the next, whether it is over or not.

* `{quarter}` is a `position`: `[1, 2, 3, 4]`.

* `{offset}` is a `choice`: `[-1, 0, 1]`.

* **English** — where `offset` is `-1`, `[the] {quarter} quarter of last year`, `Q{quarter.number} last year`; where `offset` is `0`, `[the] {quarter} quarter of (the|this) year`, `Q{quarter.number} of this year`; where `offset` is `1`, `[the] {quarter} quarter of next year`, `Q{quarter.number} of next year`.

* **German** — where `offset` is `-1`, `{quarter.es} Quartal letzten Jahres`; where `offset` is `0`, `{quarter.es} Quartal (des|dieses) Jahres`; where `offset` is `1`, `{quarter.es} Quartal nächsten Jahres`.

* **French** — where `offset` is `-1`, `{quarter.m} trimestre de l'année dernière`; where `offset` is `0`, `{quarter.m} trimestre de (l'|cette )année`; where `offset` is `1`, `{quarter.m} trimestre de l'année prochaine`.

* **Spanish** — where `offset` is `-1`, `{quarter.m} trimestre del año pasado`; where `offset` is `0`, `{quarter.m} trimestre (del|de este) año`; where `offset` is `1`, `{quarter.m} trimestre del próximo año`.

* **Italian** — where `offset` is `-1`, `{quarter.m} trimestre dell'anno scorso`; where `offset` is `0`, `{quarter.m} trimestre (dell'|di quest')anno`; where `offset` is `1`, `{quarter.m} trimestre dell'anno prossimo`.

* **Japanese** — where `offset` is `-1`, `去年の第{quarter.number}四半期`; where `offset` is `0`, `今年の第{quarter.number}四半期`; where `offset` is `1`, `来年の第{quarter.number}四半期`.

```elixir
{:quarter, {:relative, {:slot, :offset}}, {:slot, :quarter}}
```

### `workday_of_period`

A working day by its place in a year, a quarter or a week, which is one day.

* `{position}` is a `position`: `[1, 2, -1]`.

* `{period}` is a `choice`: `[:year, :this_year, :this_quarter, :next_week]`.

* **English** — where `period` is `:year`, `[the] {position} working day (of|in) 2027`; where `period` is `:this_year`, `[the] {position} working day of (the|this) year`; where `period` is `:this_quarter`, `[the] {position} working day of (the|this) quarter`; where `period` is `:next_week`, `[the] {position} working day of next week`.

* **German** — where `period` is `:year`, `[der] {position.er} (Arbeitstag|Werktag) im Jahr 2027`; where `period` is `:this_year`, `{position.er} Arbeitstag (des|dieses) Jahres`; where `period` is `:this_quarter`, `{position.er} Arbeitstag (des|dieses) Quartals`; where `period` is `:next_week`, `{position.er} Arbeitstag nächster Woche`.

* **French** — where `period` is `:year`, `[le] {position.m} jour ouvrable de 2027`; where `period` is `:this_year`, `[le] {position.m} jour ouvrable de (l'|cette )année`; where `period` is `:this_quarter`, `[le] {position.m} jour ouvrable (du|de ce) trimestre`; where `period` is `:next_week`, `[le] {position.m} jour ouvrable de la semaine prochaine`.

* **Spanish** — where `period` is `:year`, `[el] {position.m} día laborable de 2027`; where `period` is `:this_year`, `[el] {position.m} día laborable (del|de este) año`; where `period` is `:this_quarter`, `[el] {position.m} día laborable (del|de este) trimestre`; where `period` is `:next_week`, `[el] {position.m} día laborable de la próxima semana`.

* **Italian** — where `period` is `:year`, `[il] {position.m} giorno lavorativo del 2027`; where `period` is `:this_year`, `{position.m} giorno lavorativo (dell'|di quest')anno`; where `period` is `:this_quarter`, `{position.m} giorno lavorativo (del|di questo) trimestre`; where `period` is `:next_week`, `{position.m} giorno lavorativo della prossima settimana`.

* **Japanese** — where `period` is `:year` and `position` is `1`, `2027年の最初の営業日`; where `period` is `:year` and `position` is `2`, `2027年の第2営業日`; where `period` is `:year` and `position` is `-1`, `2027年の最終営業日`; where `period` is `:this_year` and `position` is `1`, `今年の最初の営業日`; where `period` is `:this_year` and `position` is `2`, `今年の第2営業日`; where `period` is `:this_year` and `position` is `-1`, `今年の最後の営業日`; where `period` is `:this_quarter` and `position` is `1`, `今四半期の最初の営業日`; where `period` is `:this_quarter` and `position` is `2`, `今四半期の第2営業日`; where `period` is `:this_quarter` and `position` is `-1`, `今四半期の最後の営業日`; where `period` is `:next_week` and `position` is `1`, `来週の最初の営業日`; where `period` is `:next_week` and `position` is `2`, `来週の第2営業日`; where `period` is `:next_week` and `position` is `-1`, `来週の最後の営業日`.

```elixir
# where period is :year
{:nth, {:slot, :position}, :workday, {:year, 2027}}

# where period is :this_year
{:nth, {:slot, :position}, :workday, {:relative, :year, 0}}

# where period is :this_quarter
{:nth, {:slot, :position}, :workday, {:relative, :quarter, 0}}

# where period is :next_week
{:nth, {:slot, :position}, :workday, {:relative, :week, 1}}
```

### `weekday_of_period`

A weekday by its place in a year, half or quarter.

* `{position}` is a `position`: `[1, 2, -1]`.

* `{period}` is a `choice`: `[:year, :this_year, :half, :quarter]`.

* **English** — where `period` is `:year`, `[the] {position} Friday (of|in) 2027`; where `period` is `:this_year`, `[the] {position} Friday of (the|this) year`; where `period` is `:half`, `[the] {position} Friday of the first half of 2027`; where `period` is `:quarter`, `[the] {position} Friday (of|in) Q2 2027`.

* **German** — where `period` is `:year`, `[der] {position.er} Freitag im Jahr 2027`; where `period` is `:this_year`, `{position.er} Freitag (des|dieses) Jahres`; where `period` is `:half`, `{position.er} Freitag im ersten Halbjahr 2027`; where `period` is `:quarter`, `{position.er} Freitag im Q2 2027`.

* **French** — where `period` is `:year`, `[le] {position.m} vendredi de 2027`; where `period` is `:this_year`, `[le] {position.m} vendredi de (l'|cette )année`; where `period` is `:half`, `{position.m} vendredi du premier semestre 2027`; where `period` is `:quarter`, `{position.m} vendredi du T2 2027`.

* **Spanish** — where `period` is `:year`, `[el] {position.m} viernes de 2027`; where `period` is `:this_year`, `[el] {position.m} viernes (del|de este) año`; where `period` is `:half`, `{position.m} viernes del primer semestre de 2027`; where `period` is `:quarter`, `{position.m} viernes del T2 2027`.

* **Italian** — where `period` is `:year`, `[(il|l')] {position.m} venerdì del 2027`; where `period` is `:this_year`, `{position.m} venerdì (dell'anno|di quest'anno)`; where `period` is `:half`, `{position.m} venerdì del primo semestre del 2027`; where `period` is `:quarter`, `{position.m} venerdì del T2 2027`.

* **Japanese** — where `period` is `:year` and `position` is `1`, `2027年[の]最初の金曜日`; where `period` is `:year` and `position` is `2`, `2027年の第2金曜日`; where `period` is `:year` and `position` is `-1`, `2027年[の]最後の金曜日`; where `period` is `:this_year` and `position` is `1`, `今年[の]最初の金曜日`; where `period` is `:this_year` and `position` is `2`, `今年の第2金曜日`; where `period` is `:this_year` and `position` is `-1`, `今年[の]最後の金曜日`; where `period` is `:half` and `position` is `1`, `2027年上半期の最初の金曜日`; where `period` is `:half` and `position` is `2`, `2027年上半期の第2金曜日`; where `period` is `:half` and `position` is `-1`, `2027年上半期の最後の金曜日`; where `period` is `:quarter` and `position` is `1`, `Q2 2027の最初の金曜日`; where `period` is `:quarter` and `position` is `2`, `Q2 2027の第2金曜日`; where `period` is `:quarter` and `position` is `-1`, `Q2 2027の最後の金曜日`.

```elixir
# where period is :year
{:nth, {:slot, :position}, {:weekday, 5}, {:year, 2027}}

# where period is :this_year
{:nth, {:slot, :position}, {:weekday, 5}, {:relative, :year, 0}}

# where period is :half
{:nth, {:slot, :position}, {:weekday, 5}, {:half, 2027, 1}}

# where period is :quarter
{:nth, {:slot, :position}, {:weekday, 5}, {:quarter, 2027, 2}}
```

### `week_of_month`

A week by its place in a month.

* `{position}` is a `position`: `[1, 2, 3, 4, -1]`.

* `{month}` is a `month`: `[2, 3, 6, 12]`.

* **English** — `[in] [the] {position} week (of|in) {month}`.

* **German** — `[die] {position.e} Woche im {month}`; `in der {position.en} {month}woche`.

* **French** — `[(la|dans la)] {position.f} semaine {month.of}`.

* **Spanish** — `[(la|en la)] {position.f} semana de {month}`.

* **Italian** — `[(la|nella)] {position.f} settimana di {month}`.

* **Japanese** — `{month}[の]{position}週[に]`.

```elixir
{:nth, {:slot, :position}, :week, {:month, :nearest, {:slot, :month}}}
```

### `week_of_month_of_year`

A week by its place in a month of a year.

* `{position}` is a `position`: `[1, 3, -1]`.

* `{month}` is a `month`: `[3, 6]`.

* `{year}` is a `year`: `[2027]`.

* **English** — `[in the] {position} week of {month} {year}`.

* **German** — `{position.e} Woche im {month} {year}`.

* **French** — `{position.f} semaine {month.of} {year}`.

* **Spanish** — `{position.f} semana de {month} de {year}`.

* **Italian** — `{position.f} settimana di {month} {year}`.

* **Japanese** — `{year}年{month}[の]{position}週`.

```elixir
{:nth, {:slot, :position}, :week, {:month, {:slot, :year}, {:slot, :month}}}
```

### `week_of_near_month`

A week by its place in this month or the next.

* `{position}` is a `position`: `[1, 2, -1]`.

* `{offset}` is a `choice`: `[0, 1]`.

* **English** — where `offset` is `0`, `[the] {position} week of (the|this) month`; where `offset` is `1`, `[in the] {position} week of next month`.

* **German** — where `offset` is `0`, `{position.e} Woche (des|dieses) Monats`; where `offset` is `1`, `{position.e} Woche [des] nächsten Monats`.

* **French** — where `offset` is `0`, `la {position.f} semaine du mois`; where `offset` is `1`, `la {position.f} semaine du mois prochain`.

* **Spanish** — where `offset` is `0`, `la {position.f} semana (del|de este) mes`; where `offset` is `1`, `la {position.f} semana del (próximo mes|mes que viene)`.

* **Italian** — where `offset` is `0`, `la {position.f} settimana (del|di questo) mese`; where `offset` is `1`, `la {position.f} settimana del (prossimo mese|mese prossimo)`.

* **Japanese** — where `offset` is `0`, `今月[の]{position}週`; where `offset` is `1`, `来月[の]{position}週`.

```elixir
{:nth, {:slot, :position}, :week, {:relative, :month, {:slot, :offset}}}
```

### `week_of_date`

The week a date is in.

* `{date}` is a `date`: `[{2027, 3, 8}, {2027, 1, 1}, {:nearest, 6, 20}]`.

* **English** — `[the] week of {date.main}`.

* **German** — `[die] Woche vom {date.main}`.

* **French** — `[la] semaine du {date.main}`.

* **Spanish** — `[la] semana del {date.main}`.

* **Italian** — `[la] settimana {date.del}`.

* **Japanese** — `{date.main}の週`.

```elixir
{:week_of, {:slot, :date}}
```

### `day_of_near_period`

The first or the last day of a period named from today.

* `{position}` is a `position`: `[1, -1]`.

* `{unit}` is a `period`: `[:week, :month, :year]`.

* `{offset}` is a `choice`: `[0, 1]`.

* **English** — where `offset` is `0`, `[the] {position} day of (the|this) {unit}`; where `offset` is `1`, `[the] {position} day of next {unit}`.

* **German** — where `unit` is `:week` and `offset` is `0`, `{position.er} Tag (der|dieser) Woche`; where `unit` is `:week` and `offset` is `1`, `{position.er} Tag (nächster|der nächsten) Woche`; where `unit` is `:month` and `offset` is `0`, `{position.er} Tag (des|dieses) Monats`; where `unit` is `:month` and `offset` is `1`, `{position.er} Tag [des] nächsten Monats`; where `unit` is `:year` and `offset` is `0`, `{position.er} Tag (des|dieses) Jahres`; where `unit` is `:year` and `offset` is `1`, `{position.er} Tag [des] nächsten Jahres`.

* **French** — where `unit` is `:week` and `offset` is `0`, `[le] {position.m} jour de la semaine`; where `unit` is `:week` and `offset` is `1`, `[le] {position.m} jour de la semaine prochaine`; where `unit` is `:month` and `offset` is `0`, `[le] {position.m} jour du mois`; where `unit` is `:month` and `offset` is `1`, `[le] {position.m} jour du mois prochain`; where `unit` is `:year` and `offset` is `0`, `[le] {position.m} jour de l'année`; where `unit` is `:year` and `offset` is `1`, `[le] {position.m} jour de l'année prochaine`.

* **Spanish** — where `unit` is `:week` and `offset` is `0`, `[el] {position.m} día de (la|esta) semana`; where `unit` is `:week` and `offset` is `1`, `[el] {position.m} día de la (próxima semana|semana que viene)`; where `unit` is `:month` and `offset` is `0`, `[el] {position.m} día (del|de este) mes`; where `unit` is `:month` and `offset` is `1`, `[el] {position.m} día del (próximo mes|mes que viene)`; where `unit` is `:year` and `offset` is `0`, `[el] {position.m} día (del|de este) año`; where `unit` is `:year` and `offset` is `1`, `[el] {position.m} día del (próximo año|año que viene)`.

* **Italian** — where `unit` is `:week` and `offset` is `0`, `{position.m} giorno (della|di questa) settimana`; where `unit` is `:week` and `offset` is `1`, `{position.m} giorno della (prossima settimana|settimana prossima)`; where `unit` is `:month` and `offset` is `0`, `{position.m} giorno (del|di questo) mese`; where `unit` is `:month` and `offset` is `1`, `{position.m} giorno del (prossimo mese|mese prossimo)`; where `unit` is `:year` and `offset` is `0`, `{position.m} giorno (dell'anno|di quest'anno)`; where `unit` is `:year` and `offset` is `1`, `{position.m} giorno (del prossimo anno|dell'anno prossimo)`.

* **Japanese** — where `unit` is `:week` and `offset` is `0` and `position` is `1`, `今週の(最初の日|初日)`; where `unit` is `:week` and `offset` is `0` and `position` is `-1`, `今週の(最後の日|最終日)`; where `unit` is `:week` and `offset` is `1` and `position` is `1`, `来週の(最初の日|初日)`; where `unit` is `:week` and `offset` is `1` and `position` is `-1`, `来週の(最後の日|最終日)`; where `unit` is `:month` and `offset` is `0` and `position` is `1`, `今月の(最初の日|初日)`; where `unit` is `:month` and `offset` is `0` and `position` is `-1`, `今月の(最後の日|最終日)`, `[今]月末`; where `unit` is `:month` and `offset` is `1` and `position` is `1`, `来月の(最初の日|初日)`; where `unit` is `:month` and `offset` is `1` and `position` is `-1`, `来月の(最後の日|最終日)`, `来月末`; where `unit` is `:year` and `offset` is `0` and `position` is `1`, `今年の(最初の日|初日)`; where `unit` is `:year` and `offset` is `0` and `position` is `-1`, `今年の(最後の日|最終日)`, `年末`; where `unit` is `:year` and `offset` is `1` and `position` is `1`, `来年の(最初の日|初日)`; where `unit` is `:year` and `offset` is `1` and `position` is `-1`, `来年の(最後の日|最終日)`.

```elixir
{:nth, {:slot, :position}, :day, {:relative, {:slot, :unit}, {:slot, :offset}}}
```

### `first_day_of_month`

The first day of a month.

* `{month}` is a `month`: `[2, 4, 12]`.

* `{year}` is a `year`: `[2028]`.

* **English** — `[the] first [day] of {month} {year}`.

* **German** — `erster Tag im {month} {year}`.

* **French** — `[le] premier jour {month.of} {year}`.

* **Spanish** — `[el] primer día de {month} de {year}`.

* **Italian** — `[il] primo giorno di {month} {year}`.

* **Japanese** — `{year}年{month}の(最初の日|初日)`.

```elixir
{:date, {:slot, :year}, {:slot, :month}, 1}
```

### `last_day_of_month`

The last day of a month.

* `{month}` is a `month`: `[2, 4, 12]`.

* `{year}` is a `year`: `[2028]`.

* **English** — `[the] last [day] of {month} {year}`.

* **German** — `letzter Tag im {month} {year}`.

* **French** — `[le] dernier jour {month.of} {year}`.

* **Spanish** — `[el] último día de {month} de {year}`.

* **Italian** — `[l']ultimo giorno di {month} {year}`.

* **Japanese** — `{year}年{month}(の最後の日|の最終日|末)`.

```elixir
{:nth, -1, :day, {:month, {:slot, :year}, {:slot, :month}}}
```

### `weekday_of_month`

A weekday by its place in a month.

* `{position}` is a `position`: `[1, 2, 3, 4, -1]`.

* `{day}` is a `weekday`: `[1, 5, 7]`.

* `{month}` is a `month`: `[6]`.

* `{year}` is a `year`: `[2027]`.

* **English** — `[the] ({position}|{position.digits}) {day} (of|in) {month} {year}`.

* **German** — `({position.er}|{position.digits}) {day} im {month} {year}`.

* **French** — `({position.m}|{position.digits}) {day} {month.of} {year}`.

* **Spanish** — `({position.m}|{position.digits}) {day} de {month} de {year}`.

* **Italian** — `({position.m}|{position.digits}) {day} di {month} [del ]{year}`.

* **Japanese** — `{year}年{month}[の]{position}{day}`.

```elixir
{:repeat, {1, "year"}, [weekdays: [{{:slot, :position}, {:slot, :day}}], months: [slot: :month]],
 [from: ~D[2027-01-01], until: ~D[2027-12-31]]}
```

### `after_date`

A length of time after a date.

* `{length}` is a `length`: `[{1, :day}, {2, :day}, {1, :week}, {2, :week}, ...]`.

* `{date}` is a `date`: `[{2027, 3, 8}, {2027, 1, 31}, {2027, 6, 1}]`.

* **English** — `{length} (after|from) {date.main}`.

* **German** — `{length} nach dem {date.main}`.

* **French** — `{length} après le {date.main}`.

* **Spanish** — `{length} después del {date.main}`.

* **Italian** — `{length} dopo {date.il}`.

* **Japanese** — `{date.main}(の|から){length}後`.

```elixir
{:add, {:slot, :date}, {:slot, :length}}
```

### `day_by_its_place_after_date`

A day by its place among those after a date.

* **English** — `the (third|3rd) day after June 5, 2027`.

* **German** — `der (dritte|3.) Tag nach dem 5. Juni 2027`.

* **French** — `le (troisième|3e) jour après le 5 juin 2027`.

* **Spanish** — `el (tercer|3.er) día después del 5 de junio de 2027`.

* **Italian** — `il (terzo|3º) giorno dopo il 5 giugno 2027`.

* **Japanese** — not said: said as so many days after, in the rule after_date.

```elixir
{:add, {:date, 2027, 6, 5}, {:quantity, 3, "day"}}
```

### `before_date`

A length of time before a date.

* `{length}` is a `length`: `[{1, :day}, {2, :day}, {1, :week}, {2, :week}, ...]`.

* `{date}` is a `date`: `[{2027, 3, 8}, {2027, 1, 31}, {2027, 6, 1}]`.

* **English** — `{length} before {date.main}`.

* **German** — `{length} vor dem {date.main}`.

* **French** — `{length} avant le {date.main}`.

* **Spanish** — `{length} antes del {date.main}`.

* **Italian** — `{length} prima {date.del}`.

* **Japanese** — `{date.main}の{length}前`.

```elixir
{:sub, {:slot, :date}, {:slot, :length}}
```

### `date_plus_length`

A date with a length of time added or taken away.

* `{date}` is a `date`: `[{2027, 6, 15}, {:nearest, 6, 15}]`.

* `{sign}` is a `choice`: `[:add, :sub]`.

* `{length}` is a `length`: `[{1, :day}, {2, :day}, {1, :week}, {2, :week}, ...]`.

* **English** — where `sign` is `:add`, `{date} + {length}`; where `sign` is `:sub`, `{date} - {length}`.

* **German** — where `sign` is `:add`, `{date} + {length}`; where `sign` is `:sub`, `{date} - {length}`.

* **French** — where `sign` is `:add`, `{date} + {length}`; where `sign` is `:sub`, `{date} - {length}`.

* **Spanish** — where `sign` is `:add`, `{date} + {length}`; where `sign` is `:sub`, `{date} - {length}`.

* **Italian** — where `sign` is `:add`, `{date} + {length}`; where `sign` is `:sub`, `{date} - {length}`.

* **Japanese** — where `sign` is `:add`, `{date} + {length}`; where `sign` is `:sub`, `{date} - {length}`.

```elixir
{{:slot, :sign}, {:slot, :date}, {:slot, :length}}
```

### `date_plus_long_unit`

A date moved by a unit that is a number of weeks, months or years.

* `{unit}` is a `choice`: `[:fortnight, :quarter, :decade]`.

* **English** — where `unit` is `:fortnight`, `June 5, 2027 + 1 fortnight`, `a fortnight after June 5, 2027`; where `unit` is `:quarter`, `June 5, 2027 + 1 quarter`; where `unit` is `:decade`, `June 5, 2027 + 1 decade`, `a decade after June 5, 2027`.

* **German** — where `unit` is `:fortnight`, not said: zwei Wochen, as in the rule date_plus_length; where `unit` is `:quarter`, `5. Juni 2027 + 1 Quartal`; where `unit` is `:decade`, `5. Juni 2027 + 1 Jahrzehnt`.

* **French** — where `unit` is `:fortnight`, not said: deux semaines, as in the rule date_plus_length; where `unit` is `:quarter`, `5 juin 2027 + 1 trimestre`; where `unit` is `:decade`, `5 juin 2027 + 1 décennie`.

* **Spanish** — where `unit` is `:fortnight`, not said: dos semanas, as in the rule date_plus_length; where `unit` is `:quarter`, `5 de junio de 2027 + 1 trimestre`; where `unit` is `:decade`, `5 de junio de 2027 + 1 década`.

* **Italian** — where `unit` is `:fortnight`, not said: due settimane, as in the rule date_plus_length; where `unit` is `:quarter`, `5 giugno 2027 + 1 trimestre`; where `unit` is `:decade`, `5 giugno 2027 + 1 decennio`.

* **Japanese** — where `unit` is `:fortnight`, not said: 2週間, as in the rule date_plus_length; where `unit` is `:quarter`, `2027年6月5日 + 1四半期`; where `unit` is `:decade`, not said: 10年, as in the rule date_plus_length.

```elixir
# where unit is :fortnight
{:add, {:date, 2027, 6, 5}, {:quantity, 1, "fortnight"}}

# where unit is :quarter
{:add, {:date, 2027, 6, 5}, {:quantity, 1, "quarter"}}

# where unit is :decade
{:add, {:date, 2027, 6, 5}, {:quantity, 1, "decade"}}
```

### `fortnight_after_near_day`

A fortnight after a coming weekday or tomorrow.

* `{from}` is a `choice`: `[5, :tomorrow]`.

* **English** — where `from` is `5`, `a fortnight (on|from|after) Friday`; where `from` is `:tomorrow`, `a fortnight [from] tomorrow`.

* **German** — not said: in zwei Wochen, as in the rule after_near_day.

* **French** — not said: en quinze, as in the rule after_near_day.

* **Spanish** — not said: dos semanas, as in the rule after_near_day.

* **Italian** — not said: due settimane, as in the rule after_near_day.

* **Japanese** — not said: 2週間, as in the rule after_near_day.

```elixir
# where from is 5
{:add, {:weekday, :coming, 5}, {:quantity, 1, "fortnight"}}

# where from is :tomorrow
{:add, {:relative, :day, 1}, {:quantity, 1, "fortnight"}}
```

### `after_near_day`

A length of time after a coming weekday or tomorrow.

* `{length}` is a `length`: `[{1, :week}, {2, :week}, {3, :day}]`.

* `{from}` is a `choice`: `[5, :tomorrow]`.

* **English** — where `from` is `5`, `{length} (from|after) Friday`, `Friday + {length}`; where `from` is `5` and `length` is `{1, :week}`, `Friday week`, `a week on Friday`; where `from` is `:tomorrow` and `length` is `{1, :week}`, `a week tomorrow`; where `from` is `:tomorrow` and `length` is `{2, :week}`, `two weeks tomorrow`; where `from` is `:tomorrow`, `{length} from tomorrow`, `tomorrow + {length}`.

* **German** — where `from` is `5`, `Freitag in {length.dative}`, `Freitag + {length}`; where `from` is `:tomorrow`, `morgen in {length.dative}`, `morgen + {length}`.

* **French** — where `from` is `5`, `{length} après vendredi`, `vendredi + {length}`; where `from` is `5` and `length` is `{1, :week}`, `vendredi en huit`; where `from` is `5` and `length` is `{2, :week}`, `vendredi en quinze`; where `from` is `:tomorrow` and `length` is `{1, :week}`, `demain en huit`; where `from` is `:tomorrow` and `length` is `{2, :week}`, `demain en quinze`; where `from` is `:tomorrow`, `{length} après demain`, `demain + {length}`.

* **Spanish** — where `from` is `5`, `{length} después del viernes`, `viernes + {length}`; where `from` is `:tomorrow`, `{length} después de mañana`, `mañana + {length}`.

* **Italian** — where `from` is `5`, `{length} dopo venerdì`, `venerdì + {length}`; where `from` is `:tomorrow`, `{length} dopo domani`, `domani + {length}`.

* **Japanese** — where `from` is `5`, `金曜日(の|から){length}後`, `金曜日 + {length}`; where `from` is `:tomorrow`, `明日(の|から){length}後`, `明日 + {length}`.

```elixir
# where from is 5
{:add, {:weekday, :coming, 5}, {:slot, :length}}

# where 
{:add, {:relative, :day, 1}, {:slot, :length}}
```

### `weekday_weeks_on`

A weekday so many weeks after the one that is coming.

* **English** — `2 weeks (on |from |)Friday`; `Friday in 2 weeks`.

* **German** — `Freitag in 2 Wochen`.

* **French** — not said: written with the length first, `2 semaines après vendredi`.

* **Spanish** — `el viernes dentro de 2 semanas`.

* **Italian** — `venerdì tra 2 settimane`.

* **Japanese** — `金曜日の2週間後`.

```elixir
{:add, {:weekday, :coming, 5}, {:quantity, 2, "week"}}
```

### `parts_of_a_year_on`

A year and a half, or half a year, from today.

* **English** — `1.5 years from now`; `in 1.5 years`; `in a year and a half`.

* **German** — `in 1,5 Jahren`; `in eineinhalb Jahren`.

* **French** — `dans 1,5 an`; `dans un an et demi`.

* **Spanish** — `dentro de 1,5 años`; `dentro de un año y medio`.

* **Italian** — `tra 1,5 anni`; `tra un anno e mezzo`.

* **Japanese** — `1年半後`.

```elixir
{:add, {:relative, :day, 0}, {:quantity, 1.5, "year"}}
```

### `fortnight_ago`

A fortnight before today.

* **English** — `a fortnight ago`.

* **German** — not said: zwei Wochen, as in the rule date_plus_length.

* **French** — not said: deux semaines, as in the rule date_plus_length.

* **Spanish** — not said: dos semanas, as in the rule date_plus_length.

* **Italian** — not said: due settimane, as in the rule date_plus_length.

* **Japanese** — not said: 2週間, as in the rule date_plus_length.

```elixir
{:sub, {:relative, :day, 0}, {:quantity, 1, "fortnight"}}
```

### `noted_length_from_today`

A length of time from today after the words that say what it is of.

* **English** — `due in 30 days`; `invoice due in 30 days`; `due 30 days from now`.

* **German** — `fällig in 30 Tagen`.

* **French** — `échéance dans 30 jours`.

* **Spanish** — `vence (en|dentro de) 30 días`.

* **Italian** — `scade (tra|fra) 30 giorni`.

* **Japanese** — `期限は30日後`.

```elixir
{:add, {:relative, :day, 0}, {:quantity, 30, "day"}}
```

### `noted_length_ago`

A length of time before today after the words that say what it was.

* **English** — `paid 3 days ago`.

* **German** — `bezahlt vor 3 Tagen`.

* **French** — `payé il y a 3 jours`.

* **Spanish** — `pagado hace 3 días`.

* **Italian** — `pagato 3 giorni fa`.

* **Japanese** — `3日前に支払い`.

```elixir
{:sub, {:relative, :day, 0}, {:quantity, 3, "day"}}
```

### `slashed_year_first`

A date in figures with the year first and slashes.

* **English** — `2027/(06/05|6/5)`.

* **German** — `2027/(06/05|6/5)`.

* **French** — `2027/(06/05|6/5)`.

* **Spanish** — `2027/(06/05|6/5)`.

* **Italian** — `2027/(06/05|6/5)`.

* **Japanese** — `2027/(06/05|6/5)`.

```elixir
{:date, 2027, 6, 5}
```

### `weekday_after_next`

The weekday a week after the coming one.

* **English** — `[the ]Monday after next`.

* **German** — `[am ]übernächsten Montag`.

* **French** — not said: said with a length, `lundi en huit`.

* **Spanish** — not said: said with a length, `el lunes en una semana`.

* **Italian** — not said: said with a length, `lunedì tra due settimane`.

* **Japanese** — not said: said with a week, `再来週の月曜日`.

```elixir
{:add, {:weekday, :next, 1}, {:quantity, 1, "week"}}
```

### `weekday_before_last`

The weekday a week before the last one.

* **English** — `[the ]Monday before last`.

* **German** — `[am ]vorletzten Montag`.

* **French** — not said: said with a week.

* **Spanish** — not said: said with a week.

* **Italian** — not said: said with a week.

* **Japanese** — not said: said with a week, `先々週の月曜日`.

```elixir
{:sub, {:weekday, :last, 1}, {:quantity, 1, "week"}}
```

### `relative_day_at`

A time on a day so many days from today.

* **English** — `in 3 days at 3pm`; `3 days from now at 3pm`.

* **German** — `in 3 Tagen um 15 Uhr`.

* **French** — `dans 3 jours à 15h`.

* **Spanish** — `(en|dentro de) 3 días a las 15:00`.

* **Italian** — `(tra|fra) 3 giorni alle 15:00`.

* **Japanese** — `3日後の15時`.

```elixir
{:at, {:add, {:relative, :day, 0}, {:quantity, 3, "day"}}, {:time, 15, 0, 0}}
```

### `relative_day_after_its_time`

A time, and the day it is on counted from today.

* **English** — `call at 3pm in 2 days`; `3pm in 2 days`.

* **German** — `Anruf um 15 Uhr in 2 Tagen`.

* **French** — `appel à 15h dans 2 jours`.

* **Spanish** — `a las 15:00 en 2 días`.

* **Italian** — `alle 15:00 tra 2 giorni`.

* **Japanese** — not said: has the day first.

```elixir
{:at, {:add, {:relative, :day, 0}, {:quantity, 2, "day"}}, {:time, 15, 0, 0}}
```

### `day_of_no_month`

The next day of a month with that number.

* **English** — `[rent due] (the|on the|by the) 15th`.

* **German** — `(der|am|zum|bis zum) 15.`.

* **French** — `[loyer dû] le 15`.

* **Spanish** — `(el|el día) 15`.

* **Italian** — `(il|il giorno) 15`.

* **Japanese** — `15日[(に|まで)]`.

```elixir
{:day, :coming, 15}
```

### `day_of_no_month_at_time`

That day at a time.

* **English** — `the 15th at 3pm`.

* **German** — `am 15. um 15 Uhr`.

* **French** — `le 15 à 15h`.

* **Spanish** — `el 15 a las 15:00`.

* **Italian** — `il 15 alle 15:00`.

* **Japanese** — not said: a day and its time have a month too, `1月15日の15時`.

```elixir
{:at, {:day, :coming, 15}, {:time, 15, 0, 0}}
```

### `day_of_no_month_moved`

So long after that day.

* **English** — `the 15th + 3 days`.

* **German** — `der 15. + 3 Tage`.

* **French** — `le 15 + 3 jours`.

* **Spanish** — `el 15 + 3 días`.

* **Italian** — `il 15 + 3 giorni`.

* **Japanese** — `15日 + 3日間`.

```elixir
{:add, {:day, :coming, 15}, {:quantity, 3, "day"}}
```

### `day_after_another`

The day after another, in the words there are for it.

* **English** — `the day following June 1, 2027`.

* **German** — `der Folgetag des 1. Juni 2027`.

* **French** — `le lendemain du 1er juin 2027`.

* **Spanish** — `el día siguiente al 1 de junio de 2027`.

* **Italian** — `il giorno (dopo il|successivo al) 1 giugno 2027`.

* **Japanese** — `2027年6月1日の翌日`.

```elixir
{:add, {:date, 2027, 6, 1}, {:quantity, 1, "day"}}
```

### `day_before_another`

The day before another, in the words there are for it.

* **English** — `the (day preceding|eve of) June 1, 2027`.

* **German** — `der Vortag des 1. Juni 2027`.

* **French** — `la veille du 1er juin 2027`.

* **Spanish** — `(la víspera del|el día anterior al) 1 de junio de 2027`.

* **Italian** — `(la vigilia del|il giorno prima del) 1 giugno 2027`.

* **Japanese** — `2027年6月1日の前日`.

```elixir
{:sub, {:date, 2027, 6, 1}, {:quantity, 1, "day"}}
```

### `length_counted_from`

So long from a day that it starts on.

* **English** — `90 days (from|starting|starting from|beginning) June 1, 2027`.

* **German** — `90 Tage ab [dem] 1. Juni 2027`.

* **French** — `90 jours à (partir|compter) du 1er juin 2027`.

* **Spanish** — `90 días (desde el|a partir del) 1 de junio de 2027`.

* **Italian** — `90 giorni (dal|a partire dal) 1 giugno 2027`.

* **Japanese** — `2027年6月1日から90日`.

```elixir
{:add, {:date, 2027, 6, 1}, {:quantity, 90, "day"}}
```

### `weekday_on_day`

The next day that is both a weekday and a day of the month.

* **English** — `[next] Friday [the] 13th`.

* **German** — `Freitag, der 13.`; `Freitag 13.`.

* **French** — `vendredi [le] 13`.

* **Spanish** — `[el] viernes 13`.

* **Italian** — `venerdì 13`.

* **Japanese** — `13日の金曜日`; `13日金曜日`; `13日\(金\)`.

```elixir
{:named_day, 5, {:day, :coming, 13}}
```

### `last_weekday_on_day`

The last day before today that is both.

* **English** — `last Friday [the] 13th`.

* **German** — `letzter Freitag, der 13.`.

* **French** — `vendredi 13 dernier`; `vendredi dernier 13`.

* **Spanish** — `[el] viernes 13 pasado`.

* **Italian** — `venerdì 13 scorso`.

* **Japanese** — not said: says `前の` of a weekday and not of its day.

```elixir
{:named_day, 5, {:day, :last, 13}}
```

### `days_until_weekday_on_day`

The days to a day that is both.

* **English** — `days until Friday [the] 13th`.

* **German** — `Tage bis Freitag, dem 13.`.

* **French** — `jours jusqu'au vendredi 13`.

* **Spanish** — `días hasta el viernes 13`.

* **Italian** — `giorni fino a venerdì 13`.

* **Japanese** — `13日の金曜日まで何日`.

```elixir
{:until, "day", {:named_day, 5, {:day, :coming, 13}}}
```

### `weekday_on_day_at_time`

A day that is both, at a time.

* **English** — `Friday [the] 13th at 5pm`.

* **German** — `Freitag, der 13. um 17 Uhr`.

* **French** — `vendredi le 13 à 17h`.

* **Spanish** — `[el] viernes 13 a las 17:00`.

* **Italian** — `venerdì 13 alle 17:00`.

* **Japanese** — `13日\(金\)17時`.

```elixir
{:at, {:named_day, 5, {:day, :coming, 13}}, {:time, 17, 0, 0}}
```

### `weekday_on_day_moved`

So long after a day that is both.

* **English** — `3 days after Friday [the] 13th`.

* **German** — `3 Tage nach Freitag, dem 13.`.

* **French** — `3 jours après le vendredi 13`.

* **Spanish** — `3 días después del viernes 13`.

* **Italian** — `3 giorni dopo venerdì 13`.

* **Japanese** — `13日の金曜日の3日後`.

```elixir
{:add, {:named_day, 5, {:day, :coming, 13}}, {:quantity, 3, "day"}}
```

### `two_holidays`

Two days with a name, each the next there is.

* **English** — `Christmas (and|or) Easter`.

* **German** — `Weihnachten (und|oder) Ostern`.

* **French** — `Noël (et|ou) Pâques`.

* **Spanish** — `Navidad (y|o) Pascua`.

* **Italian** — `Natale (e|o) Pasqua`.

* **Japanese** — `クリスマス(と|か)イースター`.

```elixir
{:together, {:holiday, :nearest, "Christmas Day"}, {:holiday, :nearest, "Easter Sunday"}}
```

### `two_dates`

Two days of the year, each the next there is.

* **English** — `June 5 and July 10`.

* **German** — `5. Juni und 10. Juli`.

* **French** — `5 juin et 10 juillet`.

* **Spanish** — `5 de junio y 10 de julio`.

* **Italian** — `5 giugno e 10 luglio`.

* **Japanese** — `6月5日と7月10日`.

```elixir
{:together, {:date, :nearest, 6, 5}, {:date, :nearest, 7, 10}}
```

### `three_dates_of_a_month`

Three days that say their month once.

* **English** — `June 5, 10 and 15`.

* **German** — `5., 10. und 15. Juni`.

* **French** — `5, 10 et 15 juin`.

* **Spanish** — `5, 10 y 15 de junio`.

* **Italian** — `5, 10 e 15 giugno`.

* **Japanese** — `6月5日、10日と15日`.

```elixir
{:together, {:date, :nearest, 6, 5},
 {:together, {:date, :nearest, 6, 10}, {:date, :nearest, 6, 15}}}
```

### `two_weekdays`

Two weekdays to come.

* **English** — `Monday and Friday`.

* **German** — `Montag und Freitag`.

* **French** — `lundi et vendredi`.

* **Spanish** — `lunes y viernes`.

* **Italian** — `lunedì e venerdì`.

* **Japanese** — `月曜日と金曜日`.

```elixir
{:together, {:weekday, :coming, 1}, {:weekday, :coming, 5}}
```

### `two_weekdays_next_week`

Two weekdays of next week.

* **English** — `Monday and Friday next week`.

* **German** — `Montag und Freitag nächste Woche`.

* **French** — `lundi et vendredi de la semaine prochaine`.

* **Spanish** — `lunes y viernes de la próxima semana`.

* **Italian** — `lunedì e venerdì della prossima settimana`.

* **Japanese** — `来週の月曜日と金曜日`.

```elixir
{:together, {:weekday_in, 1, {:relative, :week, 1}}, {:weekday_in, 5, {:relative, :week, 1}}}
```

### `two_dates_of_a_year`

Two days of one year, which is said once.

* **English** — `June 5 and July 10, 2028`.

* **German** — `5. Juni und 10. Juli 2028`.

* **French** — `5 juin et 10 juillet 2028`.

* **Spanish** — `5 de junio y 10 de julio de 2028`.

* **Italian** — `5 giugno e 10 luglio 2028`.

* **Japanese** — not said: said with the year first, `2028年6月5日と7月10日`.

```elixir
{:together, {:date, 2028, 6, 5}, {:date, 2028, 7, 10}}
```

### `two_weekdays_at_a_time`

Two weekdays to come at a time that is said once.

* **English** — `Monday and Friday at 9am`; `9am on Monday and Friday`.

* **German** — `Montag und Freitag um 9 Uhr`.

* **French** — `lundi et vendredi à 9h`.

* **Spanish** — `lunes y viernes a las 9`.

* **Italian** — `lunedì e venerdì alle 9`.

* **Japanese** — `月曜日と金曜日の9時`.

```elixir
{:together, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}},
 {:at, {:weekday, :coming, 5}, {:time, 9, 0, 0}}}
```

### `days_until_two_holidays`

How many days until each of two days.

* **English** — `days until Christmas and Easter`.

* **German** — `Tage bis Weihnachten und Ostern`.

* **French** — `jours jusqu'à Noël et Pâques`.

* **Spanish** — `días hasta Navidad y Pascua`.

* **Italian** — `giorni fino a Natale e Pasqua`.

* **Japanese** — `クリスマスと復活祭まで何日`.

```elixir
{:together, {:until, "day", {:holiday, :nearest, "Christmas Day"}},
 {:until, "day", {:holiday, :nearest, "Easter Sunday"}}}
```

### `last_day_of_that_number`

The last day of a month with a number, before today.

* **English** — `last 13th`; `the last 13th`.

* **German** — `letzten 13.`; `am letzten 13.`.

* **French** — `le 13 dernier`; `le dernier 13`.

* **Spanish** — `el pasado 13`; `el 13 pasado`.

* **Italian** — `lo scorso 13`; `il 13 scorso`.

* **Japanese** — not said: a length, as the next 13 days are.

```elixir
{:day, :last, 13}
```

### `next_day_of_that_number`

The next day of a month with a number.

* **English** — `next 13th`; `the next 13th`.

* **German** — `nächsten 13.`; `am nächsten 13.`.

* **French** — `le 13 prochain`; `le prochain 13`.

* **Spanish** — `el próximo 13`; `el 13 próximo`.

* **Italian** — `il prossimo 13`; `il 13 prossimo`.

* **Japanese** — not said: a length, as the next 13 days are.

```elixir
{:day, :coming, 13}
```

### `named_day_and_holiday`

A weekday on a day of the month, and a day with a name.

* **English** — `Friday the 13th and Christmas`; `Friday, the 13th and Christmas`.

* **German** — `Freitag, der 13. und Weihnachten`.

* **French** — `vendredi 13 et Noël`.

* **Spanish** — `viernes 13 y Navidad`.

* **Italian** — `venerdì 13 e Natale`.

* **Japanese** — `13日の金曜日とクリスマス`.

```elixir
{:together, {:named_day, 5, {:day, :coming, 13}}, {:holiday, :nearest, "Christmas Day"}}
```

### `two_named_days_of_one_weekday`

A weekday on either of two days of the month.

* **English** — `Friday the 13th and 20th`.

* **German** — `Freitag, der 13. und 20.`.

* **French** — `vendredi 13 et 20`.

* **Spanish** — `viernes 13 y 20`.

* **Italian** — `venerdì 13 e 20`.

* **Japanese** — `13日の金曜日と20日の金曜日`.

```elixir
{:together, {:named_day, 5, {:day, :coming, 13}}, {:named_day, 5, {:day, :coming, 20}}}
```

### `day_of_month_and_holiday`

A day of the month, and a day with a name.

* **English** — `the 13th and Christmas`.

* **German** — `der 13. und Weihnachten`.

* **French** — `le 13 et Noël`.

* **Spanish** — `el 13 y Navidad`.

* **Italian** — `il 13 e Natale`.

* **Japanese** — `13日とクリスマス`.

```elixir
{:together, {:day, :coming, 13}, {:holiday, :nearest, "Christmas Day"}}
```

### `named_day_and_holiday_at_time`

A weekday on a day of the month and a day with a name, each at one time.

* **English** — `Friday the 13th and Christmas at 9am`.

* **German** — `Freitag, der 13. und Weihnachten um 9 Uhr`.

* **French** — `vendredi 13 et Noël à 9h`.

* **Spanish** — `viernes 13 y Navidad a las 9:00`.

* **Italian** — `venerdì 13 e Natale alle 9:00`.

* **Japanese** — `13日の金曜日とクリスマスの午前9時`.

```elixir
{:together, {:at, {:named_day, 5, {:day, :coming, 13}}, {:time, 9, 0, 0}},
 {:at, {:holiday, :nearest, "Christmas Day"}, {:time, 9, 0, 0}}}
```

### `two_weekdays_of_the_week_said_first`

Two weekdays of a week, which Japanese says before them.

* **English** — `Monday and Wednesday next week`.

* **German** — `Montag und Mittwoch nächste Woche`.

* **French** — `lundi et mercredi de la semaine prochaine`.

* **Spanish** — `lunes y miércoles de la próxima semana`.

* **Italian** — `lunedì e mercoledì della prossima settimana`.

* **Japanese** — `来週の月曜日と水曜日`.

```elixir
{:together, {:weekday_in, 1, {:relative, :week, 1}}, {:weekday_in, 3, {:relative, :week, 1}}}
```

### `days_before_two_holidays`

So many days before each of two days with a name.

* **English** — `3 days before Christmas (and|or) Easter`.

* **German** — `3 Tage vor Weihnachten und Ostern`.

* **French** — `3 jours avant Noël et Pâques`.

* **Spanish** — `3 días antes de Navidad y Pascua`.

* **Italian** — `3 giorni prima di Natale e Pasqua`.

* **Japanese** — `クリスマスとイースターの3日前`.

```elixir
{:together, {:sub, {:holiday, :nearest, "Christmas Day"}, {:quantity, 3, "day"}},
 {:sub, {:holiday, :nearest, "Easter Sunday"}, {:quantity, 3, "day"}}}
```

### `workdays_before_two_holidays`

So many working days before each of two days with a name.

* **English** — `2 workdays before Christmas and Easter`.

* **German** — `2 Werktage vor Weihnachten und Ostern`.

* **French** — `2 jours ouvrés avant Noël et Pâques`.

* **Spanish** — `2 días laborables antes de Navidad y Pascua`.

* **Italian** — `2 giorni lavorativi prima di Natale e Pasqua`.

* **Japanese** — `クリスマスとイースターの2営業日前`.

```elixir
{:together, {:workdays, -2, {:holiday, :nearest, "Christmas Day"}},
 {:workdays, -2, {:holiday, :nearest, "Easter Sunday"}}}
```

### `half_a_day_before_a_holiday`

Half a day before a day with a name, which is noon of the one before it.

* **English** — `half a day before Christmas`.

* **German** — `einen halben Tag vor Weihnachten`.

* **French** — `une demi-journée avant Noël`.

* **Spanish** — `medio día antes de Navidad`.

* **Italian** — `mezza giornata prima di Natale`.

* **Japanese** — `クリスマスの半日前`.

```elixir
{:sub, {:holiday, :nearest, "Christmas Day"}, {:quantity, 0.5, "day"}}
```

### `days_and_a_half_from_now`

So many days and a half from now.

* **English** — `2.5 days from now`; `in 2.5 days`.

* **German** — `in 2,5 Tagen`.

* **French** — `dans 2,5 jours`.

* **Spanish** — `en 2,5 días`.

* **Italian** — `tra 2,5 giorni`.

* **Japanese** — `2.5日後`.

```elixir
{:add, :now, {:quantity, 2.5, "day"}}
```

### `holiday`

A day with a name, the nearest one there is.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "New Year’s Eve", "Halloween"]`.

* **English** — where `holiday` is `"Christmas Day"`, `[when is] Christmas[?]`; where `holiday` is `"Easter Sunday"`, `[when is] Easter[?]`; where `holiday` is `"New Year’s Eve"`, `[when is] New Year's Eve[?]`; where `holiday` is `"Halloween"`, `[when is] Halloween[?]`.

* **German** — where `holiday` is `"Christmas Day"`, `[wann ist] Weihnachten[?]`; where `holiday` is `"Easter Sunday"`, `[wann ist] Ostern[?]`; where `holiday` is `"New Year’s Eve"`, `[wann ist] Silvester[?]`; where `holiday` is `"Halloween"`, `[wann ist] Halloween[?]`.

* **French** — where `holiday` is `"Christmas Day"`, `[quand est] Noël[ ?]`; where `holiday` is `"Easter Sunday"`, `[quand est] Pâques[ ?]`; where `holiday` is `"New Year’s Eve"`, `[quand est] la Saint-Sylvestre[ ?]`; where `holiday` is `"Halloween"`, `[quand est] Halloween[ ?]`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `Navidad`; where `holiday` is `"Easter Sunday"`, `Pascua`; where `holiday` is `"New Year’s Eve"`, `Nochevieja`; where `holiday` is `"Halloween"`, `Halloween`.

* **Italian** — where `holiday` is `"Christmas Day"`, `[quando è] Natale[?]`; where `holiday` is `"Easter Sunday"`, `[quando è] Pasqua[?]`; where `holiday` is `"New Year’s Eve"`, `[quando è] San Silvestro[?]`; where `holiday` is `"Halloween"`, `[quando è] Halloween[?]`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `クリスマス`; where `holiday` is `"Easter Sunday"`, `イースター`; where `holiday` is `"New Year’s Eve"`, `大晦日`; where `holiday` is `"Halloween"`, `ハロウィン`.

```elixir
{:holiday, :nearest, {:slot, :holiday}}
```

### `holiday_in_year`

A day with a name, in a year.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* `{year}` is a `year`: `[2027, 2028, 2031]`.

* **English** — where `holiday` is `"Christmas Day"`, `Christmas [in] {year}`; where `holiday` is `"Easter Sunday"`, `Easter [in] {year}`; where `holiday` is `"Halloween"`, `Halloween [in] {year}`.

* **German** — where `holiday` is `"Christmas Day"`, `Weihnachten {year}`; where `holiday` is `"Easter Sunday"`, `Ostern {year}`; where `holiday` is `"Halloween"`, `Halloween {year}`.

* **French** — where `holiday` is `"Christmas Day"`, `Noël {year}`; where `holiday` is `"Easter Sunday"`, `Pâques {year}`; where `holiday` is `"Halloween"`, `Halloween {year}`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `Navidad [de] {year}`; where `holiday` is `"Easter Sunday"`, `Pascua [de] {year}`; where `holiday` is `"Halloween"`, `Halloween [de] {year}`.

* **Italian** — where `holiday` is `"Christmas Day"`, `Natale [del] {year}`; where `holiday` is `"Easter Sunday"`, `Pasqua [del] {year}`; where `holiday` is `"Halloween"`, `Halloween [del] {year}`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `{year}年のクリスマス`; where `holiday` is `"Easter Sunday"`, `{year}年のイースター`; where `holiday` is `"Halloween"`, `{year}年のハロウィン`.

```elixir
{:holiday, {:slot, :year}, {:slot, :holiday}}
```

### `holiday_next_year`

A day with a name, in the year after this one.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* **English** — where `holiday` is `"Christmas Day"`, `Christmas next year`; where `holiday` is `"Easter Sunday"`, `Easter next year`; where `holiday` is `"Halloween"`, `Halloween next year`.

* **German** — where `holiday` is `"Christmas Day"`, `Weihnachten nächstes Jahr`; where `holiday` is `"Easter Sunday"`, `Ostern nächstes Jahr`; where `holiday` is `"Halloween"`, `Halloween nächstes Jahr`.

* **French** — where `holiday` is `"Christmas Day"`, `Noël l'année prochaine`; where `holiday` is `"Easter Sunday"`, `Pâques l'année prochaine`; where `holiday` is `"Halloween"`, `Halloween l'année prochaine`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `Navidad del próximo año`; where `holiday` is `"Easter Sunday"`, `Pascua del próximo año`; where `holiday` is `"Halloween"`, `Halloween del próximo año`.

* **Italian** — where `holiday` is `"Christmas Day"`, `Natale (dell'anno prossimo|del prossimo anno)`; where `holiday` is `"Easter Sunday"`, `Pasqua (dell'anno prossimo|del prossimo anno)`; where `holiday` is `"Halloween"`, `Halloween (dell'anno prossimo|del prossimo anno)`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `来年のクリスマス`; where `holiday` is `"Easter Sunday"`, `来年のイースター`; where `holiday` is `"Halloween"`, `来年のハロウィン`.

```elixir
{:holiday, {:relative, 1}, {:slot, :holiday}}
```

### `last_holiday`

The last day of a name there was.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* **English** — where `holiday` is `"Christmas Day"`, `last Christmas`; where `holiday` is `"Easter Sunday"`, `last Easter`; where `holiday` is `"Halloween"`, `last Halloween`.

* **German** — where `holiday` is `"Christmas Day"`, `letztes Weihnachten`; where `holiday` is `"Easter Sunday"`, `letztes Ostern`; where `holiday` is `"Halloween"`, `letztes Halloween`.

* **French** — where `holiday` is `"Christmas Day"`, `Noël dernier`; where `holiday` is `"Easter Sunday"`, `Pâques dernier`; where `holiday` is `"Halloween"`, `Halloween dernier`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `Navidad (pasado|pasada)`; where `holiday` is `"Easter Sunday"`, `Pascua (pasado|pasada)`; where `holiday` is `"Halloween"`, `Halloween (pasado|pasada)`.

* **Italian** — where `holiday` is `"Christmas Day"`, `Natale scorso`, `lo scorso Natale`; where `holiday` is `"Easter Sunday"`, `Pasqua scorsa`, `la scorsa Pasqua`; where `holiday` is `"Halloween"`, `Halloween scorso`, `lo scorso Halloween`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `前のクリスマス`; where `holiday` is `"Easter Sunday"`, `前のイースター`; where `holiday` is `"Halloween"`, `前のハロウィン`.

```elixir
{:holiday, :last, {:slot, :holiday}}
```

### `next_holiday`

The next day of a name there is.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* **English** — where `holiday` is `"Christmas Day"`, `next Christmas`; where `holiday` is `"Easter Sunday"`, `next Easter`; where `holiday` is `"Halloween"`, `next Halloween`.

* **German** — where `holiday` is `"Christmas Day"`, `nächstes Weihnachten`; where `holiday` is `"Easter Sunday"`, `nächstes Ostern`; where `holiday` is `"Halloween"`, `nächstes Halloween`.

* **French** — where `holiday` is `"Christmas Day"`, `Noël prochain`; where `holiday` is `"Easter Sunday"`, `Pâques prochain`; where `holiday` is `"Halloween"`, `Halloween prochain`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `(próximo|próxima) Navidad`, `Navidad que viene`; where `holiday` is `"Easter Sunday"`, `(próximo|próxima) Pascua`, `Pascua que viene`; where `holiday` is `"Halloween"`, `(próximo|próxima) Halloween`, `Halloween que viene`.

* **Italian** — where `holiday` is `"Christmas Day"`, `[il ]prossimo Natale`, `Natale prossimo`; where `holiday` is `"Easter Sunday"`, `[la ]prossima Pasqua`, `Pasqua prossima`; where `holiday` is `"Halloween"`, `[il ]prossimo Halloween`, `Halloween prossimo`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `次のクリスマス`; where `holiday` is `"Easter Sunday"`, `次のイースター`; where `holiday` is `"Halloween"`, `次のハロウィン`.

```elixir
{:holiday, :next, {:slot, :holiday}}
```

### `days_until_holiday`

How many days it is until a day with a name.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "New Year’s Eve", "Halloween"]`.

* **English** — where `holiday` is `"Christmas Day"`, `[how many] days until Christmas[?]`; where `holiday` is `"Easter Sunday"`, `[how many] days until Easter[?]`; where `holiday` is `"New Year’s Eve"`, `[how many] days until New Year's Eve[?]`; where `holiday` is `"Halloween"`, `[how many] days until Halloween[?]`.

* **German** — where `holiday` is `"Christmas Day"`, `[wie viele] Tage bis Weihnachten[?]`; where `holiday` is `"Easter Sunday"`, `[wie viele] Tage bis Ostern[?]`; where `holiday` is `"New Year’s Eve"`, `[wie viele] Tage bis Silvester[?]`; where `holiday` is `"Halloween"`, `[wie viele] Tage bis Halloween[?]`.

* **French** — where `holiday` is `"Christmas Day"`, `[combien de] jours (avant|jusqu'à) Noël`; where `holiday` is `"Easter Sunday"`, `[combien de] jours (avant|jusqu'à) Pâques`; where `holiday` is `"New Year’s Eve"`, `[combien de] jours (avant|jusqu'à) la Saint-Sylvestre`; where `holiday` is `"Halloween"`, `[combien de] jours (avant|jusqu'à) Halloween`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `[cuántos] días hasta Navidad`; where `holiday` is `"Easter Sunday"`, `[cuántos] días hasta Pascua`; where `holiday` is `"New Year’s Eve"`, `[cuántos] días hasta Nochevieja`; where `holiday` is `"Halloween"`, `[cuántos] días hasta Halloween`.

* **Italian** — where `holiday` is `"Christmas Day"`, `[quanti] giorni fino a Natale[?]`, `quanti giorni mancano a Natale[?]`; where `holiday` is `"Easter Sunday"`, `[quanti] giorni fino a Pasqua[?]`; where `holiday` is `"New Year’s Eve"`, `[quanti] giorni fino a San Silvestro[?]`; where `holiday` is `"Halloween"`, `[quanti] giorni fino a Halloween[?]`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `クリスマスまで[あと]何日`; where `holiday` is `"Easter Sunday"`, `イースターまで[あと]何日`; where `holiday` is `"New Year’s Eve"`, `大晦日まで[あと]何日`; where `holiday` is `"Halloween"`, `ハロウィンまで[あと]何日`.

```elixir
{:until, "day", {:holiday, :nearest, {:slot, :holiday}}}
```

### `after_holiday`

A length of time after a day with a name.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* `{length}` is a `length`: `[{3, :day}, {2, :week}]`.

* **English** — where `holiday` is `"Christmas Day"`, `{length} after Christmas`; where `holiday` is `"Easter Sunday"`, `{length} after Easter`; where `holiday` is `"Halloween"`, `{length} after Halloween`.

* **German** — where `holiday` is `"Christmas Day"`, `{length} nach Weihnachten`; where `holiday` is `"Easter Sunday"`, `{length} nach Ostern`; where `holiday` is `"Halloween"`, `{length} nach Halloween`.

* **French** — where `holiday` is `"Christmas Day"`, `{length} après Noël`; where `holiday` is `"Easter Sunday"`, `{length} après Pâques`; where `holiday` is `"Halloween"`, `{length} après Halloween`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `{length} después de Navidad`; where `holiday` is `"Easter Sunday"`, `{length} después de Pascua`; where `holiday` is `"Halloween"`, `{length} después de Halloween`.

* **Italian** — where `holiday` is `"Christmas Day"`, `{length} dopo Natale`; where `holiday` is `"Easter Sunday"`, `{length} dopo Pasqua`; where `holiday` is `"Halloween"`, `{length} dopo Halloween`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `クリスマスの{length}後`; where `holiday` is `"Easter Sunday"`, `イースターの{length}後`; where `holiday` is `"Halloween"`, `ハロウィンの{length}後`.

```elixir
{:add, {:holiday, :nearest, {:slot, :holiday}}, {:slot, :length}}
```

### `before_holiday`

A length of time before a day with a name.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* `{length}` is a `length`: `[{3, :day}, {2, :week}]`.

* **English** — where `holiday` is `"Christmas Day"`, `{length} before Christmas`; where `holiday` is `"Easter Sunday"`, `{length} before Easter`; where `holiday` is `"Halloween"`, `{length} before Halloween`.

* **German** — where `holiday` is `"Christmas Day"`, `{length} vor Weihnachten`; where `holiday` is `"Easter Sunday"`, `{length} vor Ostern`; where `holiday` is `"Halloween"`, `{length} vor Halloween`.

* **French** — where `holiday` is `"Christmas Day"`, `{length} avant Noël`; where `holiday` is `"Easter Sunday"`, `{length} avant Pâques`; where `holiday` is `"Halloween"`, `{length} avant Halloween`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `{length} antes de Navidad`; where `holiday` is `"Easter Sunday"`, `{length} antes de Pascua`; where `holiday` is `"Halloween"`, `{length} antes de Halloween`.

* **Italian** — where `holiday` is `"Christmas Day"`, `{length} prima di Natale`; where `holiday` is `"Easter Sunday"`, `{length} prima di Pasqua`; where `holiday` is `"Halloween"`, `{length} prima di Halloween`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `クリスマスの{length}前`; where `holiday` is `"Easter Sunday"`, `イースターの{length}前`; where `holiday` is `"Halloween"`, `ハロウィンの{length}前`.

```elixir
{:sub, {:holiday, :nearest, {:slot, :holiday}}, {:slot, :length}}
```

### `every_holiday`

A day with a name, in every year.

* `{holiday}` is a `choice`: `["Christmas Day", "Easter Sunday", "Halloween"]`.

* **English** — where `holiday` is `"Christmas Day"`, `every Christmas`, `Christmas every year`; where `holiday` is `"Easter Sunday"`, `every Easter`, `Easter every year`; where `holiday` is `"Halloween"`, `every Halloween`, `Halloween every year`.

* **German** — where `holiday` is `"Christmas Day"`, `jedes Weihnachten`; where `holiday` is `"Easter Sunday"`, `jedes Ostern`; where `holiday` is `"Halloween"`, `jedes Halloween`.

* **French** — where `holiday` is `"Christmas Day"`, `chaque Noël`; where `holiday` is `"Easter Sunday"`, `chaque Pâques`; where `holiday` is `"Halloween"`, `chaque Halloween`.

* **Spanish** — where `holiday` is `"Christmas Day"`, `cada Navidad`; where `holiday` is `"Easter Sunday"`, `cada Pascua`; where `holiday` is `"Halloween"`, `cada Halloween`.

* **Italian** — where `holiday` is `"Christmas Day"`, `ogni Natale`; where `holiday` is `"Easter Sunday"`, `ogni Pasqua`; where `holiday` is `"Halloween"`, `ogni Halloween`.

* **Japanese** — where `holiday` is `"Christmas Day"`, `毎年クリスマス`; where `holiday` is `"Easter Sunday"`, `毎年イースター`; where `holiday` is `"Halloween"`, `毎年ハロウィン`.

```elixir
{:repeat, {1, "year"}, [holiday: {:slot, :holiday}], []}
```

### `mothers_day`

A day whose date is that of the reader's territory.

* `{year}` is a `year`: `[2027, 2028, 2031]`.

* **English** — `Mother's Day {year}`.

* **German** — `Muttertag {year}`.

* **French** — `fête des mères {year}`.

* **Spanish** — `Día de la Madre {year}`.

* **Italian** — `Festa della mamma {year}`.

* **Japanese** — `{year}年の母の日`.

```elixir
{:holiday, {:slot, :year}, "Mother’s Day"}
```

## Edges

The start and the end of a period, which are days, and its early, middle and late parts, which are not.

### `start_of_month`

The first day of a month, said as its start.

* `{month}` is a `month`: `[2, 6, 12]`.

* **English** — `[the] (start|beginning) of {month}`.

* **German** — `(Anfang|Beginn) {month}`.

* **French** — `[le] début {month}`.

* **Spanish** — `[el] (inicio|comienzo|principio) de {month}`.

* **Italian** — `[l']inizio di {month}`; `inizio {month}`.

* **Japanese** — `{month}の(初日|最初の日)`.

```elixir
{:date, :nearest, {:slot, :month}, 1}
```

### `end_of_month`

The last day of a month, said as its end.

* `{month}` is a `month`: `[2, 6, 12]`.

* **English** — `[at] [the] end of {month}`.

* **German** — `[bis] Ende {month}`.

* **French** — `[la] fin {month}`.

* **Spanish** — `[el] (fin|final) de {month}`.

* **Italian** — `[la] fine di {month}`; `[a] fine {month}`.

* **Japanese** — `{month}末`; `{month}の末日`.

```elixir
{:nth, -1, :day, {:month, :nearest, {:slot, :month}}}
```

### `end_of_stated_month`

The last day of a month in a year.

* `{month}` is a `month`: `[2, 6]`.

* `{year}` is a `year`: `[2028]`.

* **English** — `[the] end of {month} {year}`.

* **German** — `Ende {month} {year}`.

* **French** — `[la] fin {month} {year}`.

* **Spanish** — `[el] (fin|final) de {month} de {year}`.

* **Italian** — `[la] fine di {month} {year}`; `fine {month} {year}`.

* **Japanese** — `{year}年{month}末`.

```elixir
{:nth, -1, :day, {:month, {:slot, :year}, {:slot, :month}}}
```

### `edge_of_year`

The first or the last day of a year.

* `{position}` is a `choice`: `[1, -1]`.

* `{year}` is a `year`: `[2027]`.

* **English** — where `position` is `1`, `[the] (start|beginning|first day) of {year}`; where `position` is `-1`, `[the] (end|last day) of {year}`.

* **German** — where `position` is `1`, `(Anfang|Beginn) {year}`; where `position` is `-1`, `Ende {year}`.

* **French** — where `position` is `1`, `[le] début (de |){year}`; where `position` is `-1`, `[la] fin (de |){year}`.

* **Spanish** — where `position` is `1`, `[el] (inicio|comienzo) de {year}`; where `position` is `-1`, `[el] (fin|final) de {year}`.

* **Italian** — where `position` is `1`, `[l']inizio del {year}`; where `position` is `-1`, `[la] fine del {year}`.

* **Japanese** — where `position` is `1`, `{year}年初`; where `position` is `-1`, `{year}年末`.

```elixir
{:nth, {:slot, :position}, :day, {:year, {:slot, :year}}}
```

### `edge_of_quarter`

The first or the last day of a quarter.

* `{position}` is a `choice`: `[1, -1]`.

* **English** — where `position` is `1`, `[the] (start|beginning|first day) of Q2 2027`; where `position` is `-1`, `[the] (end|last day) of (Q2|the second quarter of) 2027`.

* **German** — where `position` is `1`, `Anfang Q2 2027`; where `position` is `-1`, `Ende Q2 2027`, `Ende des zweiten Quartals 2027`.

* **French** — where `position` is `1`, `début (T2|Q2) 2027`; where `position` is `-1`, `fin (T2|Q2) 2027`, `fin du deuxième trimestre 2027`.

* **Spanish** — where `position` is `1`, `inicio del (T2|Q2) 2027`; where `position` is `-1`, `fin del (T2|Q2) 2027`, `fin del segundo trimestre de 2027`.

* **Italian** — where `position` is `1`, `inizio del (T2|Q2) 2027`; where `position` is `-1`, `fine del (T2|Q2) 2027`, `fine del secondo trimestre del 2027`.

* **Japanese** — not said: a quarter by its first and last month.

```elixir
{:nth, {:slot, :position}, :day, {:quarter, 2027, 2}}
```

### `stretch_of_month`

The early, the middle or the late part of a month, answered with the month.

* `{part}` is a `choice`: `[:early, :middle, :late]`.

* `{month}` is a `month`: `[3, 6, 11]`.

* **English** — where `part` is `:early`, `[in] early {month}`; where `part` is `:middle`, `mid(-| ){month}`, `[in the] middle of {month}`; where `part` is `:late`, `[in] late {month}`.

* **German** — where `part` is `:middle`, `Mitte {month}`; where `part` is `:early` or `:late`, not said: Anfang and Ende, which are the edges.

* **French** — where `part` is `:middle`, `[à la] mi-{month}`; where `part` is `:early` or `:late`, not said: début and fin, which are the edges.

* **Spanish** — where `part` is `:early`, `[a] (principios|comienzos) de {month}`; where `part` is `:middle`, `[a] mediados de {month}`; where `part` is `:late`, `[a] (finales|fines) de {month}`.

* **Italian** — where `part` is `:early`, `[(i|ai)] primi di {month}`; where `part` is `:middle`, `[a] metà {month}`, `[a] metà di {month}`; where `part` is `:late`, `verso [la] fine [di] {month}`.

* **Japanese** — where `part` is `:early`, `{month}[の](上旬|初め)`; where `part` is `:middle`, `{month}[の](中旬|半ば)`; where `part` is `:late`, `{month}[の]下旬`.

```elixir
{:stretch, {:slot, :part}, {:month, :nearest, {:slot, :month}}}
```

### `stretch_of_year`

The early, the middle or the late part of a year, answered with the year.

* `{part}` is a `choice`: `[:early, :middle, :late]`.

* `{year}` is a `year`: `[2027]`.

* **English** — where `part` is `:early`, `early {year}`; where `part` is `:middle`, `mid(-| ){year}`, `[the] middle of {year}`; where `part` is `:late`, `late {year}`.

* **German** — where `part` is `:middle`, `Mitte {year}`; where `part` is `:early` or `:late`, not said: Anfang and Ende, which are the edges.

* **French** — where `part` is `:middle`, `mi-{year}`; where `part` is `:early` or `:late`, not said: début and fin, which are the edges.

* **Spanish** — where `part` is `:early`, `[a] principios de {year}`; where `part` is `:middle`, `[a] mediados de {year}`; where `part` is `:late`, `[a] finales de {year}`.

* **Italian** — where `part` is `:early`, `[(i|ai)] primi del {year}`; where `part` is `:middle`, `[a] metà [del] {year}`; where `part` is `:late`, `verso la fine del {year}`.

* **Japanese** — where `part` is `:early`, `{year}年初め`; where `part` is `:middle` or `:late`, not said: a month.

```elixir
{:stretch, {:slot, :part}, {:year, {:slot, :year}}}
```

### `edge_of_this_period`

The first or the last day of the period it is now.

* `{position}` is a `choice`: `[1, -1]`.

* `{unit}` is a `choice`: `[:week, :month, :quarter, :year]`.

* **English** — where `position` is `1` and `unit` is `:week`, `[the] (start|beginning) of (the|this) week`; where `position` is `-1` and `unit` is `:week`, `[the] end of (the|this) week`; where `position` is `1` and `unit` is `:month`, `[the] (start|beginning) of (the|this) month`; where `position` is `-1` and `unit` is `:month`, `[the] end of (the|this) month`, `end of month`, `month(-| )end`; where `position` is `1` and `unit` is `:quarter`, `[the] (start|beginning) of (the|this) quarter`; where `position` is `-1` and `unit` is `:quarter`, `[the] end of (the|this) quarter`, `quarter(-| )end`; where `position` is `1` and `unit` is `:year`, `[the] (start|beginning) of (the|this) year`; where `position` is `-1` and `unit` is `:year`, `[the] end of (the|this) year`, `year(-| )end`.

* **German** — where `position` is `1` and `unit` is `:week`, `Anfang (der|dieser) Woche`; where `position` is `-1` and `unit` is `:week`, `Ende (der|dieser) Woche`; where `position` is `1` and `unit` is `:month`, `Anfang (des|dieses) Monats`, `Monatsanfang`, `Monatsbeginn`; where `position` is `-1` and `unit` is `:month`, `[am] Ende (des|dieses) Monats`, `Monatsende`; where `position` is `1` and `unit` is `:quarter`, `Anfang des Quartals`, `Quartalsbeginn`; where `position` is `-1` and `unit` is `:quarter`, `Ende des Quartals`, `Quartalsende`; where `position` is `1` and `unit` is `:year`, `Anfang (des|dieses) Jahres`, `Jahresbeginn`; where `position` is `-1` and `unit` is `:year`, `Ende (des|dieses) Jahres`, `Jahresende`.

* **French** — where `position` is `1` and `unit` is `:week`, `[le] début de (la|cette) semaine`; where `position` is `-1` and `unit` is `:week`, `[la] fin de (la|cette) semaine`; where `position` is `1` and `unit` is `:month`, `[le] début (du|de ce) mois`; where `position` is `-1` and `unit` is `:month`, `[la] fin (du|de ce) mois`, `fin de mois`; where `position` is `1` and `unit` is `:quarter`, `[le] début (du|de ce) trimestre`; where `position` is `-1` and `unit` is `:quarter`, `[la] fin (du|de ce) trimestre`; where `position` is `1` and `unit` is `:year`, `[le] début de (l'|cette )année`; where `position` is `-1` and `unit` is `:year`, `[la] fin de (l'|cette )année`, `fin d'année`.

* **Spanish** — where `position` is `1` and `unit` is `:week`, `[el] inicio de (la|esta) semana`; where `position` is `-1` and `unit` is `:week`, `[el] (fin|final) de (la|esta) semana`; where `position` is `1` and `unit` is `:month`, `[el] inicio (del|de este) mes`; where `position` is `-1` and `unit` is `:month`, `[el] fin (del|de este|de) mes`; where `position` is `1` and `unit` is `:quarter`, `[el] inicio (del|de este) trimestre`; where `position` is `-1` and `unit` is `:quarter`, `[el] fin (del|de este) trimestre`; where `position` is `1` and `unit` is `:year`, `[el] inicio (del|de este) año`; where `position` is `-1` and `unit` is `:year`, `[el] fin (del|de este|de) año`.

* **Italian** — where `position` is `1` and `unit` is `:week`, `[l']inizio (della|di questa) settimana`; where `position` is `-1` and `unit` is `:week`, `[la] fine (della|di questa) settimana`; where `position` is `1` and `unit` is `:month`, `[l']inizio (del|di questo) mese`; where `position` is `-1` and `unit` is `:month`, `[la] fine (del|di questo) mese`, `[a] fine mese`; where `position` is `1` and `unit` is `:quarter`, `[l']inizio (del|di questo) trimestre`; where `position` is `-1` and `unit` is `:quarter`, `[la] fine (del|di questo) trimestre`; where `position` is `1` and `unit` is `:year`, `[l']inizio (dell'anno|di quest'anno)`; where `position` is `-1` and `unit` is `:year`, `[la] fine (dell'anno|di quest'anno)`, `[a] fine anno`.

* **Japanese** — where `position` is `1` and `unit` is `:week`, `今週の初日`; where `position` is `-1` and `unit` is `:week`, `今週の最終日`; where `position` is `1` and `unit` is `:month`, `月初`, `今月の初日`; where `position` is `-1` and `unit` is `:month`, `[今]月末`; where `position` is `1` and `unit` is `:quarter`, `今四半期の初日`; where `position` is `-1` and `unit` is `:quarter`, `今四半期の最終日`; where `position` is `1` and `unit` is `:year`, `年初`, `今年の初日`; where `position` is `-1` and `unit` is `:year`, `年末`, `今年の最終日`.

```elixir
{:nth, {:slot, :position}, :day, {:relative, {:slot, :unit}, 0}}
```

### `edge_of_next_period`

The first or the last day of the period after this one.

* `{position}` is a `choice`: `[1, -1]`.

* `{unit}` is a `choice`: `[:week, :month, :year]`.

* **English** — where `position` is `1` and `unit` is `:week`, `[the] (start|beginning) of next week`; where `position` is `-1` and `unit` is `:week`, `[the] end of next week`; where `position` is `1` and `unit` is `:month`, `[the] (start|beginning) of next month`; where `position` is `-1` and `unit` is `:month`, `[the] end of next month`; where `position` is `1` and `unit` is `:year`, `[the] (start|beginning) of next year`; where `position` is `-1` and `unit` is `:year`, `[the] end of next year`.

* **German** — where `position` is `1` and `unit` is `:week`, `Anfang nächster Woche`; where `position` is `-1` and `unit` is `:week`, `Ende (nächster|der nächsten) Woche`; where `position` is `1` and `unit` is `:month`, `Anfang (nächsten|des nächsten) Monats`; where `position` is `-1` and `unit` is `:month`, `Ende (nächsten|des nächsten) Monats`; where `position` is `1` and `unit` is `:year`, `Anfang (nächsten|des nächsten) Jahres`; where `position` is `-1` and `unit` is `:year`, `Ende (nächsten|des nächsten) Jahres`.

* **French** — where `position` is `1` and `unit` is `:week`, `[le] début de la semaine prochaine`; where `position` is `-1` and `unit` is `:week`, `[la] fin de la semaine prochaine`; where `position` is `1` and `unit` is `:month`, `[le] début du mois prochain`; where `position` is `-1` and `unit` is `:month`, `[la] fin du mois prochain`; where `position` is `1` and `unit` is `:year`, `[le] début de l'année prochaine`; where `position` is `-1` and `unit` is `:year`, `[la] fin de l'année prochaine`.

* **Spanish** — where `position` is `1` and `unit` is `:week`, `[el] inicio de la (próxima semana|semana que viene)`; where `position` is `-1` and `unit` is `:week`, `[el] fin de la (próxima semana|semana que viene)`; where `position` is `1` and `unit` is `:month`, `[el] inicio del (próximo mes|mes que viene)`; where `position` is `-1` and `unit` is `:month`, `[el] fin del (próximo mes|mes que viene)`; where `position` is `1` and `unit` is `:year`, `[el] inicio del (próximo año|año que viene)`; where `position` is `-1` and `unit` is `:year`, `[el] fin del (próximo año|año que viene)`.

* **Italian** — where `position` is `1` and `unit` is `:week`, `[l']inizio della (prossima settimana|settimana prossima)`; where `position` is `-1` and `unit` is `:week`, `[la] fine della (prossima settimana|settimana prossima)`; where `position` is `1` and `unit` is `:month`, `[l']inizio del (prossimo mese|mese prossimo)`; where `position` is `-1` and `unit` is `:month`, `[la] fine del (prossimo mese|mese prossimo)`; where `position` is `1` and `unit` is `:year`, `[l']inizio (del prossimo anno|dell'anno prossimo)`; where `position` is `-1` and `unit` is `:year`, `[la] fine (del prossimo anno|dell'anno prossimo)`.

* **Japanese** — where `position` is `1` and `unit` is `:week`, `来週の初日`; where `position` is `-1` and `unit` is `:week`, `来週の最終日`; where `position` is `1` and `unit` is `:month`, `来月の初日`; where `position` is `-1` and `unit` is `:month`, `来月末`; where `position` is `1` and `unit` is `:year`, `来年の初日`; where `position` is `-1` and `unit` is `:year`, `来年末`.

```elixir
{:nth, {:slot, :position}, :day, {:relative, {:slot, :unit}, 1}}
```

### `stretch_of_next_month`

A part of the month after this one, answered with the month.

* `{part}` is a `choice`: `[:early, :middle, :late]`.

* **English** — where `part` is `:early`, `early next month`; where `part` is `:middle`, `mid next month`, `[the] middle of next month`; where `part` is `:late`, `late next month`.

* **German** — where `part` is `:middle`, `Mitte (nächsten|des nächsten) Monats`; where `part` is `:early` or `:late`, not said: Anfang and Ende, which are the edges.

* **French** — where `part` is `:middle`, `[le] milieu du mois prochain`; where `part` is `:early` or `:late`, not said: début and fin, which are the edges.

* **Spanish** — where `part` is `:early`, `[a] principios del (próximo mes|mes que viene)`; where `part` is `:middle`, `[a] mediados del (próximo mes|mes que viene)`; where `part` is `:late`, `[a] finales del (próximo mes|mes que viene)`.

* **Italian** — where `part` is `:early`, `[ai] primi del (prossimo mese|mese prossimo)`; where `part` is `:middle`, `[a] metà del (prossimo mese|mese prossimo)`; where `part` is `:late`, `verso la fine del (prossimo mese|mese prossimo)`.

* **Japanese** — where `part` is `:early`, `来月[の](上旬|初め)`; where `part` is `:middle`, `来月[の](中旬|半ば)`; where `part` is `:late`, `来月[の]下旬`.

```elixir
{:stretch, {:slot, :part}, {:relative, :month, 1}}
```

### `until_end_of_period`

How many days there are to the end of a period.

* `{unit}` is a `choice`: `[:month, :year]`.

* **English** — where `unit` is `:month`, `[how many] days (until|till|to) the end of the month`; where `unit` is `:year`, `[how many] days (until|till|to) the end of the year`.

* **German** — where `unit` is `:month`, `Tage bis (zum Monatsende|Ende des Monats)`; where `unit` is `:year`, `Tage bis (zum Jahresende|Ende des Jahres)`.

* **French** — where `unit` is `:month`, `[combien de] jours jusqu'à la fin du mois`; where `unit` is `:year`, `[combien de] jours jusqu'à la fin de l'année`.

* **Spanish** — where `unit` is `:month`, `días hasta (el fin del|fin de) mes`; where `unit` is `:year`, `días hasta (el fin del|fin de) año`.

* **Italian** — where `unit` is `:month`, `giorni fino (alla fine del|a fine) mese`; where `unit` is `:year`, `giorni fino (alla fine dell'anno|a fine anno)`.

* **Japanese** — where `unit` is `:month`, `月末まで何日`, `月末まであと何日`; where `unit` is `:year`, `年末まで何日`, `年末まであと何日`.

```elixir
{:until, "day", {:nth, -1, :day, {:relative, {:slot, :unit}, 0}}}
```

### `until_end_of_month`

How many days there are to the end of a month that is named.

* `{month}` is a `month`: `[3]`.

* **English** — `[how many] days (until|till) the end of {month}`.

* **German** — `Tage bis Ende {month}`.

* **French** — `jours jusqu'à [la] fin {month}`.

* **Spanish** — `días hasta (el fin|fin|final) de {month}`.

* **Italian** — `giorni fino (alla fine di|a fine) {month}`.

* **Japanese** — `{month}末まで何日`.

```elixir
{:until, "day", {:nth, -1, :day, {:month, :nearest, {:slot, :month}}}}
```

### `after_end_of_month`

A length of time counted from the end of a month.

* `{length}` is a `length`: `[{10, :day}, {2, :week}]`.

* `{month}` is a `month`: `[3]`.

* **English** — `{length} after the end of {month}`.

* **German** — `{length} nach Ende {month}`.

* **French** — `{length} après [la] fin {month}`.

* **Spanish** — `{length} después del (fin|final) de {month}`.

* **Italian** — `{length} dopo la fine di {month}`.

* **Japanese** — `{month}末の{length}後`.

```elixir
{:add, {:nth, -1, :day, {:month, :nearest, {:slot, :month}}}, {:slot, :length}}
```

### `before_end_of_this_month`

A length of time counted back from the end of the month.

* `{length}` is a `length`: `[{3, :day}, {1, :week}]`.

* **English** — `{length} before the end of the month`.

* **German** — `{length} vor (Monatsende|Ende des Monats)`.

* **French** — `{length} avant la fin du mois`.

* **Spanish** — `{length} antes (del fin del|de fin de) mes`.

* **Italian** — `{length} prima della fine del mese`.

* **Japanese** — `月末の{length}前`.

```elixir
{:sub, {:nth, -1, :day, {:relative, :month, 0}}, {:slot, :length}}
```

### `weekend_of_month`

A weekend by its place in a month, which is where it begins.

* `{position}` is a `position`: `[1, 2, 3, -1]`.

* **English** — `[the] {position} weekend (of|in) June 2027`.

* **German** — `[das] {position.e} Wochenende im Juni 2027`.

* **French** — `[le] {position.m} week-end de juin 2027`.

* **Spanish** — `[el] {position.m} fin de semana de junio de 2027`.

* **Italian** — `{position.m} (fine settimana|weekend) di giugno 2027`.

* **Japanese** — where `position` is `1`, `2027年6月[の]最初の週末`; where `position` is `2`, `2027年6月[の]第2週末`; where `position` is `3`, `2027年6月[の]第3週末`; where `position` is `-1`, `2027年6月[の]最後の週末`.

```elixir
{:nth, {:slot, :position}, :weekend, {:month, 2027, 6}}
```

### `after_period`

Days after a period, which are counted from its last.

* `{length}` is a `length`: `[{10, :day}]`.

* `{period}` is a `choice`: `[:month, :next_month, :next_year]`.

* **English** — where `period` is `:month`, `{length} after June`; where `period` is `:next_month`, `{length} after next month`; where `period` is `:next_year`, `{length} after next year`.

* **German** — where `period` is `:month`, `{length} nach Juni`; where `period` is `:next_month`, `{length} nach dem nächsten Monat`; where `period` is `:next_year`, `{length} nach dem nächsten Jahr`.

* **French** — where `period` is `:month`, `{length} après juin`; where `period` is `:next_month`, `{length} après le mois prochain`; where `period` is `:next_year`, `{length} après l'année prochaine`.

* **Spanish** — where `period` is `:month`, `{length} después de junio`; where `period` is `:next_month`, `{length} después del próximo mes`; where `period` is `:next_year`, `{length} después del próximo año`.

* **Italian** — where `period` is `:month`, `{length} dopo giugno`; where `period` is `:next_month`, `{length} dopo il prossimo mese`; where `period` is `:next_year`, `{length} dopo il prossimo anno`.

* **Japanese** — not said: after the end of the period.

```elixir
# where period is :month
{:add, {:nth, -1, :day, {:month, :nearest, 6}}, {:slot, :length}}

# where period is :next_month
{:add, {:nth, -1, :day, {:relative, :month, 1}}, {:slot, :length}}

# where period is :next_year
{:add, {:nth, -1, :day, {:relative, :year, 1}}, {:slot, :length}}
```

### `after_weekend`

Days after a weekend, which are counted from its last.

* `{length}` is a `length`: `[{3, :day}]`.

* **English** — `{length} after the weekend`.

* **German** — `{length} nach dem Wochenende`.

* **French** — `{length} après le week-end`.

* **Spanish** — `{length} después del fin de semana`.

* **Italian** — `{length} dopo il (fine settimana|weekend)`.

* **Japanese** — not said: after the end of the period.

```elixir
{:add, {:nth, -1, :day, {:relative, :weekend, 0}}, {:slot, :length}}
```

### `before_weekend`

Days before a weekend, which are counted from its first.

* `{length}` is a `length`: `[{3, :day}]`.

* **English** — `{length} before the weekend`.

* **German** — `{length} vor dem Wochenende`.

* **French** — `{length} avant le week-end`.

* **Spanish** — `{length} antes del fin de semana`.

* **Italian** — `{length} prima del (fine settimana|weekend)`.

* **Japanese** — `週末の{length}前`.

```elixir
{:sub, {:nth, 1, :day, {:relative, :weekend, 0}}, {:slot, :length}}
```

### `before_period`

Days before a period, which are counted from its first.

* `{length}` is a `length`: `[{10, :day}]`.

* `{period}` is a `choice`: `[:month, :next_month]`.

* **English** — where `period` is `:month`, `{length} before June`; where `period` is `:next_month`, `{length} before next month`.

* **German** — where `period` is `:month`, `{length} vor Juni`; where `period` is `:next_month`, `{length} vor dem nächsten Monat`.

* **French** — where `period` is `:month`, `{length} avant juin`; where `period` is `:next_month`, `{length} avant le mois prochain`.

* **Spanish** — where `period` is `:month`, `{length} antes de junio`; where `period` is `:next_month`, `{length} antes del próximo mes`.

* **Italian** — where `period` is `:month`, `{length} prima di giugno`; where `period` is `:next_month`, `{length} prima del prossimo mese`.

* **Japanese** — where `period` is `:month`, `6月の{length}前`; where `period` is `:next_month`, `来月の{length}前`.

```elixir
# where period is :month
{:sub, {:month, :nearest, 6}, {:slot, :length}}

# where period is :next_month
{:sub, {:relative, :month, 1}, {:slot, :length}}
```

### `until_period`

How many days there are to the first day of a period.

* `{period}` is a `choice`: `[:month, :quarter, :year, :next_month, :next_year]`.

* **English** — where `period` is `:month`, `[how many] days until June`; where `period` is `:quarter`, `days until Q2 2027`; where `period` is `:year`, `days until 2028`; where `period` is `:next_month`, `days until next month`; where `period` is `:next_year`, `days until next year`.

* **German** — where `period` is `:month`, `Tage bis Juni`; where `period` is `:quarter`, `Tage bis Q2 2027`; where `period` is `:year`, `Tage bis 2028`; where `period` is `:next_month`, `Tage bis (zum nächsten|nächsten) Monat`; where `period` is `:next_year`, `Tage bis nächstes Jahr`.

* **French** — where `period` is `:month`, `jours jusqu'(en|à) juin`; where `period` is `:quarter`, `jours jusqu'au T2 2027`; where `period` is `:year`, `jours jusqu'en 2028`; where `period` is `:next_month`, `jours jusqu'au mois prochain`; where `period` is `:next_year`, `jours jusqu'à l'année prochaine`.

* **Spanish** — where `period` is `:month`, `días hasta junio`; where `period` is `:quarter`, `días hasta (el T2|Q2) 2027`; where `period` is `:year`, `días hasta 2028`; where `period` is `:next_month`, `días hasta (el próximo mes|el mes que viene)`; where `period` is `:next_year`, `días hasta (el próximo año|el año que viene)`.

* **Italian** — where `period` is `:month`, `giorni fino a giugno`; where `period` is `:quarter`, `giorni fino (al T2|a Q2) 2027`; where `period` is `:year`, `giorni fino al 2028`; where `period` is `:next_month`, `giorni fino al (prossimo mese|mese prossimo)`; where `period` is `:next_year`, `giorni fino (al prossimo anno|all'anno prossimo)`.

* **Japanese** — where `period` is `:month`, `6月まで何日`; where `period` is `:quarter`, not said: a quarter by its first month; where `period` is `:year`, `2028年まで何日`; where `period` is `:next_month`, `来月まで何日`; where `period` is `:next_year`, `来年まで何日`.

```elixir
# where period is :month
{:until, "day", {:month, :nearest, 6}}

# where period is :quarter
{:until, "day", {:quarter, 2027, 2}}

# where period is :year
{:until, "day", {:year, 2028}}

# where period is :next_month
{:until, "day", {:relative, :month, 1}}

# where period is :next_year
{:until, "day", {:relative, :year, 1}}
```

### `since_period`

How many days it has been since the first day of a period.

* `{period}` is a `choice`: `[:month, :year]`.

* **English** — where `period` is `:month`, `days since June`; where `period` is `:year`, `days since 2020`.

* **German** — where `period` is `:month`, `Tage seit Juni`; where `period` is `:year`, `Tage seit 2020`.

* **French** — where `period` is `:month`, `jours depuis juin`; where `period` is `:year`, `jours depuis 2020`.

* **Spanish** — where `period` is `:month`, `días desde junio`; where `period` is `:year`, `días desde 2020`.

* **Italian** — where `period` is `:month`, `giorni da giugno`; where `period` is `:year`, `giorni dal 2020`.

* **Japanese** — where `period` is `:month`, `6月から何日`; where `period` is `:year`, `2020年から何日`.

```elixir
# where period is :month
{:since, "day", {:month, :nearest, 6}}

# where period is :year
{:since, "day", {:year, 2020}}
```

### `quarter_plus_months`

A quarter moved by months, which is a month where they are no whole quarters.

* `{count}` is a `choice`: `[1, 3]`.

* **English** — where `count` is `1`, `Q2 2027 + 1 month`; where `count` is `3`, `Q2 2027 + 3 months`.

* **German** — where `count` is `1`, `Q2 2027 + 1 Monat`; where `count` is `3`, `Q2 2027 + 3 Monate`.

* **French** — where `count` is `1`, `T2 2027 + 1 mois`; where `count` is `3`, `T2 2027 + 3 mois`.

* **Spanish** — where `count` is `1`, `T2 2027 + 1 mes`; where `count` is `3`, `T2 2027 + 3 meses`.

* **Italian** — where `count` is `1`, `T2 2027 + 1 mese`; where `count` is `3`, `T2 2027 + 3 mesi`.

* **Japanese** — where `count` is `1`, `Q2 2027 + 1か月`; where `count` is `3`, `Q2 2027 + 3か月`.

```elixir
{:add, {:quarter, 2027, 2}, {:quantity, {:slot, :count}, "month"}}
```

### `period_plus_months`

A month or a year moved by months.

* `{period}` is a `choice`: `[:month, :year]`.

* **English** — where `period` is `:month`, `June 2027 + 1 month`; where `period` is `:year`, `next year + 1 month`.

* **German** — where `period` is `:month`, `Juni 2027 + 1 Monat`; where `period` is `:year`, `nächstes Jahr + 1 Monat`.

* **French** — where `period` is `:month`, `juin 2027 + 1 mois`; where `period` is `:year`, `l'année prochaine + 1 mois`.

* **Spanish** — where `period` is `:month`, `junio de 2027 + 1 mes`; where `period` is `:year`, `próximo año + 1 mes`.

* **Italian** — where `period` is `:month`, `giugno 2027 + 1 mese`; where `period` is `:year`, `prossimo anno + 1 mese`.

* **Japanese** — where `period` is `:month`, `2027年6月 + 1か月`; where `period` is `:year`, `来年 + 1か月`.

```elixir
# where period is :month
{:add, {:month, 2027, 6}, {:quantity, 1, "month"}}

# where period is :year
{:add, {:relative, :year, 1}, {:quantity, 1, "month"}}
```

### `edge_of_every_month`

The first or the last day of every month, said as its start or its end.

* `{position}` is a `choice`: `[1, -1]`.

* **English** — where `position` is `1`, `[the] (start|beginning) of (every|each) month`; where `position` is `-1`, `[at] [the] end of (every|each) month`, `every month end`.

* **German** — where `position` is `1`, `[am] Anfang jedes Monats`; where `position` is `-1`, `[am] Ende jedes Monats`, `jedes Monatsende`.

* **French** — where `position` is `1`, `[au] début de chaque mois`; where `position` is `-1`, `[à la] fin de chaque mois`, `chaque fin de mois`.

* **Spanish** — where `position` is `1`, `[al] inicio de cada mes`; where `position` is `-1`, `[al] final de cada mes`, `cada fin de mes`.

* **Italian** — where `position` is `1`, `[l']inizio di ogni mese`, `all'inizio di ogni mese`; where `position` is `-1`, `[(la|alla)] fine di ogni mese`, `ogni fine mese`.

* **Japanese** — where `position` is `1`, `毎月[の](初日|最初の日)`; where `position` is `-1`, `毎月末[日]`, `毎月[の](最終日|最後の日)`.

```elixir
{:repeat, {1, "month"}, [days: [slot: :position]], []}
```

### `every_weekend`

Saturday and Sunday of every week.

* **English** — `(every|each) weekend`.

* **German** — `jedes Wochenende`.

* **French** — `chaque week-end`; `tous les week-ends`.

* **Spanish** — `cada fin de semana`; `todos los fines de semana`.

* **Italian** — `ogni (fine settimana|weekend)`; `tutti i (fine settimana|weekend)`.

* **Japanese** — `毎週末`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 6, nil: 7]], []}
```

### `every_other_weekend`

Saturday and Sunday of every second week.

* **English** — `every (other|second) weekend`.

* **German** — `jedes zweite Wochenende`.

* **French** — `un week-end sur deux`.

* **Spanish** — `cada dos fines de semana`.

* **Italian** — `ogni due (fine settimana|weekend)`.

* **Japanese** — `隔週末`.

```elixir
{:repeat, {2, "week"}, [weekdays: [nil: 6, nil: 7]], []}
```

### `weekend_of_every_month`

A weekend by its place in every month, given by its first day.

* `{position}` is a `choice`: `[1, -1]`.

* **English** — where `position` is `1`, `[the] first weekend of every month`; where `position` is `-1`, `[the] last weekend of every month`.

* **German** — where `position` is `1`, `jedes erste Wochenende im Monat`; where `position` is `-1`, `jedes letzte Wochenende im Monat`.

* **French** — where `position` is `1`, `[le] premier week-end de chaque mois`; where `position` is `-1`, `[le] dernier week-end de chaque mois`.

* **Spanish** — where `position` is `1`, `[el] primer fin de semana de cada mes`; where `position` is `-1`, `[el] último fin de semana de cada mes`.

* **Italian** — where `position` is `1`, `[il] primo fine settimana di ogni mese`; where `position` is `-1`, `[l']ultimo fine settimana di ogni mese`.

* **Japanese** — where `position` is `1`, `毎月最初の週末`; where `position` is `-1`, `毎月最後の週末`.

```elixir
{:repeat, {1, "month"}, [weekdays: [{{:slot, :position}, 6}]], []}
```

### `repeat_until_end`

A day that comes round until the last day of a month.

* **English** — `every Monday until [the] end of March 2029`.

* **German** — `jeden Montag bis Ende März 2029`.

* **French** — `chaque lundi jusqu'à [la] fin mars 2029`.

* **Spanish** — `cada lunes hasta (fin|finales) de marzo de 2029`.

* **Italian** — `ogni lunedì fino a fine marzo 2029`; `ogni lunedì fino alla fine di marzo 2029`.

* **Japanese** — `2029年3月末まで毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [until: ~D[2029-03-31]]}
```

### `repeat_in_quarter`

A day that comes round in a quarter.

* **English** — `every Monday in Q2 2029`.

* **German** — `jeden Montag im Q2 2029`.

* **French** — `chaque lundi (du|au) T2 2029`.

* **Spanish** — `cada lunes (del|en el) T2 2029`.

* **Italian** — `ogni lunedì (del|nel) T2 2029`.

* **Japanese** — `Q2 2029の毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2029-04-01], until: ~D[2029-06-30]]}
```

## Times

Times of day, the spans between them, and the time in another place.

### `working_hours`

The hours of a working day, whose later one is in the afternoon.

* **English** — `[from ]9 to 5`; `9am to 5`; `9:00 to 5:00`.

* **German** — `[von ]9 bis 5`.

* **French** — `[de ]9 à 5`.

* **Spanish** — `[de ]9 a 5`; `de las 9 a las 5`.

* **Italian** — `dalle 9 alle 5`.

* **Japanese** — `9から5`.

```elixir
{:span, {:time, 9, 0, 0}, {:time, 17, 0, 0}}
```

### `now`

The moment the line is read.

* **English** — `now`.

* **German** — `jetzt`.

* **French** — `maintenant`.

* **Spanish** — `ahora`.

* **Italian** — `(adesso|ora)`.

* **Japanese** — `今`.

```elixir
:now
```

### `time`

A time of day.

* `{time}` is a `time`: `[{1, 0}, {1, 5}, {1, 30}, {7, 0}, ...]`.

* **English** — `[at] {time}`.

* **German** — `[um] {time}`.

* **French** — `{time.main}`; `à {time}`.

* **Spanish** — `{time}`; `a las {time.main}`.

* **Italian** — `{time}`; `{time.alle}`.

* **Japanese** — `{time}[に]`.

```elixir
{:slot, :time}
```

### `noon`

The middle of the day or of the night.

* `{hour}` is a `choice`: `[0, 12]`.

* **English** — where `hour` is `12`, `[at] noon`, `midday`; where `hour` is `0`, `[at] midnight`.

* **German** — where `hour` is `12`, `12 Uhr mittags`; where `hour` is `0`, `Mitternacht`, `um Mitternacht`.

* **French** — where `hour` is `12`, `[à] midi`; where `hour` is `0`, `[à] minuit`.

* **Spanish** — where `hour` is `12`, `[al] mediodía`; where `hour` is `0`, `[a] medianoche`.

* **Italian** — where `hour` is `12`, `[a] mezzogiorno`; where `hour` is `0`, `[a] mezzanotte`.

* **Japanese** — where `hour` is `12`, `正午`; where `hour` is `0`, `午前0時`.

```elixir
{:time, {:slot, :hour}, 0, 0}
```

### `time_plus_length`

A time of day with a length of time added or taken away.

* `{time}` is a `time`: `[{9, 0}, {14, 30}, {17, 45}, {18, 0}]`.

* `{sign}` is a `choice`: `[:add, :sub]`.

* `{length}` is a `length`: `[{2, :hour}, {1, :hour}, {30, :minute}]`.

* **English** — where `sign` is `:add`, `{time.clock} + {length}`; where `sign` is `:sub`, `{time.clock} - {length}`.

* **German** — where `sign` is `:add`, `{time.clock} + {length}`; where `sign` is `:sub`, `{time.clock} - {length}`.

* **French** — where `sign` is `:add`, `{time.clock} + {length}`; where `sign` is `:sub`, `{time.clock} - {length}`.

* **Spanish** — where `sign` is `:add`, `{time.clock} + {length}`; where `sign` is `:sub`, `{time.clock} - {length}`.

* **Italian** — where `sign` is `:add`, `{time.clock} + {length}`; where `sign` is `:sub`, `{time.clock} - {length}`.

* **Japanese** — where `sign` is `:add`, `{time.clock} + {length}`; where `sign` is `:sub`, `{time.clock} - {length}`.

```elixir
{{:slot, :sign}, {:slot, :time}, {:slot, :length}}
```

### `time_on_near_day`

A time on a day named from today.

* `{day}` is a `choice`: `[0, 1]`.

* `{time}` is a `time`: `[{9, 0}, {14, 30}, {17, 45}, {18, 0}]`.

* **English** — where `day` is `0`, `today at {time}`, `{time} today`; where `day` is `1`, `tomorrow [at] {time}`, `{time} tomorrow`.

* **German** — where `day` is `0`, `heute um {time}`; where `day` is `1`, `morgen [um] {time}`.

* **French** — where `day` is `0`, `aujourd'hui à {time}`; where `day` is `1`, `demain à {time}`, `demain {time.clock}`, `{time} demain`.

* **Spanish** — where `day` is `0`, `hoy a las {time}`; where `day` is `1`, `mañana a las {time}`.

* **Italian** — where `day` is `0`, `oggi {time.alle}`; where `day` is `1`, `domani {time.alle}`.

* **Japanese** — where `day` is `0`, `今日[の]{time}`; where `day` is `1`, `明日[の]{time}[に]`.

```elixir
{:at, {:relative, :day, {:slot, :day}}, {:slot, :time}}
```

### `hour_on_day`

An hour alone, after a day and the word for at.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `{day} at 9`.

* **German** — `{day} um 9`.

* **French** — not said: written with an h, as in the rule time_on_weekday.

* **Spanish** — `[el] {day} a las 9`.

* **Italian** — `{day} alle 9`.

* **Japanese** — not said: written with 時, as in the rule time_on_weekday.

```elixir
{:at, {:weekday, :coming, {:slot, :day}}, {:time, 9, 0, 0}}
```

### `tonight`

An hour after the evening or the morning it is in.

* `{when}` is a `choice`: `[:tonight, :tomorrow_morning, :tomorrow_evening]`.

* **English** — where `when` is `:tonight`, `tonight at 8[:00]`, `this evening at 8`; where `when` is `:tomorrow_morning`, `tomorrow morning at 9`; where `when` is `:tomorrow_evening`, `tomorrow evening at 7:30`.

* **German** — where `when` is `:tonight`, `heute Abend um 8 [Uhr]`, `heute Abend um 20 Uhr`; where `when` is `:tomorrow_morning`, `morgen (früh|Vormittag) um 9 [Uhr]`; where `when` is `:tomorrow_evening`, `morgen Abend um 7:30 [Uhr]`.

* **French** — where `when` is `:tonight`, `ce soir à 8 h`, `ce soir à 20 h`; where `when` is `:tomorrow_morning`, `demain matin à 9 h`; where `when` is `:tomorrow_evening`, `demain soir à 7 h 30`.

* **Spanish** — where `when` is `:tonight`, `esta noche a las 8[:00]`; where `when` is `:tomorrow_morning`, `mañana por la mañana a las 9`; where `when` is `:tomorrow_evening`, `mañana por la tarde a las 7:30`.

* **Italian** — where `when` is `:tonight`, `stasera alle 8[:00]`, `questa sera alle 8`; where `when` is `:tomorrow_morning`, `domani mattina alle 9`, `domattina alle 9`; where `when` is `:tomorrow_evening`, `domani sera alle 7:30`.

* **Japanese** — where `when` is `:tonight`, `今夜[の]8時`; where `when` is `:tomorrow_morning`, `明日の朝9時`; where `when` is `:tomorrow_evening`, `明日の夜7時半`.

```elixir
# where when is :tonight
{:at, {:relative, :day, 0}, {:time, 20, 0, 0}}

# where when is :tomorrow_morning
{:at, {:relative, :day, 1}, {:time, 9, 0, 0}}

# where when is :tomorrow_evening
{:at, {:relative, :day, 1}, {:time, 19, 30, 0}}
```

### `part_hours_from_now`

Hours that are not whole, counted from now.

* `{hours}` is a `choice`: `[0.5, 1.5]`.

* **English** — where `hours` is `0.5`, `in half an hour`; where `hours` is `1.5`, `in 1.5 hours`, `in an hour and a half`.

* **German** — where `hours` is `0.5`, `in einer halben Stunde`; where `hours` is `1.5`, `in 1,5 Stunden`, `in anderthalb Stunden`.

* **French** — where `hours` is `0.5`, `dans une demi-heure`; where `hours` is `1.5`, `dans 1,5 heure`, `dans une heure et demie`.

* **Spanish** — where `hours` is `0.5`, `en media hora`, `dentro de media hora`; where `hours` is `1.5`, `en 1,5 horas`, `en una hora y media`.

* **Italian** — where `hours` is `0.5`, `(tra|fra) mezz'ora`; where `hours` is `1.5`, `tra 1,5 ore`, `tra un'ora e mezza`.

* **Japanese** — where `hours` is `0.5`, `0.5時間後`; where `hours` is `1.5`, `1.5時間後`, `1時間半後`.

```elixir
{:add, :now, {:quantity, {:slot, :hours}, "hour"}}
```

### `zone_by_offset`

A time by its distance from Universal Time.

* **English** — `9 am (UTC|GMT)+2 in Tokyo`.

* **German** — `9 Uhr (UTC|GMT)+2 in Tokio`.

* **French** — `9:00 (UTC|GMT)+2 à Tokyo`.

* **Spanish** — `9:00 (UTC|GMT)+2 en Tokio`.

* **Italian** — `9:00 (UTC|GMT)+2 a Tokyo`.

* **Japanese** — `9:00 (UTC|GMT)+2 を東京で`.

```elixir
{:convert, {:in_zone, {:time, 9, 0, 0}, "+02:00"}, {:zone, "Asia/Tokyo"}}
```

### `time_on_weekday`

A time on a weekday.

* `{day}` is a `weekday`: `[1, 5]`.

* `{time}` is a `time`: `[{9, 0}, {14, 30}, {17, 45}, {18, 0}]`.

* **English** — `{day} [at] {time}`; `{time} on {day}`.

* **German** — `{day} [um] {time}`; `{time} am {day}`.

* **French** — `{day} à {time}`; `{day} {time.clock}`.

* **Spanish** — `[el] {day} a las {time}`.

* **Italian** — `{day} {time.alle}`.

* **Japanese** — `{day}[の]{time}[に]`.

```elixir
{:at, {:weekday, :coming, {:slot, :day}}, {:slot, :time}}
```

### `time_on_date`

A time on a date.

* `{date}` is a `date`: `[{2027, 6, 15}, {:nearest, 6, 15}]`.

* `{time}` is a `time`: `[{9, 0}, {14, 30}, {17, 45}, {18, 0}]`.

* **English** — `{date.main} at {time}`; `{time} on {date.main}`.

* **German** — `[am] {date.main} [um] {time}`; `{time} am {date.main}`.

* **French** — `[le] {date.main} à {time}`.

* **Spanish** — `[el] {date.main} a las {time}`.

* **Italian** — `[il ]{date.main} {time.alle}`.

* **Japanese** — `{date.main}[の]{time}`.

```elixir
{:at, {:slot, :date}, {:slot, :time}}
```

### `time_span`

The time between two times of day.

* `{from}` is a `time`: `[{9, 0}, {8, 30}]`.

* `{to}` is a `time`: `[{17, 0}, {12, 15}]`.

* **English** — `[from] {from} to {to}`; `between {from.main} and {to.main}`; `{from}(-| – |–){to}`.

* **German** — `[von] {from} bis {to}`; `zwischen {from.main} und {to.main}`; `{from}(-| – |–){to}`.

* **French** — `de {from} à {to}`; `entre {from.main} et {to.main}`; `{from}(-| – |–){to}`.

* **Spanish** — `de {from} a {to}`; `entre las {from.main} y las {to.main}`; `{from}(-| – |–){to}`.

* **Italian** — `{from.dalle} {to.alle}`; `tra {from.le} e {to.le}`; `{from}(-| – |–){to}`.

* **Japanese** — `{from}から{to}まで`; `{from}(〜|～|-|–){to}`.

```elixir
{:span, {:slot, :from}, {:slot, :to}}
```

### `time_difference`

How far apart two times of day are, whichever is first.

* `{from}` is a `time`: `[{9, 0}, {17, 30}]`.

* `{to}` is a `time`: `[{17, 0}, {12, 15}]`.

* **English** — `{from.clock} - {to.clock}`.

* **German** — `{from.clock} - {to.clock}`.

* **French** — `{from.clock} - {to.clock}`.

* **Spanish** — `{from.clock} - {to.clock}`.

* **Italian** — `{from.clock} - {to.clock}`.

* **Japanese** — `{from.clock} - {to.clock}`.

```elixir
{:sub, {:slot, :from}, {:slot, :to}}
```

### `overnight`

The time from an evening to the morning after.

* `{from}` is a `time`: `[{22, 0}]`.

* `{to}` is a `time`: `[{6, 0}, {7, 30}]`.

* **English** — `[from] {from} to {to}`.

* **German** — `[von] {from} bis {to}`.

* **French** — `de {from} à {to}`.

* **Spanish** — `de {from} a {to}`.

* **Italian** — `{from.dalle} {to.alle}`.

* **Japanese** — `{from}から{to}まで`.

```elixir
{:span, {:slot, :from}, {:slot, :to}}
```

### `span_on_day`

The time between two times of one day.

* `{day}` is a `choice`: `[:tomorrow, :date]`.

* `{from}` is a `time`: `[{9, 0}]`.

* `{to}` is a `time`: `[{17, 30}]`.

* **English** — where `day` is `:tomorrow`, `tomorrow [from] {from} to {to}`; where `day` is `:date`, `June 15, 2027 from {from} to {to}`.

* **German** — where `day` is `:tomorrow`, `morgen von {from} bis {to}`; where `day` is `:date`, `15. Juni 2027 von {from} bis {to}`.

* **French** — where `day` is `:tomorrow`, `demain de {from} à {to}`; where `day` is `:date`, `le 15 juin 2027 de {from} à {to}`.

* **Spanish** — where `day` is `:tomorrow`, `mañana de {from} a {to}`; where `day` is `:date`, `15 de junio de 2027 de {from} a {to}`.

* **Italian** — where `day` is `:tomorrow`, `domani {from.dalle} {to.alle}`; where `day` is `:date`, `15 giugno 2027 {from.dalle} {to.alle}`.

* **Japanese** — where `day` is `:tomorrow`, `明日[の]{from}から{to}まで`; where `day` is `:date`, `2027年6月15日[の]{from}から{to}まで`.

```elixir
# where day is :tomorrow
{:span, {:at, {:relative, :day, 1}, {:slot, :from}}, {:slot, :to}}

# where 
{:span, {:at, {:date, 2027, 6, 15}, {:slot, :from}}, {:slot, :to}}
```

### `hours_on_another_clock`

The hours of a day in one place, on the clock of another.

* **English** — `9am to 5pm London in (New York|New York time)`.

* **German** — `9 bis 17 Uhr London in New York`.

* **French** — `9h à 17h Londres à New York`.

* **Spanish** — `9:00 a 17:00 Londres en Nueva York`.

* **Italian** — `dalle 9 alle 17 Londra a New York`; `dalle 9 alle 17 di Londra a New York`.

* **Japanese** — `ロンドン時間9時から17時をニューヨークで`; `ロンドンの9時から17時をニューヨークで`.

```elixir
{:convert, {:span, {:time, 9, 0, 0}, {:in_zone, {:time, 17, 0, 0}, "Europe/London"}},
 {:zone, "America/New_York"}}
```

### `hours_there`

The hours of a day in a place, which are on its clock.

* **English** — `9am to 5pm (|in )New York`.

* **German** — `9 bis 17 Uhr (|in )New York`.

* **French** — `9h à 17h (|à )New York`.

* **Spanish** — `9:00 a 17:00 (|en )Nueva York`.

* **Italian** — `dalle 9:00 alle 17:00 (|a )New York`.

* **Japanese** — `ニューヨークの9時から17時`.

```elixir
{:span, {:time, 9, 0, 0}, {:in_zone, {:time, 17, 0, 0}, "America/New_York"}}
```

### `hours_there_elsewhere`

The hours of a day in a place that `in` names, on the clock of another.

* **English** — `9am to 5pm in London in New York`.

* **German** — `9 bis 17 Uhr in London in New York`.

* **French** — `9h à 17h à Londres à New York`.

* **Spanish** — `9:00 a 17:00 en Londres en Nueva York`.

* **Italian** — `dalle 9 alle 17 a Londra a New York`.

* **Japanese** — `ロンドンの9時から17時をニューヨークで`.

```elixir
{:convert, {:span, {:time, 9, 0, 0}, {:in_zone, {:time, 17, 0, 0}, "Europe/London"}},
 {:zone, "America/New_York"}}
```

### `time_in_a_place`

A time in a place, which is on the clock there.

* `{time}` is a `time`: `[{9, 0}, {18, 30}]`.

* `{place}` is a `place`: `["Asia/Tokyo", "Europe/London", "America/New_York", "Australia/Sydney"]`.

* **English** — `{time} (|in ){place}`; `in {place} at {time}`.

* **German** — `{time} (|in ){place}`; `in {place} um {time}`.

* **French** — `{time} (|à ){place}`; `à {place} à {time}`.

* **Spanish** — `{time} (|en ){place}`; `en {place} a las {time}`.

* **Italian** — `{time} (|a ){place}`; `a {place} {time.alle}`.

* **Japanese** — `{place}(の|で|時間){time}`.

```elixir
{:in_zone, {:slot, :time}, {:slot, :place}}
```

### `time_there_on_a_day`

A time in a place on a day.

* `{time}` is a `time`: `[{9, 0}, {18, 30}]`.

* `{place}` is a `place`: `["Asia/Tokyo", "Europe/London", "America/New_York", "Australia/Sydney"]`.

* **English** — `tomorrow at {time} in {place}`; `{time} in {place} tomorrow`; `{time} tomorrow in {place}`.

* **German** — `morgen um {time} in {place}`; `{time} in {place} morgen`.

* **French** — `demain à {time} à {place}`; `{time} à {place} demain`.

* **Spanish** — `mañana a las {time} en {place}`; `{time} en {place} mañana`.

* **Italian** — `domani {time.alle} a {place}`; `{time} a {place} domani`.

* **Japanese** — `{place}の明日{time}`; `明日{place}で{time}`.

```elixir
{:in_zone, {:at, {:relative, :day, 1}, {:slot, :time}}, {:slot, :place}}
```

### `length_beside_time_there`

A length before or after a time in a place.

* **English** — `6pm in Tokyo - 2 hours`; `2 hours before 6pm in Tokyo`.

* **German** — `18 Uhr in Tokio - 2 Stunden`; `2 Stunden vor 18 Uhr in Tokio`.

* **French** — `18h à Tokyo - 2 heures`; `2 heures avant 18h à Tokyo`.

* **Spanish** — `18:00 en Tokio - 2 horas`; `2 horas antes de las 18:00 en Tokio`.

* **Italian** — `18:00 a Tokyo - 2 ore`; `2 ore prima delle 18:00 a Tokyo`.

* **Japanese** — `東京の18時の2時間前`.

```elixir
{:sub, {:in_zone, {:time, 18, 0, 0}, "Asia/Tokyo"}, {:quantity, 2, "hour"}}
```

### `sum_there`

A sum with a time, which is on the clock of the place after it.

* **English** — `(5pm + 1 hour) in Tokyo`.

* **German** — `(17 Uhr + 1 Stunde) in Tokio`.

* **French** — `(17:00 + 1 heure) à Tokyo`.

* **Spanish** — `(17:00 + 1 hora) en Tokio`.

* **Italian** — `(17:00 + 1 ora) a Tokyo`.

* **Japanese** — not said: the place is written before the time and is only its own.

```elixir
{:in_zone, {:add, {:time, 17, 0, 0}, {:quantity, 1, "hour"}}, "Asia/Tokyo"}
```

### `now_and_a_length_there`

The time it will be in a place.

* **English** — `now + 2 hours in Tokyo`.

* **German** — `jetzt + 2 Stunden in Tokio`.

* **French** — `maintenant + 2 heures à Tokyo`.

* **Spanish** — `ahora + 2 horas en Tokio`.

* **Italian** — `adesso + 2 ore a Tokyo`.

* **Japanese** — `(今+2時間)を東京で`.

```elixir
{:convert, {:add, :now, {:quantity, 2, "hour"}}, {:zone, "Asia/Tokyo"}}
```

### `length_from_now_there`

The time in a place after a length of time.

* **English** — `(in 2 hours|2 hours from now) in Tokyo`.

* **German** — `in 2 Stunden in Tokio`.

* **French** — `dans 2 heures à Tokyo`.

* **Spanish** — `(en|dentro de) 2 horas en Tokio`.

* **Italian** — `(tra|fra) 2 ore a Tokyo`.

* **Japanese** — `2時間後を東京で`.

```elixir
{:convert, {:add, :now, {:quantity, 2, "hour"}}, {:zone, "Asia/Tokyo"}}
```

### `length_ago_there`

The time it was in a place a length of time ago.

* **English** — `2 hours ago in Tokyo`.

* **German** — `vor 2 Stunden in Tokio`.

* **French** — `il y a 2 heures à Tokyo`.

* **Spanish** — `hace 2 horas en Tokio`.

* **Italian** — `2 ore fa a Tokyo`.

* **Japanese** — `2時間前を東京で`.

```elixir
{:convert, {:sub, :now, {:quantity, 2, "hour"}}, {:zone, "Asia/Tokyo"}}
```

### `time_less_now`

The time between now and a time of today.

* `{time}` is a `time`: `[{9, 0}, {18, 0}]`.

* **English** — `{time} - now`.

* **German** — `{time} - jetzt`.

* **French** — `{time} - maintenant`.

* **Spanish** — `{time} - ahora`.

* **Italian** — `{time} - adesso`.

* **Japanese** — `{time} - 今`.

```elixir
{:sub, {:slot, :time}, :now}
```

### `time_to_now`

How long it is since the last time a clock had an hour.

* `{time}` is a `time`: `[{9, 0}, {18, 0}]`.

* **English** — `{time} to now`.

* **German** — `{time} bis jetzt`.

* **French** — `{time} à maintenant`.

* **Spanish** — `{time} a ahora`.

* **Italian** — `dalle {time} (ad adesso|a ora|fino ad ora)`.

* **Japanese** — `{time}から今まで`.

```elixir
{:span, {:slot, :time}, :now}
```

### `now_to_time_there`

How long it is until a time in a place.

* **English** — `now to 6pm (in |)Tokyo`.

* **German** — `jetzt bis 18 Uhr (in |)Tokio`.

* **French** — `maintenant à 18h (à |)Tokyo`.

* **Spanish** — `ahora a 18:00 (en |)Tokio`.

* **Italian** — `(da |)adesso alle 18 a Tokyo`.

* **Japanese** — `今から東京の18時まで`.

```elixir
{:span, :now, {:in_zone, {:time, 18, 0, 0}, "Asia/Tokyo"}}
```

### `time_to_a_place`

A time that is converted to a place, and is in none itself.

* **English** — `6pm to Tokyo`; `convert 6pm to Tokyo time`.

* **German** — not said: `nach Tokio` is said of a journey.

* **French** — not said: the same word says where a time is.

* **Spanish** — not said: `a Tokio` is said of a journey.

* **Italian** — not said: `a Tokyo` is where the time is.

* **Japanese** — `18時を東京で`.

```elixir
:refused
```

### `morning_span_on_day`

The hours of a morning, on a day.

* **English** — `tomorrow 9am-11am`.

* **German** — `morgen 9-11 Uhr`.

* **French** — `demain 9h-11h`.

* **Spanish** — `mañana 9h-11h`.

* **Italian** — `domani 9:00-11:00`.

* **Japanese** — `明日9時-11時`.

```elixir
{:span, {:at, {:relative, :day, 1}, {:time, 9, 0, 0}}, {:time, 11, 0, 0}}
```

### `span_less_break`

The time between two times of day, less a break.

* `{from}` is a `time`: `[{9, 0}]`.

* `{to}` is a `time`: `[{17, 30}]`.

* `{length}` is a `length`: `[{30, :minute}, {1, :hour}]`.

* **English** — `{from} to {to} - {length}`.

* **German** — `{from} bis {to} - {length}`.

* **French** — `de {from} à {to} - {length}`.

* **Spanish** — `de {from} a {to} - {length}`.

* **Italian** — `{from.dalle} {to.alle} - {length}`.

* **Japanese** — `{from}から{to}まで - {length}`.

```elixir
{:span, {:slot, :from}, {:sub, {:slot, :to}, {:slot, :length}}}
```

### `now_elsewhere`

The time it is in another place.

* `{place}` is a `place`: `["Asia/Tokyo", "Europe/London", "America/New_York", "Australia/Sydney"]`.

* **English** — `now in {place}`; `[what] time in {place}`; `what time is it in {place}[?]`; `[current] time in {place}[?]`.

* **German** — `jetzt in {place}`; `Uhrzeit in {place}`; `wie spät ist es in {place}[?]`.

* **French** — `maintenant à {place}`; `heure à {place}`; `heure de {place}`; `quelle heure est-il à {place}[?]`.

* **Spanish** — `ahora en {place}`; `hora en {place}`; `hora de {place}`; `qué hora es en {place}[?]`.

* **Italian** — `adesso a {place}`; `ora a {place}`; `ora di {place}`; `che ore sono a {place}[?]`; `che ora è a {place}[?]`.

* **Japanese** — `{place}の(今|時刻)`; `{place}は今何時[?]`.

```elixir
{:convert, :now, {:zone, {:slot, :place}}}
```

### `time_elsewhere`

A time of one place in another.

* `{time}` is a `time`: `[{9, 0}, {18, 30}]`.

* `{from}` is a `place`: `["America/New_York", "Australia/Sydney"]`.

* `{to}` is a `place`: `["Asia/Tokyo", "Europe/London"]`.

* **English** — `{time} {from} in {to}`; `{time} in {from} to {to}`.

* **German** — `{time} {from} in {to}`.

* **French** — `{time} {from} à {to}`.

* **Spanish** — `{time} {from} en {to}`.

* **Italian** — `{time} {from} a {to}`.

* **Japanese** — `{from}の{time}を{to}で`.

```elixir
{:convert, {:in_zone, {:slot, :time}, {:slot, :from}}, {:zone, {:slot, :to}}}
```

### `hours_before_an_hour`

A length before or after an hour.

* **English** — `8 hours before 6am`.

* **German** — `8 Stunden vor 6 Uhr`.

* **French** — `8 heures avant 6h`.

* **Spanish** — `8 horas antes de las 6`.

* **Italian** — `8 ore prima delle 6`.

* **Japanese** — `6時の8時間前`.

```elixir
{:sub, {:time, 6, 0, 0}, {:quantity, 8, "hour"}}
```

### `time_booked_for`

The time that a table or a room is booked.

* **English** — `table for 5 at 6pm`; `room 5 at 6pm`.

* **German** — `(Tisch für|Zimmer) 5 um 18 Uhr`.

* **French** — `table pour 5 à 18h`.

* **Spanish** — `mesa para 5 a las 18:00`.

* **Italian** — `tavolo per 5 alle 18:00`.

* **Japanese** — `18時に5人`.

```elixir
{:time, 18, 0, 0}
```

### `day_and_time_booked_for`

The day and the time that a table is booked.

* **English** — `dinner for 4 tomorrow at 6pm`.

* **German** — `Tisch für 4 morgen um 18 Uhr`.

* **French** — `table pour 4 demain à 18h`.

* **Spanish** — `mesa para 4 mañana a las 18:00`.

* **Italian** — `tavolo per 4 domani alle 18:00`.

* **Japanese** — `明日18時に4人`.

```elixir
{:at, {:relative, :day, 1}, {:time, 18, 0, 0}}
```

### `moment_from_now`

Hours or minutes counted from now.

* `{length}` is a `length`: `[{1, :hour}, {2, :hour}, {1, :minute}, {5, :minute}]`.

* `{sign}` is a `choice`: `[:add, :sub]`.

* **English** — where `sign` is `:add`, `in {length}`, `{length} from now`; where `sign` is `:sub`, `{length} ago`.

* **German** — where `sign` is `:add`, `in {length.dative}`; where `sign` is `:sub`, `vor {length.dative}`.

* **French** — where `sign` is `:add`, `dans {length}`; where `sign` is `:sub`, `il y a {length}`.

* **Spanish** — where `sign` is `:add`, `(en|dentro de) {length}`; where `sign` is `:sub`, `hace {length}`.

* **Italian** — where `sign` is `:add`, `(tra|fra) {length}`; where `sign` is `:sub`, `{length} fa`.

* **Japanese** — where `sign` is `:add`, `{length}後[に]`; where `sign` is `:sub`, `{length}前[に]`.

```elixir
{{:slot, :sign}, :now, {:slot, :length}}
```

## Counting

How long it is between two days, and working days.

### `date_span`

The time between two dates.

* `{from}` is a `date`: `[{2027, 6, 1}]`.

* `{to}` is a `date`: `[{2027, 6, 5}, {2027, 9, 12}, {2028, 6, 1}]`.

* **English** — `[from] {from} to {to.main}`; `{from}[ ]–[ ]{to.main}`.

* **German** — `[vom] {from} bis [zum] {to.main}`; `{from}[ ]–[ ]{to.main}`.

* **French** — `du {from} au {to.main}`; `{from}[ ]–[ ]{to.main}`.

* **Spanish** — `del {from} al {to.main}`; `{from}[ ]–[ ]{to.main}`.

* **Italian** — `{from.dal} {to.al}`; `{from}[ ]–[ ]{to.main}`.

* **Japanese** — `{from}から{to.main}[まで]`; `{from}(〜|–){to.main}`.

```elixir
{:span, {:slot, :from}, {:slot, :to}}
```

### `date_difference`

How far apart two dates are, whichever is first.

* `{from}` is a `date`: `[{2027, 6, 1}, {2028, 6, 1}]`.

* `{to}` is a `date`: `[{2027, 6, 5}, {2027, 9, 12}]`.

* **English** — `{from} - {to.main}`.

* **German** — `{from} - {to.main}`.

* **French** — `{from} - {to.main}`.

* **Spanish** — `{from} - {to.main}`.

* **Italian** — `{from} - {to.main}`.

* **Japanese** — `{from} - {to.main}`.

```elixir
{:sub, {:slot, :from}, {:slot, :to}}
```

### `units_between`

How many days, weeks, months or years are between two dates.

* `{unit}` is a `unit`: `[:day, :week, :month, :year]`.

* `{from}` is a `date`: `[{2027, 6, 1}]`.

* `{to}` is a `date`: `[{2027, 6, 15}, {2029, 6, 1}]`.

* **English** — `[how many] {unit.many} (from {from.main} to|between {from.main} and) {to.main}`.

* **German** — `[wie viele] {unit.many} (vom {from.main} bis zum|zwischen {from.main} und) {to.main}`.

* **French** — `[combien de] {unit.many} (du {from.main} au|entre le {from.main} et le) {to.main}`.

* **Spanish** — `[cuántos] {unit.many} (del {from.main} al|entre el {from.main} y el) {to.main}`.

* **Italian** — `[quanti] {unit.many} ({from.dal} {to.al}|tra {from.il} e {to.il})`.

* **Japanese** — where `unit` is `:day`, `{from.main}から{to.main}まで何日`, `{from.main}から{to.main}までの日数`; where `unit` is `:week`, `{from.main}から{to.main}まで何週間`; where `unit` is `:month`, `{from.main}から{to.main}まで何か月`; where `unit` is `:year`, `{from.main}から{to.main}まで何年`.

```elixir
{:convert, {:span, {:slot, :from}, {:slot, :to}}, {:unit, {:slot, :unit}}}
```

### `until_date`

How many days, weeks or months there are until a date.

* `{unit}` is a `unit`: `[:day, :week, :month]`.

* `{date}` is a `date`: `[{2029, 6, 1}, {:nearest, 12, 31}]`.

* **English** — `[how many] {unit.many} (until|till|to) {date.main}`.

* **German** — `[wie viele] {unit.many} bis [zum] {date.main}`.

* **French** — `[combien de] {unit.many} jusqu'au {date.main}`; `{unit.many} avant le {date.main}`.

* **Spanish** — `[cuántos] {unit.many} hasta el {date.main}`; `{unit.many} para el {date.main}`.

* **Italian** — `[quanti] {unit.many} fino {date.al}`; `quanti {unit.many} mancano {date.al}`.

* **Japanese** — where `unit` is `:day`, `{date.main}まで(何日|あと何日)`, `{date.main}までの日数`; where `unit` is `:week`, `{date.main}まで何週間`; where `unit` is `:month`, `{date.main}まで何か月`.

```elixir
{:until, {:slot, :unit}, {:slot, :date}}
```

### `until_weekday`

How many days there are until a weekday.

* `{day}` is a `weekday`: `[1, 2, 3, 4, 5, 6, 7]`.

* **English** — `[how many] days until {day}`.

* **German** — `[wie viele] Tage bis {day}`.

* **French** — `[combien de] jours jusqu'à {day}`.

* **Spanish** — `[cuántos] días hasta el {day}`.

* **Italian** — `[quanti] giorni fino a {day}`.

* **Japanese** — `{day}まで何日`.

```elixir
{:until, "day", {:weekday, :coming, {:slot, :day}}}
```

### `since_date`

How many days, weeks or years there are since a date.

* `{unit}` is a `unit`: `[:day, :week, :year]`.

* `{date}` is a `date`: `[{2020, 6, 1}, {1984, 1, 24}]`.

* **English** — `[how many] {unit.many} since {date.main}`.

* **German** — `[wie viele] {unit.many} seit [dem] {date.main}`.

* **French** — `[combien de] {unit.many} depuis le {date.main}`.

* **Spanish** — `[cuántos] {unit.many} desde el {date.main}`.

* **Italian** — `[quanti] {unit.many} {date.dal}`.

* **Japanese** — where `unit` is `:day`, `{date.main}から何日`; where `unit` is `:week`, `{date.main}から何週間`; where `unit` is `:year`, `{date.main}から何年`.

```elixir
{:since, {:slot, :unit}, {:slot, :date}}
```

### `workdays_after`

The day so many working days after a date, or before it.

* `{count}` is a `number`: `[1, 3, 10]`.

* `{sign}` is a `choice`: `[1, -1]`.

* `{date}` is a `date`: `[{2027, 6, 4}, {2027, 3, 1}]`.

* **English** — where `sign` is `1` and `count` is `1`, `{count.digits} (workday|working day|business day) after {date.main}`; where `sign` is `-1` and `count` is `1`, `{count.digits} (workday|working day|business day) before {date.main}`; where `sign` is `1` and `count` is `3` or `10`, `{count} (workdays|working days|business days) (after|from) {date.main}`, `{date.main} + {count.digits} workdays`; where `sign` is `-1` and `count` is `3` or `10`, `{count} (workdays|working days|business days) before {date.main}`, `{date.main} - {count.digits} workdays`.

* **German** — where `sign` is `1` and `count` is `1`, `{count.digits} (Werktag|Arbeitstag) nach dem {date.main}`; where `sign` is `-1` and `count` is `1`, `{count.digits} (Werktag|Arbeitstag) vor dem {date.main}`; where `sign` is `1` and `count` is `3` or `10`, `{count} (Werktage|Arbeitstage) nach dem {date.main}`; where `sign` is `-1` and `count` is `3` or `10`, `{count} (Werktage|Arbeitstage) vor dem {date.main}`.

* **French** — where `sign` is `1` and `count` is `1`, `{count.digits} jour (ouvrable|ouvré) après le {date.main}`; where `sign` is `-1` and `count` is `1`, `{count.digits} jour (ouvrable|ouvré) avant le {date.main}`; where `sign` is `1` and `count` is `3` or `10`, `{count} jours (ouvrables|ouvrés) après le {date.main}`; where `sign` is `-1` and `count` is `3` or `10`, `{count} jours (ouvrables|ouvrés) avant le {date.main}`.

* **Spanish** — where `sign` is `1` and `count` is `1`, `{count.digits} día (laborable|hábil) después del {date.main}`; where `sign` is `-1` and `count` is `1`, `{count.digits} día (laborable|hábil) antes del {date.main}`; where `sign` is `1` and `count` is `3` or `10`, `{count} días (laborables|hábiles) después del {date.main}`; where `sign` is `-1` and `count` is `3` or `10`, `{count} días (laborables|hábiles) antes del {date.main}`.

* **Italian** — where `sign` is `1` and `count` is `1`, `{count.digits} giorno (lavorativo|feriale) dopo {date.il}`; where `sign` is `-1` and `count` is `1`, `{count.digits} giorno (lavorativo|feriale) prima {date.del}`; where `sign` is `1` and `count` is `3` or `10`, `{count} giorni (lavorativi|feriali) dopo {date.il}`; where `sign` is `-1` and `count` is `3` or `10`, `{count} giorni (lavorativi|feriali) prima {date.del}`.

* **Japanese** — where `sign` is `1`, `{date.main}の{count}営業日後`; where `sign` is `-1`, `{date.main}の{count}営業日前`.

```elixir
# where sign is 1 and count is 1
{:workdays, 1, {:slot, :date}}

# where sign is 1 and count is 3
{:workdays, 3, {:slot, :date}}

# where sign is 1 and count is 10
{:workdays, 10, {:slot, :date}}

# where sign is -1 and count is 1
{:workdays, -1, {:slot, :date}}

# where sign is -1 and count is 3
{:workdays, -3, {:slot, :date}}

# where sign is -1 and count is 10
{:workdays, -10, {:slot, :date}}
```

### `workdays_from_now`

The day so many working days from today.

* `{count}` is a `choice`: `[5, -5]`.

* **English** — where `count` is `5`, `in (5|five) (workdays|working days|business days)`, `5 workdays from (today|now)`; where `count` is `-5`, `(5|five) (workdays|working days|business days) ago`.

* **German** — where `count` is `5`, `in (5|fünf) (Werktagen|Arbeitstagen)`; where `count` is `-5`, `vor (5|fünf) (Werktagen|Arbeitstagen)`.

* **French** — where `count` is `5`, `dans (5|cinq) jours (ouvrables|ouvrés)`; where `count` is `-5`, `il y a (5|cinq) jours (ouvrables|ouvrés)`.

* **Spanish** — where `count` is `5`, `(en|dentro de) (5|cinco) días (laborables|hábiles)`; where `count` is `-5`, `hace (5|cinco) días (laborables|hábiles)`.

* **Italian** — where `count` is `5`, `(tra|fra) (5|cinque) giorni (lavorativi|feriali)`; where `count` is `-5`, `(5|cinque) giorni (lavorativi|feriali) fa`.

* **Japanese** — where `count` is `5`, `(5|五)営業日後`; where `count` is `-5`, `(5|五)営業日前`.

```elixir
{:workdays, {:slot, :count}, {:relative, :day, 0}}
```

### `workdays_between`

How many working days there are between two dates.

* `{from}` is a `date`: `[{2027, 6, 1}]`.

* `{to}` is a `date`: `[{2027, 6, 5}, {2027, 7, 1}]`.

* **English** — `[how many] (workdays|working days|business days) (from {from.main} to|between {from.main} and) {to.main}`.

* **German** — `[wie viele] (Werktage|Arbeitstage) (vom {from.main} bis [zum]|zwischen {from.main} und) {to.main}`.

* **French** — `[combien de] jours (ouvrables|ouvrés) (du {from.main} au|entre le {from.main} et le) {to.main}`.

* **Spanish** — `[cuántos] días (laborables|hábiles) (del {from.main} al|entre el {from.main} y el) {to.main}`.

* **Italian** — `[quanti] giorni (lavorativi|feriali) ({from.dal} {to.al}|tra {from.il} e {to.il})`.

* **Japanese** — `{from.main}から{to.main}までの営業日[数]`.

```elixir
{:workdays_between, {:slot, :from}, {:slot, :to}}
```

### `workdays_in_month`

How many working days a month has.

* `{month}` is a `month`: `[2, 6]`.

* `{year}` is a `year`: `[2027]`.

* **English** — `[how many] (workdays|working days|business days) in {month} {year}`.

* **German** — `[wie viele] (Werktage|Arbeitstage) im {month} {year}`.

* **French** — `[combien de] jours (ouvrables|ouvrés) en {month} {year}`.

* **Spanish** — `[cuántos] días (laborables|hábiles) en {month} de {year}`.

* **Italian** — `[quanti] giorni (lavorativi|feriali) (a|in) {month} {year}`.

* **Japanese** — `{year}年{month}の営業日[数]`.

```elixir
{:workdays_between, {:month, {:slot, :year}, {:slot, :month}},
 {:month, {:slot, :year}, {:slot, :month}}}
```

### `is_workday`

Whether a day is a working day.

* `{date}` is a `date`: `[{2027, 7, 3}, {2027, 7, 5}]`.

* **English** — `is {date.main} a (workday|working day|business day)[?]`.

* **German** — `ist der {date.main} ein (Werktag|Arbeitstag)[?]`.

* **French** — `le {date.main} est-il un jour (ouvrable|ouvré)[?]`.

* **Spanish** — `es el {date.main} un día (laborable|hábil)[?]`.

* **Italian** — `{date.il} è un giorno (lavorativo|feriale)[?]`.

* **Japanese** — `{date.main}は(平日|営業日)[?]`.

```elixir
{:workday?, {:slot, :date}}
```

### `weekday_of_date`

Which weekday a date is.

* `{date}` is a `date`: `[{1984, 1, 24}, {2027, 7, 4}]`.

* **English** — `[what] day of the week (is|on|was) {date.main}[?]`.

* **German** — `(welcher Wochentag ist|Wochentag am) [der] {date.main}[?]`.

* **French** — `(quel jour de la semaine est|jour de la semaine) le {date.main}[?]`.

* **Spanish** — `(qué día de la semana es|día de la semana) el {date.main}[?]`.

* **Italian** — `(che giorno della settimana è|giorno della settimana) {date.il}[?]`.

* **Japanese** — `{date.main}は何曜日[?]`.

```elixir
{:weekday_of, {:slot, :date}}
```

### `days_of_one_month`

The time between two days whose month is said once.

* **English** — `June 1( to |-|–| - )5, 2027`; `(|the )1st to (|the )5th of June 2027`; `1( to |-|–)5 June 2027`; `between June 1 and 5, 2027`.

* **German** — `[vom ]1. bis [zum ]5. Juni 2027`; `1.(-|–)5. Juni 2027`; `zwischen [dem ]1. und [dem ]5. Juni 2027`.

* **French** — `du 1er au 5 juin 2027`; `1(-|–)5 juin 2027`; `entre le 1er et le 5 juin 2027`.

* **Spanish** — `del 1 al 5 de junio de 2027`; `1(-|–)5 de junio de 2027`; `entre el 1 y el 5 de junio de 2027`.

* **Italian** — `dal 1 al 5 giugno 2027`; `1(-|–)5 giugno 2027`; `tra il 1 e il 5 giugno 2027`.

* **Japanese** — `2027年6月1日から5日まで`; `2027年6月1日(〜|–)5日`.

```elixir
{:span, {:date, 2027, 6, 1}, {:date, 2027, 6, 5}}
```

### `nights_between`

How many nights there are between two days.

* **English** — `[how many ]nights from June 1 to June 5, 2027`; `nights between June 1 and June 5, 2027`.

* **German** — `wie viele Nächte vom 1. bis 5. Juni 2027`; `Nächte zwischen [dem ]1. Juni und [dem ]5. Juni 2027`.

* **French** — `combien de nuits du 1er au 5 juin 2027`; `nuits entre le 1er juin et le 5 juin 2027`.

* **Spanish** — `cuántas noches del 1 al 5 de junio de 2027`; `noches entre el 1 de junio y el 5 de junio de 2027`.

* **Italian** — `quante notti dal 1 al 5 giugno 2027`; `notti tra il 1 giugno e il 5 giugno 2027`.

* **Japanese** — `2027年6月1日から6月5日まで何泊`.

```elixir
{:convert, {:span, {:date, 2027, 6, 1}, {:date, 2027, 6, 5}}, {:unit, "day"}}
```

### `weeks_before_today`

A day so many weeks before this one, with this one first.

* **English** — `3 weeks ago today`.

* **German** — `heute vor (3|drei) Wochen`.

* **French** — `il y a 3 semaines`.

* **Spanish** — `hace 3 semanas`.

* **Italian** — `3 settimane fa`.

* **Japanese** — `3週間前の今日`.

```elixir
{:sub, {:relative, :day, 0}, {:quantity, 3, "week"}}
```

## Counts

How many days of a kind a period has, and what is left of one.

### `weekdays_in`

How many of a weekday a period has.

* `{period}` is a `choice`: `[:month, :quarter, :year, :this_year]`.

* **English** — where `period` is `:month`, `(how many|number of) Mondays [are there] in June 2027`; where `period` is `:quarter`, `how many Mondays in Q2 2027`; where `period` is `:year`, `(how many|number of) Mondays [are there] in 2027`; where `period` is `:this_year`, `how many Mondays this year`.

* **German** — where `period` is `:month`, `(wie viele|Anzahl der) Montage [gibt es] im Juni 2027`; where `period` is `:quarter`, `wie viele Montage im Q2 2027`; where `period` is `:year`, `(wie viele|Anzahl der) Montage 2027`; where `period` is `:this_year`, `wie viele Montage dieses Jahr`.

* **French** — where `period` is `:month`, `(combien|nombre) de lundis [y a-t-il] en juin 2027`; where `period` is `:quarter`, `combien de lundis au T2 2027`; where `period` is `:year`, `(combien|nombre) de lundis [y a-t-il] en 2027`; where `period` is `:this_year`, `combien de lundis cette année`.

* **Spanish** — where `period` is `:month`, `(cuántos|número de) lunes [hay] en junio de 2027`; where `period` is `:quarter`, `cuántos lunes hay en el T2 2027`; where `period` is `:year`, `(cuántos|número de) lunes [hay] en 2027`; where `period` is `:this_year`, `cuántos lunes hay este año`.

* **Italian** — where `period` is `:month`, `(quanti|numero di) lunedì [ci sono] a giugno 2027`; where `period` is `:quarter`, `quanti lunedì ci sono nel T2 2027`; where `period` is `:year`, `(quanti|numero di) lunedì [ci sono] nel 2027`; where `period` is `:this_year`, `quanti lunedì ci sono quest'anno`.

* **Japanese** — where `period` is `:month`, `2027年6月に月曜日は何回`, `2027年6月の月曜日の数`; where `period` is `:quarter`, `Q2 2027の月曜日の数`; where `period` is `:year`, `2027年に月曜日は何回`, `2027年の月曜日の数`; where `period` is `:this_year`, `今年の月曜日の数`.

```elixir
# where period is :month
{:weekdays_between, 1, {:month, 2027, 6}, {:month, 2027, 6}}

# where period is :quarter
{:weekdays_between, 1, {:quarter, 2027, 2}, {:quarter, 2027, 2}}

# where period is :year
{:weekdays_between, 1, {:year, 2027}, {:year, 2027}}

# where period is :this_year
{:weekdays_between, 1, {:relative, :year, 0}, {:relative, :year, 0}}
```

### `weekdays_until`

How many of a weekday there are before a month begins.

* **English** — `how many Mondays [are there] until June`.

* **German** — `wie viele Montage [gibt es] bis Juni`.

* **French** — `combien de lundis [y a-t-il] jusqu'en juin`.

* **Spanish** — `cuántos lunes [hay] hasta junio`.

* **Italian** — `quanti lunedì [ci sono] fino a giugno`.

* **Japanese** — not said: まで has the month in it.

```elixir
{:weekdays_between, 1, {:relative, :day, 0}, {:sub, {:month, :nearest, 6}, {:quantity, 1, "day"}}}
```

### `weekdays_from_to`

How many of a weekday there are between two dates.

* **English** — `how many Mondays (from June 1, 2027 to|between June 1, 2027 and) August 31, 2027`.

* **German** — `wie viele Montage (vom 1. Juni 2027 bis|zwischen 1. Juni 2027 und) 31. August 2027`.

* **French** — `combien de lundis (du 1er juin 2027 au|entre le 1er juin 2027 et le) 31 août 2027`.

* **Spanish** — `cuántos lunes (del 1 de junio de 2027 al|entre el 1 de junio de 2027 y el) 31 de agosto de 2027`.

* **Italian** — `quanti lunedì (dal 1 giugno 2027 al|tra il 1 giugno 2027 e il) 31 agosto 2027`.

* **Japanese** — `2027年6月1日から2027年8月31日まで月曜日は何回`.

```elixir
{:weekdays_between, 1, {:date, 2027, 6, 1}, {:date, 2027, 8, 31}}
```

### `weekdays_left`

How many of a weekday are left in a year, with today.

* **English** — `how many Mondays [are] left (this year|in the year)`.

* **German** — `wie viele Montage noch dieses Jahr`.

* **French** — `combien de lundis reste-t-il cette année`.

* **Spanish** — `cuántos lunes quedan este año`.

* **Italian** — `quanti lunedì restano quest'anno`.

* **Japanese** — `今年の残りの月曜日の数`.

```elixir
{:weekdays_between, 1, {:relative, :day, 0}, {:relative, :year, 0}}
```

### `weekends_in`

How many weekends a period has, each counted by its first day.

* `{period}` is a `choice`: `[:month, :this_year]`.

* **English** — where `period` is `:month`, `(how many|number of) weekends [are there] in June 2027`; where `period` is `:this_year`, `how many weekends this year`.

* **German** — where `period` is `:month`, `(wie viele|Anzahl der) Wochenenden [gibt es] im Juni 2027`; where `period` is `:this_year`, `wie viele Wochenenden dieses Jahr`.

* **French** — where `period` is `:month`, `(combien|nombre) de week-ends [y a-t-il] en juin 2027`; where `period` is `:this_year`, `combien de week-ends cette année`.

* **Spanish** — where `period` is `:month`, `(cuántos|número de) fines de semana [hay] en junio de 2027`; where `period` is `:this_year`, `cuántos fines de semana hay este año`.

* **Italian** — where `period` is `:month`, `(quanti|numero di) (fine settimana|weekend) [ci sono] a giugno 2027`; where `period` is `:this_year`, `quanti (fine settimana|weekend) ci sono quest'anno`.

* **Japanese** — where `period` is `:month`, `2027年6月(に週末は何回|の週末の数)`; where `period` is `:this_year`, `今年の週末の数`.

```elixir
# where period is :month
{:weekdays_between, 6, {:month, 2027, 6}, {:month, 2027, 6}}

# where period is :this_year
{:weekdays_between, 6, {:relative, :year, 0}, {:relative, :year, 0}}
```

### `workdays_in_period`

How many working days a period has.

* `{period}` is a `choice`: `[:quarter, :half, :this_month, :next_week]`.

* **English** — where `period` is `:quarter`, `[how many] workdays in Q2 2027`; where `period` is `:half`, `workdays in the first half of 2027`; where `period` is `:this_month`, `[how many] working days this month`; where `period` is `:next_week`, `workdays next week`.

* **German** — where `period` is `:quarter`, `[wie viele] Arbeitstage im Q2 2027`; where `period` is `:half`, `Arbeitstage im ersten Halbjahr 2027`; where `period` is `:this_month`, `[wie viele] Arbeitstage diesen Monat`; where `period` is `:next_week`, `Arbeitstage nächste Woche`.

* **French** — where `period` is `:quarter`, `[combien de] jours ouvrés au T2 2027`; where `period` is `:half`, `jours ouvrés au premier semestre 2027`; where `period` is `:this_month`, `[combien de] jours ouvrés ce mois[-ci]`; where `period` is `:next_week`, `jours ouvrés la semaine prochaine`.

* **Spanish** — where `period` is `:quarter`, `[cuántos] días laborables en el T2 2027`; where `period` is `:half`, `días laborables en el primer semestre de 2027`; where `period` is `:this_month`, `[cuántos] días laborables este mes`; where `period` is `:next_week`, `días laborables la próxima semana`.

* **Italian** — where `period` is `:quarter`, `[quanti] giorni lavorativi nel T2 2027`; where `period` is `:half`, `giorni lavorativi nel primo semestre del 2027`; where `period` is `:this_month`, `[quanti] giorni lavorativi questo mese`; where `period` is `:next_week`, `giorni lavorativi la prossima settimana`.

* **Japanese** — where `period` is `:quarter`, `Q2 2027の営業日[数]`; where `period` is `:half`, `2027年上半期の営業日[数]`; where `period` is `:this_month`, `今月の営業日[数]`; where `period` is `:next_week`, `来週の営業日[数]`.

```elixir
# where period is :quarter
{:workdays_between, {:quarter, 2027, 2}, {:quarter, 2027, 2}}

# where period is :half
{:workdays_between, {:half, 2027, 1}, {:half, 2027, 1}}

# where period is :this_month
{:workdays_between, {:relative, :month, 0}, {:relative, :month, 0}}

# where period is :next_week
{:workdays_between, {:relative, :week, 1}, {:relative, :week, 1}}
```

### `workdays_until_period`

How many working days there are, with today, before a period begins or ends.

* `{end}` is a `choice`: `[:month, :end_of_month]`.

* **English** — where `end` is `:month`, `[how many] workdays until June`; where `end` is `:end_of_month`, `[how many] working days until the end of the month`.

* **German** — where `end` is `:month`, `[wie viele] Arbeitstage bis Juni`; where `end` is `:end_of_month`, `[wie viele] Arbeitstage bis (Monatsende|zum Ende des Monats)`.

* **French** — where `end` is `:month`, `[combien de] jours ouvrés jusqu'en juin`; where `end` is `:end_of_month`, `[combien de] jours ouvrés jusqu'à la fin du mois`.

* **Spanish** — where `end` is `:month`, `[cuántos] días laborables hasta junio`; where `end` is `:end_of_month`, `[cuántos] días laborables hasta (fin de mes|el final del mes)`.

* **Italian** — where `end` is `:month`, `[quanti] giorni lavorativi fino a giugno`; where `end` is `:end_of_month`, `[quanti] giorni lavorativi fino (a fine mese|alla fine del mese)`.

* **Japanese** — where `end` is `:month`, not said: まで has the month in it; where `end` is `:end_of_month`, `月末まで何営業日`, `月末までの営業日[数]`.

```elixir
# where end is :month
{:workdays_between, {:relative, :day, 0}, {:sub, {:month, :nearest, 6}, {:quantity, 1, "day"}}}

# where end is :end_of_month
{:workdays_between, {:relative, :day, 0}, {:nth, -1, :day, {:relative, :month, 0}}}
```

### `workdays_left`

How many working days are left in a month, with today.

* **English** — `[how many] workdays [are] left this month`; `workdays left in the month`.

* **German** — `[wie viele] Arbeitstage noch diesen Monat`.

* **French** — `jours ouvrés restants ce mois[-ci]`; `combien de jours ouvrés reste-t-il ce mois`.

* **Spanish** — `cuántos días laborables quedan este mes`.

* **Italian** — `quanti giorni lavorativi restano questo mese`.

* **Japanese** — `今月の残りの営業日[数]`.

```elixir
{:workdays_between, {:relative, :day, 0}, {:relative, :month, 0}}
```

### `days_left`

How many days there are to the last of a period.

* `{period}` is a `choice`: `[:month, :year]`.

* **English** — where `period` is `:month`, `[how many] days [are] left (this month|in the month)`; where `period` is `:year`, `[how many] days [are] left (this year|in the year)`.

* **German** — where `period` is `:month`, `wie viele Tage noch diesen Monat`, `Tage übrig in diesem Monat`; where `period` is `:year`, `wie viele Tage noch dieses Jahr`, `Tage übrig in diesem Jahr`.

* **French** — where `period` is `:month`, `combien de jours reste-t-il ce mois`, `jours restants ce mois`; where `period` is `:year`, `combien de jours reste-t-il cette année`, `jours restants cette année`.

* **Spanish** — where `period` is `:month`, `cuántos días quedan este mes`, `días que quedan este mes`; where `period` is `:year`, `cuántos días quedan este año`, `días restantes este año`.

* **Italian** — where `period` is `:month`, `quanti giorni (restano|mancano) questo mese`, `giorni rimanenti questo mese`; where `period` is `:year`, `quanti giorni restano quest'anno`, `giorni rimanenti quest'anno`.

* **Japanese** — where `period` is `:month`, `今月(はあと何日|の残り日数)`; where `period` is `:year`, `今年(はあと何日|の残り日数)`.

```elixir
# where period is :month
{:until, "day", {:nth, -1, :day, {:relative, :month, 0}}}

# where period is :year
{:until, "day", {:nth, -1, :day, {:relative, :year, 0}}}
```

### `hours_left`

How many hours there are before a day is over.

* **English** — `[how many] hours [are] left today`.

* **German** — `wie viele Stunden noch heute`; `Stunden übrig heute`.

* **French** — `combien d'heures reste-t-il aujourd'hui`; `heures restantes aujourd'hui`.

* **Spanish** — `cuántas horas quedan hoy`.

* **Italian** — `quante ore restano oggi`.

* **Japanese** — `今日(はあと何時間|の残り時間)`.

```elixir
{:until, "hour", {:relative, :day, 1}}
```

### `days_left_until`

How many days are left before a day.

* **English** — `[how many] days [are] left until June 5`.

* **German** — `wie viele Tage noch bis [zum] 5. Juni`.

* **French** — `(combien de jours reste-t-il|jours restants) jusqu'au 5 juin`.

* **Spanish** — `(cuántos días quedan|días que quedan) hasta el 5 de junio`.

* **Italian** — `(quanti giorni restano|giorni che restano) fino al 5 giugno`.

* **Japanese** — `6月5日まであと何日`.

```elixir
{:until, "day", {:date, :nearest, 6, 5}}
```

### `number_of_units`

How many days or weeks a period has.

* `{period}` is a `choice`: `[:month, :year]`.

* **English** — where `period` is `:month`, `number of days in June`; where `period` is `:year`, `number of days in 2028`.

* **German** — where `period` is `:month`, `Anzahl der Tage im Juni`; where `period` is `:year`, `Anzahl der Tage in 2028`.

* **French** — where `period` is `:month`, `nombre de jours en juin`; where `period` is `:year`, `nombre de jours en 2028`.

* **Spanish** — where `period` is `:month`, `número de días en junio`; where `period` is `:year`, `número de días en 2028`.

* **Italian** — where `period` is `:month`, `numero di giorni (a|in) giugno`; where `period` is `:year`, `numero di giorni nel 2028`.

* **Japanese** — where `period` is `:month`, `6月の日数`; where `period` is `:year`, `2028年の日数`.

```elixir
# where period is :month
{:convert, {:month, :nearest, 6}, {:unit, "day"}}

# where period is :year
{:convert, {:year, 2028}, {:unit, "day"}}
```

## Repeats

Days that come round.

### `every_weekday`

A weekday of every week.

* `{day}` is a `weekday`: `[1, 2, 3, 4, 5, 6, 7]`.

* **English** — `(every|each) {day}`.

* **German** — `jeden {day}`.

* **French** — `chaque {day}`; `tous les {day.many}`.

* **Spanish** — `cada {day}`; `todos los {day.many}`.

* **Italian** — `ogni {day}`; `{day.many}`.

* **Japanese** — `毎週{day}`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], []}
```

### `every_two_weekdays`

Two weekdays of every week.

* `{first}` is a `weekday`: `[1, 2]`.

* `{second}` is a `weekday`: `[3, 5]`.

* **English** — `every {first} and {second}`.

* **German** — `jeden {first} und {second}`.

* **French** — `chaque {first} et {second}`; `tous les {first.many} et {second.many}`.

* **Spanish** — `cada {first} y {second}`; `todos los {first.many} y {second.many}`.

* **Italian** — `ogni {first} e {second}`.

* **Japanese** — `毎週{first}と{second}`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :first}, nil: {:slot, :second}]], []}
```

### `every_weekday_range`

Every day from one weekday to another.

* `{first}` is a `weekday`: `[1]`.

* `{second}` is a `weekday`: `[5]`.

* **English** — `every {first} to {second}`.

* **German** — `jeden {first} bis {second}`.

* **French** — `chaque {first} à {second}`.

* **Spanish** — `cada {first} a {second}`.

* **Italian** — `ogni {first} a {second}`.

* **Japanese** — `毎週{first}から{second}[まで]`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]], []}
```

### `every_workday`

Every working day.

* **English** — `every (workday|weekday|working day|business day)`; `on weekdays`.

* **German** — `jeden (Werktag|Arbeitstag)`.

* **French** — `chaque jour (ouvrable|ouvré)`; `tous les jours (ouvrables|ouvrés)`.

* **Spanish** — `cada día (laborable|hábil)`; `todos los días (laborables|hábiles)`.

* **Italian** — `ogni giorno (lavorativo|feriale)`; `tutti i giorni (lavorativi|feriali)`; `nei giorni feriali`.

* **Japanese** — `毎営業日`; `平日毎日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]], []}
```

### `other_weekday`

A weekday of every second week.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every (other|second|2nd) {day}`; `every (two|2) weeks on {day}`.

* **German** — `jeden (zweiten|2.) {day}`; `alle (zwei|2) Wochen am {day}`.

* **French** — `toutes les (deux|2) semaines le {day}`; `un {day} sur deux`.

* **Spanish** — `cada (dos|2) semanas el {day}`.

* **Italian** — `ogni (due|2) settimane [il] {day}`.

* **Japanese** — `隔週{day}`.

```elixir
{:repeat, {2, "week"}, [weekdays: [nil: {:slot, :day}]], []}
```

### `weekday_of_every_month`

A weekday by its place in every month.

* `{position}` is a `position`: `[1, 2, -1]`.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `[the] {position} {day} of (every|each|the) month`; `every {position} {day} of the month`.

* **German** — `{position.er} {day} im Monat`; `jeden {position.en} {day} im Monat`.

* **French** — `[le] {position.m} {day} (du|de chaque) mois`.

* **Spanish** — `[el] {position.m} {day} (del|de cada) mes`.

* **Italian** — `{position.m} {day} (del|di ogni) mese`.

* **Japanese** — `毎月{position}{day}`.

```elixir
{:repeat, {1, "month"}, [weekdays: [{{:slot, :position}, {:slot, :day}}]], []}
```

### `two_weekdays_of_every_month`

Two weekdays by their places in every month.

* `{day}` is a `weekday`: `[1, 2]`.

* **English** — `[every] (first|1st) and (third|3rd) {day} of the month`.

* **German** — `(erster|1.) und (dritter|3.) {day} im Monat`.

* **French** — `(premier|1er) et (troisième|3e) {day} du mois`.

* **Spanish** — `(primer|1.er) y (tercer|3.er) {day} del mes`.

* **Italian** — `(primo|1º) e (terzo|3º) {day} del mese`.

* **Japanese** — `毎月第1[(・|と)]第3{day}`.

```elixir
{:repeat, {1, "month"}, [weekdays: [{1, {:slot, :day}}, {3, {:slot, :day}}]], []}
```

### `day_of_every_month`

A day of every month.

* `{day}` is a `choice`: `[1, 15]`.

* **English** — where `day` is `1`, `[on] the 1st of (every|each) month`, `every month on the 1st`; where `day` is `15`, `[on] the 15th of (every|each) month`, `every month on the 15th`.

* **German** — where `day` is `1`, `am 1. jedes Monats`, `jeden Monat am 1.`; where `day` is `15`, `am 15. jedes Monats`, `jeden Monat am 15.`.

* **French** — where `day` is `1`, `le 1er de chaque mois`, `chaque mois le 1er`; where `day` is `15`, `le 15 de chaque mois`, `chaque mois le 15`.

* **Spanish** — where `day` is `1`, `el 1 de cada mes`, `cada mes el 1`; where `day` is `15`, `el 15 de cada mes`, `cada mes el 15`.

* **Italian** — where `day` is `1`, `il (1|1º|primo) di ogni mese`, `ogni mese il 1`; where `day` is `15`, `il 15 di ogni mese`, `ogni mese il 15`.

* **Japanese** — where `day` is `1`, `毎月1日`; where `day` is `15`, `毎月15日`.

```elixir
{:repeat, {1, "month"}, [days: [slot: :day]], []}
```

### `last_day_of_every_month`

The last day of every month.

* **English** — `[the] last day of (every|each) month`; `every month on the last day`; `[the] end of the month every month`; `every month at the end`.

* **German** — `letzter Tag jedes Monats`; `am letzten Tag jedes Monats`; `am Ende des Monats jeden Monat`; `jeden Monat am Ende`.

* **French** — `[le] dernier jour de chaque mois`; `fin du mois tous les mois`; `chaque mois à la fin`.

* **Spanish** — `[el] último día de cada mes`; `a final de mes cada mes`; `cada mes al final`.

* **Italian** — `[l']ultimo giorno di ogni mese`; `a fine mese ogni mese`; `ogni mese alla fine`.

* **Japanese** — `毎月(末|最終日)`.

```elixir
{:repeat, {1, "month"}, [days: [-1]], []}
```

### `weekdays_in_the_plural`

Every one of a weekday, or of weekends, by its plural.

* `{days}` is a `choice`: `[:one, :two, :weekends]`.

* **English** — where `days` is `:one`, `[on] Mondays`; where `days` is `:two`, `[on] Mondays and Thursdays`; where `days` is `:weekends`, `[on] weekends`.

* **German** — where `days` is `:one`, `montags`; where `days` is `:two`, `montags und donnerstags`; where `days` is `:weekends`, `[an] Wochenenden`, `wochenends`.

* **French** — where `days` is `:one`, `les lundis`; where `days` is `:two`, `les lundis et jeudis`, `les lundis et les jeudis`; where `days` is `:weekends`, `les week-ends`.

* **Spanish** — where `days` is `:one`, `los lunes`; where `days` is `:two`, `los lunes y jueves`, `los lunes y los jueves`; where `days` is `:weekends`, `los fines de semana`.

* **Italian** — where `days` is `:one`, `i lunedì`; where `days` is `:two`, `i lunedì e giovedì`, `i lunedì e i giovedì`; where `days` is `:weekends`, `nei (fine settimana|weekend)`.

* **Japanese** — not said: with 毎週, as in the rule every_weekday.

```elixir
# where days is :one
{:repeat, {1, "week"}, [weekdays: [nil: 1]], []}

# where days is :two
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 4]], []}

# where days is :weekends
{:repeat, {1, "week"}, [weekdays: [nil: 6, nil: 7]], []}
```

### `weekday_in_the_plural_bounded`

Every one of a weekday in a month, by its plural.

* **English** — `[on] Mondays in June 2028`.

* **German** — `montags im Juni 2028`.

* **French** — `les lundis de juin 2028`; `les lundis en juin 2028`.

* **Spanish** — `los lunes de junio de 2028`; `los lunes en junio de 2028`.

* **Italian** — `tutti i lunedì di giugno 2028`; `ogni lunedì di giugno 2028`.

* **Japanese** — not said: with 毎週, as in the rule every_weekday_in_month.

```elixir
{:repeat, {1, "year"}, [weekdays: [nil: 1], months: [6]],
 [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
```

### `every_day`

Every day.

* **English** — `every day`; `each day`.

* **German** — `jeden Tag`.

* **French** — `chaque jour`; `tous les jours`.

* **Spanish** — `cada día`; `todos los días`.

* **Italian** — `ogni giorno`; `tutti i giorni`.

* **Japanese** — `毎日`.

```elixir
{:repeat, {1, "day"}, [], []}
```

### `every_few`

Every so many days or weeks, counted from today.

* `{length}` is a `length`: `[{2, :day}, {3, :day}, {2, :week}, {3, :month}]`.

* **English** — `every {length}`.

* **German** — `alle {length}`.

* **French** — where `length` is `{2, :week}`, `toutes les {length}`; where `length` is `{2, :day}` or `{3, :day}` or `{3, :month}`, `tous les {length}`.

* **Spanish** — `cada {length}`.

* **Italian** — `ogni {length}`.

* **Japanese** — `{length}ごと[に]`.

```elixir
# where length is {2, :day}
{:repeat, {2, "day"}, [], []}

# where length is {3, :day}
{:repeat, {3, "day"}, [], []}

# where length is {2, :week}
{:repeat, {2, "week"}, [], []}

# where length is {3, :month}
{:repeat, {3, "month"}, [], []}
```

### `every_few_apart`

A day with so many between it and the next, counted from today.

* `{length}` is a `length`: `[{1, :day}, {2, :day}]`.

* **English** — not said: said as every so many days, in the rule every_few.

* **German** — not said: said as every so many days, in the rule every_few.

* **French** — not said: said as every so many days, in the rule every_few.

* **Spanish** — not said: said as every so many days, in the rule every_few.

* **Italian** — not said: said as every so many days, in the rule every_few.

* **Japanese** — `{length}おき[に]`.

```elixir
# where length is {1, :day}
{:repeat, {2, "day"}, [], []}

# where length is {2, :day}
{:repeat, {3, "day"}, [], []}
```

### `every_year`

A date of every year.

* `{date}` is a `date`: `[{:nearest, 12, 25}, {:nearest, 6, 1}]`.

* **English** — `every {date.main}`; `every year on {date.main}`.

* **German** — `jedes Jahr am {date.main}`; `jeden {date.main}`.

* **French** — `chaque {date.main}`; `chaque année le {date.main}`; `tous les ans le {date.main}`.

* **Spanish** — `cada {date.main}`; `cada año el {date.main}`.

* **Italian** — `ogni {date.main}`; `ogni anno {date.il}`.

* **Japanese** — `毎年{date.main}`.

```elixir
# where date is {:nearest, 12, 25}
{:repeat, {1, "year"}, [days: [25], months: [12]], []}

# where date is {:nearest, 6, 1}
{:repeat, {1, "year"}, [days: [1], months: [6]], []}
```

### `every_day_but`

Every day but one weekday.

* `{day}` is a `weekday`: `[7, 6]`.

* **English** — `every day (except|but|except for|excluding) {day}`.

* **German** — `jeden Tag (außer|ausgenommen) {day}`.

* **French** — `tous les jours (sauf|excepté) le {day}`.

* **Spanish** — `todos los días (excepto|salvo|menos) el {day}`.

* **Italian** — `(ogni giorno|tutti i giorni) (tranne|eccetto|salvo|escluso) [il ]{day}`.

* **Japanese** — `{day}以外の毎日`; `毎日\({day}を除く\)`.

```elixir
# where day is 7
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5, nil: 6]], []}

# where day is 6
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5, nil: 7]], []}
```

### `every_weekday_until`

A weekday of every week, until a date, which is one of the days.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `every Monday (until|till) {date.main}`.

* **German** — `jeden Montag bis [zum] {date.main}`.

* **French** — `chaque lundi jusqu'au {date.main}`.

* **Spanish** — `cada lunes hasta el {date.main}`.

* **Italian** — `ogni lunedì fino {date.al}`.

* **Japanese** — `{date.main}まで毎週月曜日`; `毎週月曜日 {date.main}まで`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [until: ~D[2028-12-15]]}
```

### `every_weekday_in_month`

A weekday of every week of one month.

* `{month}` is a `month`: `[6, 9]`.

* `{year}` is a `year`: `[2028]`.

* **English** — `every Monday in {month} {year}`.

* **German** — `jeden Montag im {month} {year}`.

* **French** — `chaque lundi en {month} {year}`.

* **Spanish** — `cada lunes en {month} de {year}`.

* **Italian** — `ogni lunedì (a|di) {month} {year}`.

* **Japanese** — `{year}年{month}の毎週月曜日`.

```elixir
{:repeat, {1, "year"}, [weekdays: [nil: 1], months: [slot: :month]],
 [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
```

### `every_weekday_from`

A weekday of every week, from a date on.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `every Monday (from|starting) {date.main}`.

* **German** — `jeden Montag ab [dem] {date.main}`.

* **French** — `chaque lundi à partir du {date.main}`.

* **Spanish** — `cada lunes (desde el|a partir del) {date.main}`.

* **Italian** — `ogni lunedì ({date.dal}|a partire {date.dal})`.

* **Japanese** — `{date.main}から毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2028-12-15]]}
```

### `every_weekday_from_counted`

A weekday of every week, from a number of days, weeks or months on.

* `{length}` is a `length`: `[{10, :day}, {2, :week}, {3, :month}]`.

* **English** — `every Monday (starting|beginning) in {length}`; `every Monday from {length} from (now|today)`.

* **German** — `jeden Montag ab in {length.dative}`.

* **French** — `chaque lundi à partir de dans {length}`.

* **Spanish** — `cada lunes a partir de dentro de {length}`.

* **Italian** — `ogni lunedì a partire da tra {length}`.

* **Japanese** — `{length}後から毎週月曜日`.

```elixir
# where length is {10, :day}
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2027-01-06]]}

# where length is {2, :week}
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2027-01-10]]}

# where length is {3, :month}
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2027-03-27]]}
```

### `every_weekday_from_days_after`

A weekday of every week, from so many days after a date on.

* **English** — `every Monday (starting|from) 10 days after March 31, 2027`.

* **German** — `jeden Montag ab 10 Tage nach dem 31. März 2027`.

* **French** — `chaque lundi à partir de 10 jours après le 31 mars 2027`.

* **Spanish** — `cada lunes desde 10 días después del 31 de marzo de 2027`.

* **Italian** — `ogni lunedì da 10 giorni dopo il 31 marzo 2027`.

* **Japanese** — `2027年3月31日の10日後から毎週月曜日`; `2027年3月末の10日後から毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2027-04-10]]}
```

### `every_day_until_days_before`

Every day until so many days before a date.

* **English** — `every day until 3 days before June 5, 2029`.

* **German** — `jeden Tag bis 3 Tage vor dem 5. Juni 2029`.

* **French** — `chaque jour jusqu'à 3 jours avant le 5 juin 2029`.

* **Spanish** — `cada día hasta 3 días antes del 5 de junio de 2029`.

* **Italian** — `ogni giorno fino a 3 giorni prima del 5 giugno 2029`.

* **Japanese** — `2029年6月5日の3日前まで毎日`.

```elixir
{:repeat, {1, "day"}, [], [until: ~D[2029-06-02]]}
```

### `end_of_a_month_every_year`

The last day of a month, every year.

* **English** — `every year at the end of March`; `[the] end of March every year`; `every end of March`.

* **German** — `jedes Jahr Ende März`; `Ende März jedes Jahr`.

* **French** — `chaque année fin mars`; `chaque année à la fin de mars`.

* **Spanish** — `cada año a fin de marzo`; `cada año al final de marzo`.

* **Italian** — `ogni anno a fine marzo`; `ogni anno alla fine di marzo`.

* **Japanese** — `毎年3月末`; `3月末毎年`.

```elixir
{:repeat, {1, "year"}, [days: [-1], months: [3]], []}
```

### `days_before_the_end_of_every_month`

So many days before the last day of every month.

* **English** — `(3|three) days before [the] end of every month`; `3 days before the last day of every month`; `every month 3 days before the end`.

* **German** — `3 Tage vor dem Ende jedes Monats`; `3 Tage vor jedem Monatsende`; `jeden Monat 3 Tage vor Monatsende`.

* **French** — `3 jours avant la fin de chaque mois`; `3 jours avant le dernier jour de chaque mois`.

* **Spanish** — `3 días antes del (fin|final) de cada mes`; `3 días antes del último día de cada mes`.

* **Italian** — `3 giorni prima della fine di ogni mese`; `3 giorni prima dell'ultimo giorno di ogni mese`.

* **Japanese** — `毎月末の3日前`; `毎月末日の3日前`.

```elixir
{:repeat, {1, "month"}, [days: [-4]], []}
```

### `days_after_a_day_of_every_month`

So many days after a day of every month.

* **English** — `2 days after the 15th of every month`.

* **German** — `2 Tage nach dem 15. jedes Monats`.

* **French** — `2 jours après le 15 de chaque mois`.

* **Spanish** — `2 días después del 15 de cada mes`.

* **Italian** — `2 giorni dopo il 15 di ogni mese`.

* **Japanese** — `毎月15日の2日後`.

```elixir
{:repeat, {1, "month"}, [days: [17]], []}
```

### `days_before_the_first_of_every_month`

So many days before the first of every month, counted from the end of the one before.

* **English** — `3 days before the 1st of every month`.

* **German** — `3 Tage vor dem 1. jedes Monats`.

* **French** — `3 jours avant le 1er de chaque mois`.

* **Spanish** — `3 días antes del 1 de cada mes`.

* **Italian** — `3 giorni prima del 1 di ogni mese`.

* **Japanese** — `毎月1日の3日前`.

```elixir
{:repeat, {1, "month"}, [days: [-3]], []}
```

### `days_before_a_date_every_year`

So many days before a date of every year.

* **English** — `3 days before June 5 every year`; `3 days before every June 5`.

* **German** — `jedes Jahr 3 Tage vor dem 5. Juni`.

* **French** — `chaque année 3 jours avant le 5 juin`.

* **Spanish** — `cada año 3 días antes del 5 de junio`.

* **Italian** — `ogni anno 3 giorni prima del 5 giugno`.

* **Japanese** — `毎年6月5日の3日前`.

```elixir
{:repeat, {1, "year"}, [days: [2], months: [6]], []}
```

### `days_before_every_weekday`

So many days before a weekday of every week, which is another weekday.

* **English** — `3 days before every Monday`.

* **German** — `3 Tage vor jedem Montag`.

* **French** — `3 jours avant chaque lundi`.

* **Spanish** — `3 días antes de cada lunes`.

* **Italian** — `3 giorni prima di ogni lunedì`.

* **Japanese** — `毎週月曜日の3日前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 5]], []}
```

### `days_before_the_last_weekday`

So many days before a weekday that is in no fixed place in its month.

* **English** — `3 days before the last Friday of every month`.

* **German** — `3 Tage vor dem letzten Freitag jedes Monats`.

* **French** — `3 jours avant le dernier vendredi de chaque mois`.

* **Spanish** — `3 días antes del último viernes de cada mes`.

* **Italian** — `3 giorni prima dell'ultimo venerdì di ogni mese`.

* **Japanese** — `毎月最後の金曜日の3日前`.

```elixir
{:repeat, {1, "month"}, [weekdays: [{-1, 5}], away: -3], []}
```

### `days_before_every_holiday`

So many days before a day with a name, in every year.

* **English** — `(3|three) days before every Christmas`; `3 days before Christmas every year`; `every year 3 days before Christmas`.

* **German** — `3 Tage vor jedem Weihnachten`; `jedes Jahr 3 Tage vor Weihnachten`.

* **French** — `3 jours avant chaque Noël`; `chaque année 3 jours avant Noël`.

* **Spanish** — `3 días antes de cada Navidad`; `cada año 3 días antes de Navidad`.

* **Italian** — `3 giorni prima di ogni Natale`; `ogni anno 3 giorni prima di Natale`.

* **Japanese** — `毎年[の]クリスマスの3日前`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day", away: -3], []}
```

### `days_after_every_holiday`

So many days after a day with a name that moves from year to year.

* **English** — `3 days after every Easter`.

* **German** — `3 Tage nach jedem Ostern`.

* **French** — `chaque année 3 jours après Pâques`.

* **Spanish** — `cada año 3 días después de Pascua`.

* **Italian** — `ogni anno 3 giorni dopo Pasqua`; `3 giorni dopo ogni Pasqua`.

* **Japanese** — `毎年復活祭の3日後`.

```elixir
{:repeat, {1, "year"}, [holiday: "Easter Sunday", away: 3], []}
```

### `many_days_before_the_end_of_every_month`

So many days before the last day of every month that it is in another in some.

* **English** — `30 days before the end of every month`.

* **German** — `30 Tage vor dem Ende jedes Monats`.

* **French** — `30 jours avant la fin de chaque mois`.

* **Spanish** — `30 días antes del fin de cada mes`.

* **Italian** — `30 giorni prima della fine di ogni mese`.

* **Japanese** — `毎月末の30日前`.

```elixir
{:repeat, {1, "month"}, [days: [-1], away: -30], []}
```

### `end_of_every_other_month`

The last day of every second month.

* **English** — `[the] end of every (other|second) month`; `[the] end of every 2 months`.

* **German** — `Ende jedes zweiten Monats`; `am Ende alle zwei Monate`.

* **French** — `la fin de tous les (deux|2) mois`.

* **Spanish** — `el (fin|final) de cada (dos|2) meses`.

* **Italian** — `la fine di ogni (due|2) mesi`.

* **Japanese** — `隔月末`; `隔月の末日`; `2ヶ月(ごと|毎)の(末日|月末)`.

```elixir
{:repeat, {2, "month"}, [days: [-1]], []}
```

### `days_before_the_end_of_every_other_month`

So many days before the last day of every second month.

* **English** — `3 days before the end of every other month`.

* **German** — `3 Tage vor dem Ende jedes zweiten Monats`.

* **French** — `3 jours avant la fin de tous les deux mois`.

* **Spanish** — `3 días antes del fin de cada dos meses`.

* **Italian** — `3 giorni prima della fine di ogni due mesi`.

* **Japanese** — `隔月末の3日前`.

```elixir
{:repeat, {2, "month"}, [days: [-4]], []}
```

### `day_beside_a_repeat`

A day beside a repeat that no word joins to it.

* **English** — `June 5 every Monday`; `every Monday June 5`; `the 5th every Monday`; `tomorrow every Monday`.

* **German** — `5. Juni jeden Montag`; `jeden Montag 5. Juni`; `Ende März jeden Montag`.

* **French** — `5 juin chaque lundi`; `chaque lundi 5 juin`; `fin mars chaque lundi`.

* **Spanish** — `5 de junio cada lunes`; `cada lunes 5 de junio`; `fin de marzo cada lunes`.

* **Italian** — `5 giugno ogni lunedì`; `ogni lunedì 5 giugno`; `fine marzo ogni lunedì`.

* **Japanese** — `3月末の10日後毎週月曜日9時から17時`; `10日後毎週月曜日`; `5日毎週月曜日`; `3月末毎週月曜日`; `来週の金曜日毎週月曜日`.

```elixir
:refused
```

### `weekday_after_date`

The first weekday after a date, or the last before it.

* `{side}` is a `choice`: `[:after, :before]`.

* `{date}` is a `date`: `[{2027, 6, 2}]`.

* **English** — where `side` is `:after`, `[the] first Monday after {date.main}`; where `side` is `:before`, `[the] last Monday before {date.main}`.

* **German** — where `side` is `:after`, `erster Montag nach dem {date.main}`; where `side` is `:before`, `letzter Montag vor dem {date.main}`.

* **French** — where `side` is `:after`, `[le] premier lundi après le {date.main}`; where `side` is `:before`, `[le] dernier lundi avant le {date.main}`.

* **Spanish** — where `side` is `:after`, `[el] primer lunes después del {date.main}`; where `side` is `:before`, `[el] último lunes antes del {date.main}`.

* **Italian** — where `side` is `:after`, `[il] primo lunedì dopo {date.il}`; where `side` is `:before`, `[l']ultimo lunedì prima {date.del}`.

* **Japanese** — where `side` is `:after`, `{date.main}[の]後の最初の月曜日`; where `side` is `:before`, `{date.main}[の]前の最後の月曜日`.

```elixir
# where side is :after
{:date, 2027, 6, 7}

# where side is :before
{:date, 2027, 5, 31}
```

### `quarterly`

Something that comes round each quarter, by its adverb.

* **English** — `quarterly from June 1, 2027`.

* **German** — `vierteljährlich ab 1. Juni 2027`.

* **French** — `trimestriellement à partir du 1er juin 2027`.

* **Spanish** — `trimestralmente desde el 1 de junio de 2027`.

* **Italian** — `trimestralmente dal 1 giugno 2027`.

* **Japanese** — not said: said with `ごと`, `6月1日から3か月ごと`.

```elixir
{:repeat, {3, "month"}, [], [from: ~D[2027-06-01]]}
```

### `monthly_on`

A day of every month, by an adverb.

* **English** — `monthly on the 15th`.

* **German** — `monatlich am 15.`.

* **French** — `mensuellement le 15`.

* **Spanish** — `mensualmente el 15`.

* **Italian** — `mensilmente il 15`.

* **Japanese** — not said: said with `毎月`, `毎月15日`.

```elixir
{:repeat, {1, "month"}, [days: [15]], []}
```

### `weekly_on`

A weekday of every week, by an adverb.

* **English** — `weekly on Monday`.

* **German** — `wöchentlich am Montag`.

* **French** — `hebdomadairement le lundi`.

* **Spanish** — `semanalmente el lunes`.

* **Italian** — `settimanalmente il lunedì`.

* **Japanese** — not said: said with `毎週`, `毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], []}
```

### `yearly_on`

A day of every year, by an adverb.

* **English** — `(annually|yearly) on June 1`.

* **German** — `jährlich am 1. Juni`.

* **French** — `annuellement le 1er juin`.

* **Spanish** — `anualmente el 1 de junio`.

* **Italian** — `annualmente il 1 giugno`.

* **Japanese** — not said: said with `毎年`, `毎年6月1日`.

```elixir
{:repeat, {1, "year"}, [days: [1], months: [6]], []}
```

### `days_apart_from`

Every few days from a day.

* **English** — `every 3 days from June 1, 2027`.

* **German** — `alle 3 Tage ab 1. Juni 2027`.

* **French** — `tous les 3 jours à partir du 1er juin 2027`.

* **Spanish** — `cada 3 días desde el 1 de junio de 2027`.

* **Italian** — `ogni 3 giorni dal 1 giugno 2027`.

* **Japanese** — `2027年6月1日から3日ごと`.

```elixir
{:repeat, {3, "day"}, [], [from: ~D[2027-06-01]]}
```

### `weekday_for_length`

A weekday that comes round for a length of time.

* **English** — `every Monday for (3|three) weeks`; `for 3 weeks every Monday`; `Mondays for 3 weeks`; `every Monday over the next 3 weeks`.

* **German** — `jeden Montag für (3|drei) Wochen`; `jeden Montag (3|drei) Wochen lang`; `montags für 3 Wochen`.

* **French** — `tous les lundis pendant (3|trois) semaines`; `chaque lundi pendant 3 semaines`.

* **Spanish** — `(cada lunes|todos los lunes) durante (3|tres) semanas`.

* **Italian** — `(ogni lunedì|tutti i lunedì) per (3|tre) settimane`.

* **Japanese** — `(3|三)週間毎週月曜日`; `毎週月曜日を3週間`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [for: {3, "week"}]}
```

### `days_for_length_from`

Every day of a length of time that begins on a day.

* **English** — `every day for 3 days from June 1, 2027`; `every day from June 1, 2027 for 3 days`.

* **German** — `jeden Tag für 3 Tage ab 1. Juni 2027`; `jeden Tag ab 1. Juni 2027 für 3 Tage`.

* **French** — `tous les jours pendant 3 jours à partir du 1er juin 2027`.

* **Spanish** — `cada día durante 3 días desde el 1 de junio de 2027`.

* **Italian** — `ogni giorno per 3 giorni dal 1 giugno 2027`.

* **Japanese** — `2027年6月1日から3日間毎日`.

```elixir
{:repeat, {1, "day"}, [], [from: ~D[2027-06-01], for: {3, "day"}]}
```

### `month_long`

A weekday that comes round for one month.

* **English** — `every Monday for (a|one|1) month`.

* **German** — `jeden Montag für einen Monat`; `jeden Montag einen Monat lang`.

* **French** — `tous les lundis pendant un mois`.

* **Spanish** — `cada lunes durante un mes`.

* **Italian** — `ogni lunedì per un mese`.

* **Japanese** — `毎週月曜日を1か月間`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [for: {1, "month"}]}
```

### `weekday_so_many_times`

A weekday that comes round so many times.

* **English** — `every Monday[,] 4 times`; `every Monday for 4 times`.

* **German** — `jeden Montag 4 Mal`; `jeden Montag viermal`.

* **French** — `tous les lundis[,] 4 fois`.

* **Spanish** — `cada lunes[,] 4 veces`.

* **Italian** — `ogni lunedì[,] 4 volte`.

* **Japanese** — `毎週月曜日(4|四)回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [times: 4]}
```

### `weekday_once`

A weekday that comes once.

* **English** — `every Monday (once|1 time)`.

* **German** — `jeden Montag (einmal|1 Mal)`.

* **French** — `chaque lundi (une|1) fois`.

* **Spanish** — `cada lunes (una|1) vez`.

* **Italian** — `ogni lunedì (una|1) volta`.

* **Japanese** — `毎週月曜日(1|一)回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [times: 1]}
```

### `weekday_twice`

A weekday that comes twice.

* **English** — `every Monday twice`.

* **German** — `jeden Montag zweimal`.

* **French** — `chaque lundi deux fois`.

* **Spanish** — `cada lunes dos veces`.

* **Italian** — `ogni lunedì due volte`.

* **Japanese** — `毎週月曜日(2|二)回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [times: 2]}
```

### `once_each_weekday`

Once on each of a weekday, which is every one.

* **English** — `once every Monday`.

* **German** — `einmal jeden Montag`.

* **French** — `une fois chaque lundi`.

* **Spanish** — `una vez cada lunes`.

* **Italian** — `una volta ogni lunedì`.

* **Japanese** — not said: as every Monday, `毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], []}
```

### `next_weekdays`

So many of a weekday that are coming.

* **English** — `[the ]next (3|three) Mondays`.

* **German** — `[die ]nächsten (3|drei) Montage`.

* **French** — `[les ](3|trois) prochains lundis`.

* **Spanish** — `[los ]próximos (3|tres) lunes`.

* **Italian** — `[i ]prossimi (3|tre) lunedì`.

* **Japanese** — `次の3回の月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [times: 3]}
```

### `next_weekdays_from`

So many of a weekday from a day.

* **English** — `next 3 Mondays from June 1, 2027`.

* **German** — `die nächsten 3 Montage ab 1. Juni 2027`.

* **French** — `les 3 prochains lundis à partir du 1er juin 2027`.

* **Spanish** — `los próximos 3 lunes desde el 1 de junio de 2027`.

* **Italian** — `i prossimi 3 lunedì dal 1 giugno 2027`.

* **Japanese** — not said: said with 毎週, `2027年6月1日から毎週月曜日3回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2027-06-01], times: 3]}
```

### `on_working_days`

The days of work at a time.

* **English** — `weekdays at (8|8am)`.

* **German** — `werktags um 8[ Uhr]`; `wochentags um 8[ Uhr]`.

* **French** — `en semaine à 8h`; `les jours ouvrés à 8h`.

* **Spanish** — `entre semana a las 8`.

* **Italian** — `nei giorni feriali alle 8`; `giorni feriali alle 8`.

* **Japanese** — `平日8時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [at: {:time, 8, 0, 0}]}
```

### `fourteen_days`

A weekday every so many days that are whole weeks.

* **English** — `every 14 days on Monday`.

* **German** — `alle 14 Tage (montags|am Montag)`.

* **French** — `tous les (14|15) jours le lundi`.

* **Spanish** — `cada (14|15) días los lunes`.

* **Italian** — `ogni (14|15) giorni il lunedì`.

* **Japanese** — not said: said in weeks, `2週間ごとに月曜日`.

```elixir
{:repeat, {2, "week"}, [weekdays: [nil: 1]], []}
```

### `next_to_last`

The last weekday but one of a month.

* **English** — `(second to last|next to last|penultimate) Friday of June 2027`.

* **German** — `vorletzter Freitag im Juni 2027`.

* **French** — `avant-dernier vendredi de juin 2027`.

* **Spanish** — `penúltimo viernes de junio de 2027`.

* **Italian** — `penultimo venerdì di giugno 2027`.

* **Japanese** — not said: counted from the start, `第3金曜日`.

```elixir
{:repeat, {1, "year"}, [weekdays: [{-2, 5}], months: [6]],
 [from: ~D[2027-01-01], until: ~D[2027-12-31]]}
```

### `numbered_day_of_months`

A day of every month with the word for a day.

* **English** — `the 15th day of every month`.

* **German** — `am 15. Tag jeden Monats`.

* **French** — `le 15e jour de chaque mois`.

* **Spanish** — `el día 15 de cada mes`.

* **Italian** — `il giorno 15 di ogni mese`.

* **Japanese** — `毎月15日`.

```elixir
{:repeat, {1, "month"}, [days: [15]], []}
```

### `weekday_in_a_half`

A weekday through half of a year.

* **English** — `every Monday in (the first half of|H1) 2028`.

* **German** — `jeden Montag im (ersten|1.) Halbjahr 2028`.

* **French** — `tous les lundis (du|au) premier semestre 2028`.

* **Spanish** — `todos los lunes (del|en el) primer semestre de 2028`.

* **Italian** — `tutti i lunedì (del|nel) primo semestre del 2028`.

* **Japanese** — `2028年上半期の毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2028-01-01], until: ~D[2028-06-30]]}
```

### `weekday_in_a_quarter`

A weekday through a quarter of a year.

* **English** — `every Monday in (the second quarter of|Q2) 2028`.

* **German** — `jeden Montag im (zweiten|2.) Quartal 2028`.

* **French** — `tous les lundis du deuxième trimestre 2028`.

* **Spanish** — `todos los lunes del segundo trimestre de 2028`.

* **Italian** — `tutti i lunedì del secondo trimestre del 2028`.

* **Japanese** — not said: with the quarter in digits, which is `Q2 2028の毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2028-04-01], until: ~D[2028-06-30]]}
```

### `weekday_until_a_half`

A weekday that stops where half of a year begins.

* **English** — `every Monday until (the second half of|H2) 2028`.

* **German** — `jeden Montag bis zum zweiten Halbjahr 2028`.

* **French** — `tous les lundis jusqu'au deuxième semestre 2028`.

* **Spanish** — `todos los lunes hasta el segundo semestre de 2028`.

* **Italian** — `tutti i lunedì fino al secondo semestre del 2028`.

* **Japanese** — not said: まで has all of what it names.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [until: ~D[2028-06-30]]}
```

### `every_second_quarter`

Every second quarter of a year.

* **English** — `every (second|other) quarter of 2028`.

* **German** — `jedes zweite Quartal 2028`.

* **French** — `un trimestre sur deux en 2028`.

* **Spanish** — `un trimestre de cada dos en 2028`.

* **Italian** — `un trimestre su due nel 2028`.

* **Japanese** — not said: written as months, `6か月ごと`.

```elixir
{:repeat, {6, "month"}, [], [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
```

### `days_until_weekday_after_date`

How long it is until the first weekday after a date.

* **English** — `days until the first Monday after June 2, 2027`.

* **German** — `Tage bis zum ersten Montag nach dem 2. Juni 2027`.

* **French** — `jours jusqu'au premier lundi après le 2 juin 2027`.

* **Spanish** — `días hasta el primer lunes después del 2 de junio de 2027`.

* **Italian** — `giorni fino al primo lunedì dopo il 2 giugno 2027`.

* **Japanese** — `2027年6月2日の後の最初の月曜日まで何日`.

```elixir
{:until, "day", {:date, 2027, 6, 7}}
```

### `workdays_until_weekday_after_date`

How many working days there are until the first weekday after a date.

* **English** — `workdays until the first Monday after June 2, 2027`.

* **German** — `Arbeitstage bis zum ersten Montag nach dem 2. Juni 2027`.

* **French** — `jours ouvrables jusqu'au premier lundi après le 2 juin 2027`.

* **Spanish** — `días laborables hasta el primer lunes después del 2 de junio de 2027`.

* **Italian** — `giorni lavorativi fino al primo lunedì dopo il 2 giugno 2027`.

* **Japanese** — `2027年6月2日の後の最初の月曜日までの営業日数`.

```elixir
{:workdays_between, {:relative, :day, 0}, {:date, 2027, 6, 7}}
```

### `after_weekday_after_date`

So many days after the first weekday after a date.

* **English** — `3 days after the first Monday after June 2, 2027`.

* **German** — `3 Tage nach dem ersten Montag nach dem 2. Juni 2027`.

* **French** — `3 jours après le premier lundi après le 2 juin 2027`.

* **Spanish** — `3 días después del primer lunes después del 2 de junio de 2027`.

* **Italian** — `3 giorni dopo il primo lunedì dopo il 2 giugno 2027`.

* **Japanese** — `2027年6月2日の後の最初の月曜日の3日後`.

```elixir
{:add, {:date, 2027, 6, 7}, {:quantity, 3, "day"}}
```

### `time_on_weekday_after_date`

A time on the first weekday after a date.

* **English** — `9am on the first Monday after June 2, 2027`; `the first Monday after June 2, 2027 at 9am`.

* **German** — `9 Uhr am ersten Montag nach dem 2. Juni 2027`.

* **French** — `le premier lundi après le 2 juin 2027 à 9 h`.

* **Spanish** — `9:00 el primer lunes después del 2 de junio de 2027`; `el primer lunes después del 2 de junio de 2027 a las 9:00`.

* **Italian** — `9:00 il primo lunedì dopo il 2 giugno 2027`; `il primo lunedì dopo il 2 giugno 2027 alle 9:00`.

* **Japanese** — `2027年6月2日の後の最初の月曜日の午前9時`.

```elixir
{:at, {:date, 2027, 6, 7}, {:time, 9, 0, 0}}
```

### `days_of_every_month`

Several days of every month, said by the first and the last.

* **English** — `every month from the 1st to the 5th`.

* **German** — `jeden Monat vom 1. bis [zum] 5.`.

* **French** — `(tous les mois|chaque mois) du 1er au 5`.

* **Spanish** — `(cada mes|todos los meses) del 1 al 5`.

* **Italian** — `(ogni mese|tutti i mesi) dal 1 al 5`.

* **Japanese** — `毎月1日から5日まで`.

```elixir
{:repeat, {1, "month"}, [days: [1, 2, 3, 4, 5]], []}
```

### `every_weekday_on_day`

Every day that is both a weekday and a day of the month.

* **English** — `every Friday [the] 13th`.

* **German** — `jeden Freitag, den 13.`; `jeder Freitag, der 13.`.

* **French** — `chaque vendredi 13`; `tous les vendredis 13`.

* **Spanish** — `cada viernes 13`; `todos los viernes 13`.

* **Italian** — `ogni venerdì 13`; `tutti i venerdì 13`.

* **Japanese** — `毎月13日の金曜日`.

```elixir
{:repeat, {1, "month"}, [weekdays: [nil: 5], days: [13]], []}
```

### `weekdays_on_day_in_year`

The days of a year that are both.

* **English** — `[every] Friday the 13th in 2027`.

* **German** — `jeden Freitag, den 13. in 2027`.

* **French** — `chaque vendredi 13 en 2027`.

* **Spanish** — `cada viernes 13 en 2027`.

* **Italian** — `ogni venerdì 13 nel 2027`.

* **Japanese** — `2027年の13日の金曜日`.

```elixir
{:repeat, {1, "month"}, [weekdays: [nil: 5], days: [13]],
 [from: ~D[2027-01-01], until: ~D[2027-12-31]]}
```

### `every_other_date`

A date, every second year.

* **English** — `every (other|second) June 5`.

* **German** — `jeden zweiten 5. Juni`.

* **French** — `un 5 juin sur deux`.

* **Spanish** — `cada dos años el 5 de junio`.

* **Italian** — `ogni due anni il 5 giugno`.

* **Japanese** — `隔年6月5日`.

```elixir
{:repeat, {2, "year"}, [days: [5], months: [6]], []}
```

### `every_date_until_year`

A date, every year before another year.

* **English** — `every June 5 until 2030`.

* **German** — `jeden 5. Juni bis 2030`.

* **French** — `chaque 5 juin jusqu'en 2030`.

* **Spanish** — `cada 5 de junio hasta 2030`.

* **Italian** — `ogni 5 giugno fino al 2030`.

* **Japanese** — not said: `2030年まで` takes in the year itself.

```elixir
{:repeat, {1, "year"}, [days: [5], months: [6]], [until: ~D[2029-12-31]]}
```

### `every_weekday_between_dates`

A weekday, from one date to another.

* **English** — `every Monday from June 1 (to|until) December 25, 2027`; `every Monday between June 1 and December 25, 2027`.

* **German** — `jeden Montag vom 1. Juni bis 25. Dezember 2027`; `jeden Montag zwischen 1. Juni und 25. Dezember 2027`.

* **French** — `chaque lundi du 1er juin au 25 décembre 2027`; `chaque lundi entre le 1er juin et le 25 décembre 2027`.

* **Spanish** — `cada lunes del 1 de junio al 25 de diciembre de 2027`; `cada lunes entre el 1 de junio y el 25 de diciembre de 2027`.

* **Italian** — `ogni lunedì dal 1 giugno al 25 dicembre 2027`; `ogni lunedì tra il 1 giugno e il 25 dicembre 2027`.

* **Japanese** — `2027年6月1日から12月25日まで毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2027-06-01], until: ~D[2027-12-25]]}
```

### `every_other_holiday`

A day with a name, every second year.

* **English** — `every (other|second) Christmas`.

* **German** — `jedes zweite Weihnachten`.

* **French** — `un Noël sur deux`.

* **Spanish** — `cada dos años en Navidad`.

* **Italian** — `ogni due anni a Natale`.

* **Japanese** — `隔年クリスマス`.

```elixir
{:repeat, {2, "year"}, [holiday: "Christmas Day"], []}
```

### `every_holiday_until_year`

A day with a name, every year before another year.

* **English** — `every Easter until 2030`.

* **German** — `jedes Ostern bis 2030`.

* **French** — `chaque Pâques jusqu'en 2030`.

* **Spanish** — `cada Pascua hasta 2030`.

* **Italian** — `ogni Pasqua fino al 2030`.

* **Japanese** — not said: `2030年まで` takes in the year itself.

```elixir
{:repeat, {1, "year"}, [holiday: "Easter Sunday"], [until: ~D[2029-12-31]]}
```

### `end_of_every_week`

The last day of every week, which is the day before the week of the reader begins.

* **English** — `[the] (end|last day) of every week`.

* **German** — `Ende jeder Woche`; `der letzte Tag jeder Woche`.

* **French** — `la fin de chaque semaine`; `le dernier jour de chaque semaine`.

* **Spanish** — `el final de cada semana`; `el último día de cada semana`.

* **Italian** — `la fine di ogni settimana`; `l'ultimo giorno di ogni settimana`.

* **Japanese** — `毎週の(最終日|終わり)`.

```elixir
# where language is [:en, :ja]
{:repeat, {1, "week"}, [weekdays: [nil: 6]], []}

# where language is [:de, :fr, :es, :it]
{:repeat, {1, "week"}, [weekdays: [nil: 7]], []}
```

### `start_of_every_week`

The first day of every week, which is that of the week of the reader.

* **English** — `[the] (start|beginning|first day) of every week`.

* **German** — `Anfang jeder Woche`; `der erste Tag jeder Woche`.

* **French** — `le début de chaque semaine`; `le premier jour de chaque semaine`.

* **Spanish** — `el inicio de cada semana`; `el primer día de cada semana`.

* **Italian** — `l'inizio di ogni settimana`; `il primo giorno di ogni settimana`.

* **Japanese** — `毎週の初日`.

```elixir
# where language is [:en, :ja]
{:repeat, {1, "week"}, [weekdays: [nil: 7]], []}

# where language is [:de, :fr, :es, :it]
{:repeat, {1, "week"}, [weekdays: [nil: 1]], []}
```

### `hours_before_every_holiday`

So many hours before a day that comes round, which is a time of the day before it.

* **English** — `(3|three) hours before every Christmas`; `3 hours before Christmas every year`.

* **German** — `3 Stunden vor jedem Weihnachten`.

* **French** — `3 heures avant chaque Noël`.

* **Spanish** — `3 horas antes de cada Navidad`.

* **Italian** — `3 ore prima di ogni Natale`.

* **Japanese** — `毎年クリスマスの3時間前`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day", away: -1], [at: {:time, 21, 0, 0}]}
```

### `half_a_day_before_every_weekday`

Half a day before a weekday of every week, which is noon of the one before it.

* **English** — `(half a day|a half day) before every Monday`.

* **German** — `(einen halben Tag|ein halber Tag) vor jedem Montag`.

* **French** — `une demi-journée avant chaque lundi`.

* **Spanish** — `medio día antes de cada lunes`.

* **Italian** — `mezza giornata prima di ogni lunedì`.

* **Japanese** — `毎週月曜日の半日前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 7]], [at: {:time, 12, 0, 0}]}
```

### `days_and_a_half_before_every_weekday`

So many days and a half before a weekday of every week.

* **English** — `(2.5 days|two and a half days) before every Monday`.

* **German** — `(2,5|zweieinhalb) Tage vor jedem Montag`.

* **French** — `2,5 jours avant chaque lundi`.

* **Spanish** — `2,5 días antes de cada lunes`.

* **Italian** — `2,5 giorni prima di ogni lunedì`.

* **Japanese** — `毎週月曜日の2.5日前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 5]], [at: {:time, 12, 0, 0}]}
```

### `hours_and_a_half_before_every_weekday`

An hour and a half before a weekday of every week.

* **English** — `(1.5 hours|one and a half hours|an hour and a half) before every Monday`.

* **German** — `(1,5|anderthalb|eineinhalb) Stunden vor jedem Montag`.

* **French** — `(1,5 heure|une heure et demie) avant chaque lundi`.

* **Spanish** — `(1,5 horas|una hora y media) antes de cada lunes`.

* **Italian** — `(1,5 ore|un'ora e mezza) prima di ogni lunedì`.

* **Japanese** — `毎週月曜日の(1時間半|1.5時間)前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 7]], [at: {:time, 22, 30, 0}]}
```

### `every_date_and_weekday`

A day of every year and a weekday of every week, each of which comes round.

* **English** — `every June 5 and Monday`; `every June 5 and every Monday`.

* **German** — `jeden 5. Juni und Montag`.

* **French** — `chaque 5 juin et lundi`.

* **Spanish** — `cada 5 de junio y lunes`.

* **Italian** — `ogni 5 giugno e lunedì`.

* **Japanese** — `毎年6月5日と毎週月曜日`.

```elixir
{:repeat, :several,
 [any: [{{1, "year"}, [days: [5], months: [6]]}, {{1, "week"}, [weekdays: [nil: 1]]}]], []}
```

### `every_weekday_and_day_of_month`

A weekday of every week and a day of every month, and not those that are both.

* **English** — `every Monday and the 15th`.

* **German** — `jeden Montag und (jeden|am) 15.`.

* **French** — `chaque lundi et le 15`.

* **Spanish** — `cada lunes y el 15`.

* **Italian** — `ogni lunedì e il 15`.

* **Japanese** — `毎週月曜日と毎月15日`.

```elixir
{:repeat, :several, [any: [{{1, "week"}, [weekdays: [nil: 1]]}, {{1, "month"}, [days: [15]]}]],
 []}
```

### `every_weekday_and_holiday`

A weekday of every week and a day with a name in every year.

* **English** — `every Monday and Christmas`.

* **German** — `jeden Montag und Weihnachten`.

* **French** — `chaque lundi et Noël`.

* **Spanish** — `cada lunes y Navidad`.

* **Italian** — `ogni lunedì e Natale`.

* **Japanese** — `毎週月曜日とクリスマス`.

```elixir
{:repeat, :several,
 [any: [{{1, "week"}, [weekdays: [nil: 1]]}, {{1, "year"}, [holiday: "Christmas Day"]}]], []}
```

### `every_named_day_and_holiday`

A weekday wherever it is on a day of the month, and a day with a name in every year.

* **English** — `every Friday the 13th and Christmas`.

* **German** — `jeden Freitag, den 13. und Weihnachten`.

* **French** — `chaque vendredi 13 et Noël`.

* **Spanish** — `cada viernes 13 y Navidad`.

* **Italian** — `ogni venerdì 13 e Natale`.

* **Japanese** — `毎月13日の金曜日とクリスマス`.

```elixir
{:repeat, :several,
 [
   any: [
     {{1, "month"}, [weekdays: [nil: 5], days: [13]]},
     {{1, "year"}, [holiday: "Christmas Day"]}
   ]
 ], []}
```

### `every_weekday_and_named_day`

A weekday of every week, and another wherever it is on a day of the month.

* **English** — `every Monday and Friday the 13th`; `every Monday and every Friday the 13th`.

* **German** — `jeden Montag und Freitag, den 13.`.

* **French** — `chaque lundi et chaque vendredi 13`.

* **Spanish** — `cada lunes y cada viernes 13`.

* **Italian** — `ogni lunedì e ogni venerdì 13`.

* **Japanese** — `毎週月曜日と毎月13日の金曜日`.

```elixir
{:repeat, :several,
 [any: [{{1, "week"}, [weekdays: [nil: 1]]}, {{1, "month"}, [weekdays: [nil: 5], days: [13]]}]],
 []}
```

### `every_named_day_of_two`

A weekday wherever it is on either of two days of the month.

* **English** — `every Friday the 13th and 20th`.

* **German** — `jeden Freitag, den 13. und 20.`.

* **French** — `chaque vendredi 13 et 20`.

* **Spanish** — `cada viernes 13 y 20`.

* **Italian** — `ogni venerdì 13 e 20`.

* **Japanese** — not said: said as two days, each with its weekday.

```elixir
{:repeat, {1, "month"}, [weekdays: [nil: 5], days: [13, 20]], []}
```

### `every_other_weekday_and_holiday`

A weekday of every other week and a day with a name in every year.

* **English** — `every other Monday and Christmas`.

* **German** — `jeden zweiten Montag und Weihnachten`.

* **French** — `un lundi sur deux et Noël`; `chaque lundi sur deux et Noël`.

* **Spanish** — `cada dos lunes y Navidad`; `un lunes de cada dos y Navidad`.

* **Italian** — `ogni due lunedì e Natale`; `un lunedì su due e Natale`.

* **Japanese** — `隔週月曜日とクリスマス`.

```elixir
{:repeat, :several,
 [any: [{{2, "week"}, [weekdays: [nil: 1]]}, {{1, "year"}, [holiday: "Christmas Day"]}]], []}
```

### `every_day_and_holiday`

Every day there is, one of which has a name.

* **English** — `every day and Christmas`.

* **German** — `jeden Tag und Weihnachten`.

* **French** — `chaque jour et Noël`.

* **Spanish** — `cada día y Navidad`.

* **Italian** — `ogni giorno e Natale`.

* **Japanese** — `毎日とクリスマス`.

```elixir
{:repeat, :several, [any: [{{1, "day"}, []}, {{1, "year"}, [holiday: "Christmas Day"]}]], []}
```

### `every_weekday_and_two_dates`

A weekday of every week and two days of every year.

* **English** — `every Monday, June 5 and July 10`.

* **German** — `jeden Montag, 5. Juni und 10. Juli`.

* **French** — `chaque lundi, 5 juin et 10 juillet`.

* **Spanish** — `cada lunes, 5 de junio y 10 de julio`.

* **Italian** — `ogni lunedì, 5 giugno e 10 luglio`.

* **Japanese** — `毎週月曜日と6月5日と7月10日`.

```elixir
{:repeat, :several,
 [
   any: [
     {{1, "week"}, [weekdays: [nil: 1]]},
     {{1, "year"}, [days: [5], months: [6]]},
     {{1, "year"}, [days: [10], months: [7]]}
   ]
 ], []}
```

### `every_weekday_and_day_of_month_for_weeks`

Days of two kinds, for as long as is said once of both.

* **English** — `every Monday and the 15th for (2|two) weeks`.

* **German** — `jeden Montag und den 15. für 2 Wochen`.

* **French** — `chaque lundi et le 15 pendant 2 semaines`.

* **Spanish** — `cada lunes y el 15 durante 2 semanas`.

* **Italian** — `ogni lunedì e il 15 per 2 settimane`.

* **Japanese** — `毎週月曜日と毎月15日を2週間`.

```elixir
{:repeat, :several, [any: [{{1, "week"}, [weekdays: [nil: 1]]}, {{1, "month"}, [days: [15]]}]],
 [for: {2, "week"}]}
```

### `every_weekday_and_date_until_a_year`

Days of two kinds until a day whose year is that of neither.

* **English** — `every Monday and June 5 until March 1, 2030`.

* **German** — `jeden Montag und am 5. Juni bis 1. März 2030`.

* **French** — `chaque lundi et le 5 juin jusqu'au 1er mars 2030`.

* **Spanish** — `cada lunes y el 5 de junio hasta el 1 de marzo de 2030`.

* **Italian** — `ogni lunedì e il 5 giugno fino al 1 marzo 2030`.

* **Japanese** — `2030年3月1日まで毎週月曜日と6月5日`.

```elixir
{:repeat, :several,
 [any: [{{1, "week"}, [weekdays: [nil: 1]]}, {{1, "year"}, [days: [5], months: [6]]}]],
 [until: ~D[2030-03-01]]}
```

### `every_day_of_month_as_a_number`

A day of every month, which French and Spanish write as a bare number.

* **English** — `every 15th`.

* **German** — `jeden 15.`.

* **French** — `chaque 15`; `tous les 15`; `chaque 15 du mois`.

* **Spanish** — `cada 15`; `todos los 15`; `cada 15 del mes`.

* **Italian** — `ogni 15`; `tutti i 15`; `ogni 15 del mese`.

* **Japanese** — `毎月15日`.

```elixir
{:repeat, {1, "month"}, [days: [15]], []}
```

### `every_day_of_month_as_a_number_at_a_time`

A day of every month at a time.

* **English** — `every 15th at 9am`.

* **German** — `jeden 15. um 9 Uhr`.

* **French** — `chaque 15 à 9h`.

* **Spanish** — `cada 15 a las 9`.

* **Italian** — `ogni 15 alle 9`.

* **Japanese** — `毎月15日の9時`.

```elixir
{:repeat, {1, "month"}, [days: [15]], [at: {:time, 9, 0, 0}]}
```

### `every_number`

A number that says nothing of what it counts, which is refused.

* **English** — `every 15`.

* **German** — not said: refused, as `alle 15`, which is the 15th where a sentence ends with it.

* **French** — `chaque 40`.

* **Spanish** — `cada 40`.

* **Italian** — `ogni 40`.

* **Japanese** — `毎15`.

```elixir
:refused
```

### `every_day_of_two_months`

One day of two months, in every year.

* **English** — `every 5 June and July`.

* **German** — `jeden 5. Juni und Juli`.

* **French** — `chaque 5 juin et juillet`.

* **Spanish** — `cada 5 de junio y julio`.

* **Italian** — `ogni 5 giugno e luglio`.

* **Japanese** — `毎年6月と7月の5日`.

```elixir
{:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [5], months: [7]]]], []}
```

### `every_date_for_days`

So many days from a day of every year on.

* **English** — `every June 5 for (3|three) days`.

* **German** — `jeden 5. Juni drei Tage lang`; `jeden 5. Juni für 3 Tage`.

* **French** — `chaque 5 juin pendant 3 jours`.

* **Spanish** — `cada 5 de junio durante 3 días`.

* **Italian** — `ogni 5 giugno per 3 giorni`.

* **Japanese** — `毎年6月5日(から|に)3日間`.

```elixir
{:repeat, {1, "year"}, [days: [5], months: [6], lasts: {3, "day"}], []}
```

### `every_weekday_for_days`

So many days from a weekday of every week on, where there are fewer than to the next.

* **English** — `every Monday for 3 days`.

* **German** — `jeden Montag für 3 Tage`.

* **French** — `chaque lundi pendant 3 jours`.

* **Spanish** — `cada lunes durante 3 días`.

* **Italian** — `ogni lunedì per 3 giorni`.

* **Japanese** — `毎週月曜日(から|に)3日間`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1], lasts: {3, "day"}], []}
```

### `every_day_of_month_for_a_week`

A week from a day of every month on.

* **English** — `every 15th for a week`.

* **German** — `jeden 15. für eine Woche`.

* **French** — `le 15 de chaque mois pendant une semaine`.

* **Spanish** — `el 15 de cada mes durante una semana`.

* **Italian** — `il 15 di ogni mese per una settimana`.

* **Japanese** — `毎月15日から1週間`.

```elixir
{:repeat, {1, "month"}, [days: [15], lasts: {1, "week"}], []}
```

### `minutes_before_every_weekday`

So many minutes before a weekday of every week, which is a time of the one before it.

* **English** — `(30 minutes|half an hour) before every Monday`.

* **German** — `30 Minuten vor jedem Montag`.

* **French** — `30 minutes avant chaque lundi`.

* **Spanish** — `30 minutos antes de cada lunes`.

* **Italian** — `30 minuti prima di ogni lunedì`.

* **Japanese** — `毎週月曜日の30分前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 7]], [at: {:time, 23, 30, 0}]}
```

### `hours_before_a_time_every_week`

So many hours before a time of every week.

* **English** — `2 hours before every Monday at 9am`.

* **German** — `2 Stunden vor jedem Montag um 9 Uhr`.

* **French** — `2 heures avant chaque lundi à 9h`.

* **Spanish** — `2 horas antes de cada lunes a las 9:00`.

* **Italian** — `2 ore prima di ogni lunedì alle 9:00`.

* **Japanese** — `毎週月曜日午前9時の2時間前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 7, 0, 0}]}
```

### `months_before_every_holiday`

So many months before a day with a name, in every year.

* **English** — `(2|two) months before every Christmas`.

* **German** — `2 Monate vor jedem Weihnachten`.

* **French** — `2 mois avant chaque Noël`.

* **Spanish** — `2 meses antes de cada Navidad`.

* **Italian** — `2 mesi prima di ogni Natale`.

* **Japanese** — `毎年クリスマスの2ヶ月前`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day", away: {-2, "month"}], []}
```

### `months_before_the_end_of_every_month`

So many months before the last day of every month, which ends on the last of a shorter one.

* **English** — `2 months before the end of every month`.

* **German** — `2 Monate vor dem Ende jedes Monats`.

* **French** — `2 mois avant la fin de chaque mois`.

* **Spanish** — `2 meses antes del fin de cada mes`.

* **Italian** — `2 mesi prima della fine di ogni mese`.

* **Japanese** — `毎月末の2ヶ月前`.

```elixir
{:repeat, {1, "month"}, [days: [-1], away: {-2, "month"}], []}
```

### `workdays_before_every_holiday`

So many working days before a day with a name, in every year.

* **English** — `2 (workdays|working days|business days) before every Christmas`.

* **German** — `2 (Werktage|Arbeitstage) vor jedem Weihnachten`.

* **French** — `2 jours (ouvrés|ouvrables) avant chaque Noël`.

* **Spanish** — `2 días (laborables|hábiles) antes de cada Navidad`.

* **Italian** — `2 giorni (lavorativi|feriali) prima di ogni Natale`.

* **Japanese** — `毎年クリスマスの2営業日前`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day", away: {-2, "workday"}], []}
```

### `day_before_every_holiday`

The day before a day with a name, in every year.

* **English** — `the day before every Christmas`; `the day before Christmas every year`.

* **German** — `der Tag vor jedem Weihnachten`.

* **French** — `(la veille de|le jour avant) chaque Noël`.

* **Spanish** — `(la víspera de|el día antes de) cada Navidad`.

* **Italian** — `(la vigilia di|il giorno prima di) ogni Natale`.

* **Japanese** — `毎年クリスマスの前日`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day", away: -1], []}
```

### `day_after_every_holiday`

The day after a day with a name, in every year.

* **English** — `the day after every Easter`.

* **German** — `der Tag nach jedem Ostern`.

* **French** — `le (lendemain de|jour après) chaque Pâques`.

* **Spanish** — `el día después de cada Pascua`.

* **Italian** — `il giorno dopo ogni Pasqua`.

* **Japanese** — `毎年復活祭の翌日`.

```elixir
{:repeat, {1, "year"}, [holiday: "Easter Sunday", away: 1], []}
```

### `days_before_every_weekend`

So many days before every weekend, counted from its first day.

* **English** — `3 days before every weekend`.

* **German** — `3 Tage vor jedem Wochenende`.

* **French** — `3 jours avant chaque week-end`.

* **Spanish** — `3 días antes de cada fin de semana`.

* **Italian** — `3 giorni prima di ogni fine settimana`.

* **Japanese** — `毎週末の3日前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 3]], []}
```

### `days_after_every_weekend`

So many days after every weekend, counted from its last day.

* **English** — `2 days after every weekend`.

* **German** — `2 Tage nach jedem Wochenende`.

* **French** — `2 jours après chaque week-end`.

* **Spanish** — `2 días después de cada fin de semana`.

* **Italian** — `2 giorni dopo ogni fine settimana`.

* **Japanese** — `毎週末の2日後`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 2]], []}
```

### `last_day_of_a_month_every_year`

The last day of a month of every year.

* **English** — `the (last day|end) of every June`.

* **German** — `der letzte Tag jedes Juni`; `Ende jedes Juni`.

* **French** — `le dernier jour de chaque mois de juin`.

* **Spanish** — `el último día de cada junio`.

* **Italian** — `l'ultimo giorno di ogni giugno`.

* **Japanese** — `毎年6月の末日`.

```elixir
{:repeat, {1, "year"}, [days: [-1], months: [6]], []}
```

### `every_date_less_days`

So many days before a date of every year, taken from it.

* **English** — `every June 5 (-|minus) 3 days`.

* **German** — `jeden 5. Juni (-|minus) 3 Tage`.

* **French** — `chaque 5 juin (-|moins) 3 jours`.

* **Spanish** — `cada 5 de junio (-|menos) 3 días`.

* **Italian** — `ogni 5 giugno (-|meno) 3 giorni`.

* **Japanese** — `毎年6月5日 - 3日`.

```elixir
{:repeat, {1, "year"}, [days: [2], months: [6]], []}
```

### `end_of_every_other_quarter`

The last day of every second quarter.

* **English** — `the end of every other quarter`.

* **German** — `Ende jedes zweiten Quartals`.

* **French** — not said: said as every six months.

* **Spanish** — not said: said as every six months.

* **Italian** — not said: said as every six months.

* **Japanese** — not said: said as every six months.

```elixir
{:repeat, {6, "month"}, [days: [-1], months: [3, 6, 9, 12]], []}
```

### `every_two_dates`

Two dates of every year.

* **English** — `every June 5 and July 10`; `every year on June 5 and July 10`.

* **German** — `jeden 5. Juni und 10. Juli`; `jedes Jahr am 5. Juni und 10. Juli`.

* **French** — `chaque 5 juin et 10 juillet`; `chaque année le 5 juin et le 10 juillet`.

* **Spanish** — `cada 5 de junio y 10 de julio`; `cada año el 5 de junio y el 10 de julio`.

* **Italian** — `ogni 5 giugno e 10 luglio`; `ogni anno il 5 giugno e il 10 luglio`.

* **Japanese** — `毎年6月5日と7月10日`.

```elixir
{:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [7]]]], []}
```

### `every_two_days_of_a_month`

Two days of one month of every year.

* **English** — `every June 5 and 10`.

* **German** — `jeden 5. und 10. Juni`.

* **French** — `chaque 5 et 10 juin`.

* **Spanish** — `cada 5 y 10 de junio`.

* **Italian** — `ogni 5 e 10 giugno`.

* **Japanese** — `毎年6月5日と10日`.

```elixir
{:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [6]]]], []}
```

### `every_two_holidays`

Two days with names, in every year.

* **English** — `every Christmas and Easter`.

* **German** — `jedes Weihnachten und Ostern`.

* **French** — `chaque Noël et Pâques`.

* **Spanish** — `cada Navidad y Pascua`.

* **Italian** — `ogni Natale e Pasqua`.

* **Japanese** — `毎年クリスマスと復活祭`.

```elixir
{:repeat, {1, "year"}, [any: [[holiday: "Christmas Day"], [holiday: "Easter Sunday"]]], []}
```

### `every_two_dates_at`

Two dates of every year at a time.

* **English** — `every June 5 and July 10 at 9am`.

* **German** — `jeden 5. Juni und 10. Juli um 9 Uhr`.

* **French** — `chaque 5 juin et 10 juillet à 9h`.

* **Spanish** — `cada 5 de junio y 10 de julio a las 9:00`.

* **Italian** — `ogni 5 giugno e 10 luglio alle 9:00`.

* **Japanese** — `毎年6月5日と7月10日9時`.

```elixir
{:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [7]]]],
 [at: {:time, 9, 0, 0}]}
```

### `every_two_dates_but_a_year`

Two dates of every year but one.

* **English** — `every June 5 and July 10 except 2028`.

* **German** — `jeden 5. Juni und 10. Juli außer 2028`.

* **French** — `chaque 5 juin et 10 juillet sauf 2028`.

* **Spanish** — `cada 5 de junio y 10 de julio excepto 2028`.

* **Italian** — `ogni 5 giugno e 10 luglio tranne il 2028`.

* **Japanese** — `2028年を除く毎年6月5日と7月10日`.

```elixir
{:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [7]]]],
 [except: [year: 2028]]}
```

### `every_stretch_of_days`

The days from one date to another, in every year.

* **English** — `every June 5 (to|through) July 10`; `every year from June 5 to July 10`.

* **German** — `jeden 5. Juni bis 10. Juli`; `jedes Jahr vom 5. Juni bis 10. Juli`.

* **French** — `chaque 5 juin au 10 juillet`; `chaque année du 5 juin au 10 juillet`.

* **Spanish** — `cada 5 de junio al 10 de julio`; `cada año del 5 de junio al 10 de julio`.

* **Italian** — `ogni 5 giugno al 10 luglio`; `ogni anno dal 5 giugno al 10 luglio`.

* **Japanese** — `毎年6月5日から7月10日[まで]`.

```elixir
{:repeat, {1, "year"}, [days: [5], months: [6], through: {:date, :every, 7, 10}], []}
```

### `every_stretch_of_holidays`

The days from one with a name to another, in every year.

* **English** — `every Christmas to New Year's Eve`.

* **German** — `jedes Weihnachten bis Silvester`.

* **French** — `chaque Noël à la Saint-Sylvestre`.

* **Spanish** — `cada Navidad a Nochevieja`.

* **Italian** — `ogni Natale a San Silvestro`.

* **Japanese** — `毎年クリスマスから大晦日まで`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day", through: {:holiday, :every, "New Year’s Eve"}],
 []}
```

### `every_date_before_a_day`

A date of every year before a day of one year.

* **English** — `every June 5 before December 30, 2028`.

* **German** — `jeden 5. Juni vor dem 30. Dezember 2028`.

* **French** — `chaque 5 juin avant le 30 décembre 2028`.

* **Spanish** — `cada 5 de junio antes del 30 de diciembre de 2028`.

* **Italian** — `ogni 5 giugno prima del 30 dicembre 2028`.

* **Japanese** — `2028年12月30日より前の毎年6月5日`.

```elixir
{:repeat, {1, "year"}, [days: [5], months: [6]], [until: ~D[2028-12-29]]}
```

### `but_days_before_a_holiday`

A repeat that leaves out a day counted from another.

* **English** — `every Monday except 3 days before Christmas`.

* **German** — `jeden Montag außer 3 Tage vor Weihnachten`.

* **French** — `tous les lundis sauf 3 jours avant Noël`.

* **Spanish** — `cada lunes excepto 3 días antes de Navidad`.

* **Italian** — `ogni lunedì tranne 3 giorni prima di Natale`.

* **Japanese** — `毎週月曜日クリスマスの3日前を除く`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:away, -3, {:holiday, :every, "Christmas Day"}}]]}
```

### `but_a_holiday_and_the_day_before`

A repeat that leaves out a day with a name and the day before another.

* **English** — `every day except Christmas and the day before Easter`.

* **German** — `jeden Tag außer Weihnachten und dem Tag vor Ostern`.

* **French** — `chaque jour sauf Noël et la veille de Pâques`.

* **Spanish** — `cada día excepto Navidad y la víspera de Pascua`.

* **Italian** — `ogni giorno tranne Natale e la vigilia di Pasqua`.

* **Japanese** — `クリスマスと復活祭の1日前を除く毎日`.

```elixir
{:repeat, {1, "day"}, [],
 [except: [{:holiday, :every, "Christmas Day"}, {:away, -1, {:holiday, :every, "Easter Sunday"}}]]}
```

### `repeat_at_an_event_of_the_sky`

A repeat at the time of the sun, which is another each day.

* **English** — `every Monday at sunset`; `sunset every day`; `every Monday 1 hour before sunset`.

* **German** — `jeden Montag bei Sonnenuntergang`.

* **French** — `chaque lundi au coucher du soleil`.

* **Spanish** — `cada lunes al atardecer`.

* **Italian** — `ogni lunedì al tramonto`.

* **Japanese** — `毎週月曜日の日没`.

```elixir
:refused
```

### `so_often_in_every_month`

How often in every month, which names none of its days.

* **English** — `every month 2 times`.

* **German** — `jeden Monat 2 Mal`.

* **French** — `chaque mois 2 fois`.

* **Spanish** — `cada mes 2 veces`.

* **Italian** — `ogni mese 2 volte`.

* **Japanese** — `毎月2回`.

```elixir
:refused
```

### `middle_of_every_month`

The middle of every month, which is no one day.

* **English** — `the middle of every month`.

* **German** — `Mitte jedes Monats`.

* **French** — `le milieu de chaque mois`.

* **Spanish** — `mediados de cada mes`.

* **Italian** — `metà di ogni mese`.

* **Japanese** — `毎月中旬`.

```elixir
:refused
```

### `every_weekday_at`

A weekday of every week at a time.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `(every|each) {day} at (6pm|18:00)`.

* **German** — `jeden {day} um 18[:00] Uhr`.

* **French** — `chaque {day} à (18h|18:00)`; `tous les {day.many} à 18h`.

* **Spanish** — `cada {day} a las 18:00`; `todos los {day.many} a las 18:00`.

* **Italian** — `ogni {day} alle 18:00`; `{day.many} alle 18:00`.

* **Japanese** — `毎週{day}(18時|18:00)`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], [at: {:time, 18, 0, 0}]}
```

### `every_day_at`

Every day at a time.

* **English** — `every day at (9am|9)`; `daily at 9am`.

* **German** — `(jeden Tag|täglich) um 9[ Uhr]`.

* **French** — `(chaque jour|tous les jours) à 9h`.

* **Spanish** — `(cada día|todos los días) a las 9:00`.

* **Italian** — `(ogni giorno|tutti i giorni) alle 9:00`.

* **Japanese** — `毎日(9時|9:00)`.

```elixir
{:repeat, {1, "day"}, [], [at: {:time, 9, 0, 0}]}
```

### `weekdays_with_their_hours`

The days of a week with their hours, which come round every week.

* **English** — `[open |every ]Monday (to|through) Friday (9 to 5|9am to 5pm)`; `Mon-Fri (9-5|9am-5pm)`; `Mondays to Fridays 9 to 5`.

* **German** — `[jeden ]Montag bis Freitag [von ]9 bis 17 Uhr`; `(Mo-Fr|Mo.-Fr.) 9-17 Uhr`; `montags bis freitags [von ]9 bis 17 Uhr`.

* **French** — `[ouvert ]du lundi au vendredi de 9h à 17h`; `lun-ven 9h-17h`.

* **Spanish** — `[abierto ]de lunes a viernes de 9:00 a 17:00`; `lun-vie 9:00-17:00`.

* **Italian** — `[aperto ]dal lunedì al venerdì dalle 9 alle 17`; `lun-ven 9-17`.

* **Japanese** — `[毎週]月曜日から金曜日まで9時から17時`; `月〜金 9:00〜17:00`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `weekdays_at_a_time`

The days of a week at a time, which come round every week.

* **English** — `(Monday|Mondays) to (Friday|Fridays) at 9am`.

* **German** — `(Montag bis Freitag|montags bis freitags) um 9 Uhr`.

* **French** — `du lundi au vendredi à 9h`.

* **Spanish** — `de lunes a viernes a las 9`.

* **Italian** — `dal lunedì al venerdì alle 9`.

* **Japanese** — `[毎週]月曜日から金曜日まで9時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [at: {:time, 9, 0, 0}]}
```

### `weekdays_before_a_time`

The days of a week from midnight to a time, which come round every week.

* **English** — `Monday to Friday before (noon|12pm)`; `weekdays before noon`.

* **German** — `Montag bis Freitag vor (12 Uhr|Mittag)`.

* **French** — `du lundi au vendredi avant midi`.

* **Spanish** — `de lunes a viernes antes del mediodía`.

* **Italian** — `dal lunedì al venerdì prima di mezzogiorno`.

* **Japanese** — `(平日|月曜日から金曜日)の正午前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [during: {{:time, 0, 0, 0}, {:time, 12, 0, 0}}]}
```

### `until_six_each_week`

A day of every week from its beginning until a time.

* **English** — `every Monday until 6pm`.

* **German** — `jeden Montag bis 18 Uhr`.

* **French** — `chaque lundi jusqu'à 18h`.

* **Spanish** — `cada lunes hasta las 18:00`.

* **Italian** — `ogni lunedì fino alle 18:00`.

* **Japanese** — `毎週月曜日18時まで`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [during: {{:time, 0, 0, 0}, {:time, 18, 0, 0}}]}
```

### `from_nine_each_week`

A day of every week from a time until its end.

* **English** — `every Monday from 9am`; `every Monday after 9am`.

* **German** — `jeden Montag ab 9 Uhr`.

* **French** — `chaque lundi à partir de 9h`.

* **Spanish** — `cada lunes a partir de las 9:00`.

* **Italian** — `ogni lunedì a partire dalle 9:00`.

* **Japanese** — `毎週月曜日9時から`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [during: {{:time, 9, 0, 0}, {:time, 0, 0, 0}}]}
```

### `both_ends_of_a_day`

A day of every week but for the hours between two times.

* **English** — `every Monday before 9am and after 5pm`.

* **German** — `jeden Montag vor 9 Uhr und nach 17 Uhr`.

* **French** — `chaque lundi avant 9h et après 17h`.

* **Spanish** — `cada lunes antes de las 9:00 y después de las 17:00`.

* **Italian** — `ogni lunedì prima delle 9:00 e dopo le 17:00`.

* **Japanese** — `毎週月曜日9時前と17時以降`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [during: [{{:time, 0, 0, 0}, {:time, 9, 0, 0}}, {{:time, 17, 0, 0}, {:time, 0, 0, 0}}]]}
```

### `five_is_after_noon`

A bare hour of a day, which is after noon where hours are said with AM and PM.

* **English** — `every Monday after 5`.

* **German** — not said: a clock of 24 hours has five in the morning.

* **French** — not said: a clock of 24 hours has five in the morning.

* **Spanish** — not said: a clock of 24 hours has five in the morning.

* **Italian** — not said: a clock of 24 hours has five in the morning.

* **Japanese** — not said: a clock of 24 hours has five in the morning.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [during: {{:time, 17, 0, 0}, {:time, 0, 0, 0}}]}
```

### `workdays_with_a_dash`

The hours of every working day as two numbers with a dash.

* **English** — `every (weekday|workday) 9-5`.

* **German** — `jeden Werktag 9-17`.

* **French** — `chaque jour ouvrable 9-17`.

* **Spanish** — `cada día laborable 9-17`.

* **Italian** — `ogni giorno feriale 9-17`.

* **Japanese** — not said: writes the hour, as in 9時から17時.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `hours_and_a_length`

The hours of a day of every week as two numbers, for so many weeks.

* **English** — `every Monday 9 to 5 for 3 weeks`.

* **German** — `jeden Montag [von ]9 bis 17 für 3 Wochen`.

* **French** — `chaque lundi de 9 à 17 pendant 3 semaines`.

* **Spanish** — `cada lunes de 9 a 17 durante 3 semanas`.

* **Italian** — `ogni lunedì dalle 9 alle 17 per 3 settimane`.

* **Japanese** — `毎週月曜日9時から17時3週間`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [for: {3, "week"}, during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `time_before_the_days`

A time that is said before the days it is on.

* **English** — `9am on Mondays`.

* **German** — `9 Uhr montags`.

* **French** — `9h tous les lundis`.

* **Spanish** — `a las 9 los lunes`.

* **Italian** — `alle 9 ogni lunedì`.

* **Japanese** — not said: has the days first.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 9, 0, 0}]}
```

### `every_weekday_before`

A weekday of every week from midnight to a time.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} before 9[am]`.

* **German** — `jeden {day} vor 9 Uhr`.

* **French** — `chaque {day} avant 9h`.

* **Spanish** — `cada {day} antes de las 9[:00]`.

* **Italian** — `ogni {day} prima delle 9[:00]`.

* **Japanese** — `毎週{day}[の]9時(前|以前)`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [during: {{:time, 0, 0, 0}, {:time, 9, 0, 0}}]}
```

### `every_weekday_after`

A weekday of every week from a time to midnight.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} after (5pm|17:00)`.

* **German** — `jeden {day} nach 17 Uhr`.

* **French** — `chaque {day} après 17h`.

* **Spanish** — `cada {day} después de las 17:00`.

* **Italian** — `ogni {day} dopo le 17:00`.

* **Japanese** — `毎週{day}[の]17時(以降|以後)`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [during: {{:time, 17, 0, 0}, {:time, 0, 0, 0}}]}
```

### `every_weekday_during`

A weekday of every week from one time to another.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} from 9am to 5pm`; `every {day} between 9am and 5pm`; `every {day} 9am-5pm`.

* **German** — `jeden {day} [von ]9 bis 17 Uhr`; `jeden {day} zwischen 9 und 17 Uhr`.

* **French** — `chaque {day} de 9h à 17h`; `chaque {day} entre 9h et 17h`.

* **Spanish** — `cada {day} de 9:00 a 17:00`; `cada {day} entre las 9:00 y las 17:00`.

* **Italian** — `ogni {day} dalle 9:00 alle 17:00`; `ogni {day} tra le 9:00 e le 17:00`.

* **Japanese** — `毎週{day}9時から17時[まで]`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `every_weekday_for_hours`

A weekday of every week from a time for a length of time.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} at 9am for (8|eight) hours`.

* **German** — `jeden {day} um 9 Uhr (für 8 Stunden|acht Stunden lang)`.

* **French** — `chaque {day} à 9h pendant 8 heures`.

* **Spanish** — `cada {day} a las 9:00 durante 8 horas`.

* **Italian** — `ogni {day} alle 9:00 per 8 ore`.

* **Japanese** — `毎週{day}9時(から|に)8時間`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `every_weekday_over_midnight`

A weekday of every week from one time to one on the next day.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} from 10pm to 2am`.

* **German** — `jeden {day} von 22 bis 2 Uhr`.

* **French** — `chaque {day} de 22h à 2h`.

* **Spanish** — `cada {day} de 22:00 a 2:00`.

* **Italian** — `ogni {day} dalle 22:00 alle 2:00`.

* **Japanese** — `毎週{day}22時から2時まで`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [during: {{:time, 22, 0, 0}, {:time, 2, 0, 0}}]}
```

### `every_weekday_at_until`

A weekday of every week at a time, until a date.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} at 6pm until December 15, 2028`; `every {day} until December 15, 2028 at 6pm`.

* **German** — `jeden {day} um 18 Uhr bis 15. Dezember 2028`.

* **French** — `chaque {day} à 18h jusqu'au 15 décembre 2028`.

* **Spanish** — `cada {day} a las 18:00 hasta el 15 de diciembre de 2028`.

* **Italian** — `ogni {day} alle 18:00 fino al 15 dicembre 2028`.

* **Japanese** — `2028年12月15日まで毎週{day}18時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [until: ~D[2028-12-15], at: {:time, 18, 0, 0}]}
```

### `so_many_weekdays_at`

So many of a weekday at a time.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} at 9am 3 times`; `every {day} 3 times at 9am`.

* **German** — `jeden {day} um 9 Uhr dreimal`; `jeden {day} dreimal um 9 Uhr`.

* **French** — `chaque {day} à 9h 3 fois`.

* **Spanish** — `cada {day} a las 9:00 3 veces`.

* **Italian** — `ogni {day} alle 9:00 3 volte`.

* **Japanese** — `毎週{day}9時3回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], [times: 3, at: {:time, 9, 0, 0}]}
```

### `every_holiday_at`

A day with a name in every year, at a time.

* **English** — `every Christmas [Day] at 6pm`.

* **German** — `jedes Weihnachten um 18 Uhr`.

* **French** — `chaque Noël à 18h`.

* **Spanish** — `cada Navidad a las 18:00`.

* **Italian** — `ogni Natale alle 18:00`.

* **Japanese** — `毎年クリスマス18時`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day"], [at: {:time, 18, 0, 0}]}
```

### `weekdays_of_two_months`

A weekday of two months of every year.

* `{second}` is a `choice`: `[7, 8]`.

* **English** — where `second` is `7`, `(Mondays|every Monday) in June and July`; where `second` is `8`, `(Mondays|every Monday) in June and August`.

* **German** — where `second` is `7`, `(montags|jeden Montag) im Juni und Juli`; where `second` is `8`, `(montags|jeden Montag) im Juni und August`.

* **French** — where `second` is `7`, `(les lundis|chaque lundi) de juin et juillet`; where `second` is `8`, `(les lundis|chaque lundi) de juin et août`.

* **Spanish** — where `second` is `7`, `(los lunes|cada lunes) de junio y julio`; where `second` is `8`, `(los lunes|cada lunes) de junio y agosto`.

* **Italian** — where `second` is `7`, `(tutti i lunedì|ogni lunedì) di giugno e luglio`; where `second` is `8`, `(tutti i lunedì|ogni lunedì) di giugno e agosto`.

* **Japanese** — where `second` is `7`, `6月と7月の毎週月曜日`; where `second` is `8`, `6月と8月の毎週月曜日`.

```elixir
# where second is 7
{:repeat, {1, "year"}, [weekdays: [nil: 1], months: [6, 7]], []}

# where second is 8
{:repeat, {1, "year"}, [weekdays: [nil: 1], months: [6, 8]], []}
```

### `every_weekday_but_one`

A weekday of every week without a day of the year.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} (except|but not|excluding) [on ]January 4`; `every {day} \(except January 4\)`.

* **German** — `jeden {day} außer [am] 4. Januar`.

* **French** — `chaque {day} sauf le 4 janvier`.

* **Spanish** — `cada {day} (excepto|salvo) el 4 de enero`.

* **Italian** — `ogni {day} (tranne|eccetto) il 4 gennaio`.

* **Japanese** — `1月4日(以外の|を除く)毎週{day}`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], [except: [{:date, :every, 1, 4}]]}
```

### `every_weekday_but_two`

A weekday of every week without two days.

* **English** — `every Monday except January 4 and January 18`.

* **German** — `jeden Montag außer am 4. Januar und 18. Januar`.

* **French** — `chaque lundi sauf le 4 janvier et le 18 janvier`.

* **Spanish** — `cada lunes excepto el 4 de enero y el 18 de enero`.

* **Italian** — `ogni lunedì tranne il 4 gennaio e il 18 gennaio`.

* **Japanese** — `1月4日と1月18日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:date, :every, 1, 4}, {:date, :every, 1, 18}]]}
```

### `every_weekday_but_days_of_a_month`

A weekday of every week without days that say their month once.

* **English** — `every Monday except January 4 and 11`; `every Monday except January 4 and January 11`.

* **German** — `jeden Montag außer am 4. und 11. Januar`.

* **French** — `chaque lundi sauf les 4 et 11 janvier`.

* **Spanish** — `cada lunes excepto el 4 y el 11 de enero`.

* **Italian** — `ogni lunedì tranne il 4 e l'11 gennaio`.

* **Japanese** — `1月4日と11日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:date, :every, 1, 4}, {:date, :every, 1, 11}]]}
```

### `every_date_but_a_year`

A day of every year but one.

* **English** — `every June 5 except [in ]2028`.

* **German** — `jeden 5. Juni außer 2028`.

* **French** — `chaque 5 juin sauf [en ]2028`.

* **Spanish** — `cada 5 de junio excepto [en ]2028`.

* **Italian** — `ogni 5 giugno tranne (il|nel) 2028`.

* **Japanese** — `2028年を除く毎年6月5日`.

```elixir
{:repeat, {1, "year"}, [days: [5], months: [6]], [except: [year: 2028]]}
```

### `every_holiday_but_a_year`

A day with a name in every year but one.

* **English** — `every Christmas except [in ]2028`.

* **German** — `jedes Weihnachten außer 2028`.

* **French** — `chaque Noël sauf [en ]2028`.

* **Spanish** — `cada Navidad excepto [en ]2028`.

* **Italian** — `ogni Natale tranne (il|nel) 2028`.

* **Japanese** — `2028年を除く毎年クリスマス`.

```elixir
{:repeat, {1, "year"}, [holiday: "Christmas Day"], [except: [year: 2028]]}
```

### `every_weekday_but_a_dated_day`

A weekday of every week without a day of one year.

* **English** — `every Monday except January 4, 2027`.

* **German** — `jeden Montag außer am 4. Januar 2027`.

* **French** — `chaque lundi sauf le 4 janvier 2027`.

* **Spanish** — `cada lunes excepto el 4 de enero de 2027`.

* **Italian** — `ogni lunedì tranne il 4 gennaio 2027`.

* **Japanese** — `2027年1月4日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [except: [{:date, 2027, 1, 4}]]}
```

### `every_weekday_but_a_month`

A weekday of every week without a month.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} except [in] January`.

* **German** — `jeden {day} außer im Januar`.

* **French** — `chaque {day} sauf en janvier`.

* **Spanish** — `cada {day} excepto en enero`.

* **Italian** — `ogni {day} tranne a gennaio`.

* **Japanese** — `1月(以外の|を除く)毎週{day}`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], [except: [{:month, :every, 1}]]}
```

### `every_workday_but_a_holiday`

Every working day without a day with a name.

* **English** — `every (weekday|workday) except Christmas`.

* **German** — `jeden Werktag außer Weihnachten`.

* **French** — `chaque jour ouvré sauf Noël`.

* **Spanish** — `cada día laborable excepto Navidad`.

* **Italian** — `ogni giorno lavorativo tranne Natale`.

* **Japanese** — `クリスマス以外の毎営業日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [except: [{:holiday, :every, "Christmas Day"}]]}
```

### `every_day_but_weekday_and_date`

Every day without a weekday and a day of the year.

* **English** — `every day except Sunday and January 1`.

* **German** — `jeden Tag außer Sonntag und 1. Januar`.

* **French** — `tous les jours sauf le dimanche et le 1er janvier`.

* **Spanish** — `todos los días excepto el domingo y el 1 de enero`.

* **Italian** — `tutti i giorni tranne la domenica e il 1 gennaio`.

* **Japanese** — `日曜日と1月1日を除く毎日`.

```elixir
{:repeat, {1, "day"}, [], [except: [{:weekday, 7}, {:date, :every, 1, 1}]]}
```

### `so_many_weekdays_but_one`

So many of a weekday, none of them a day that is left out.

* **English** — `every Monday 3 times except January 4`.

* **German** — `jeden Montag dreimal außer am 4. Januar`.

* **French** — `chaque lundi 3 fois sauf le 4 janvier`.

* **Spanish** — `cada lunes 3 veces excepto el 4 de enero`.

* **Italian** — `ogni lunedì 3 volte tranne il 4 gennaio`.

* **Japanese** — not said: said with the count last.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [times: 3, except: [{:date, :every, 1, 4}]]}
```

### `every_weekday_at_but_one`

A weekday of every week at a time, without a day of the year.

* **English** — `every Monday at 6pm except January 4`; `every Monday except January 4 at 6pm`.

* **German** — `jeden Montag um 18 Uhr außer am 4. Januar`.

* **French** — `chaque lundi à 18h sauf le 4 janvier`.

* **Spanish** — `cada lunes a las 18:00 excepto el 4 de enero`.

* **Italian** — `ogni lunedì alle 18:00 tranne il 4 gennaio`.

* **Japanese** — `1月4日を除く毎週月曜日18時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [at: {:time, 18, 0, 0}, except: [{:date, :every, 1, 4}]]}
```

## Repeat_times

When in a day something comes round, and the days it leaves out.

### `every_weekday_at_two_times`

A weekday of every week at two times, each of which is one of it.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} at (9am and 5pm|9 and 5pm|9am & 5pm)`.

* **German** — `jeden {day} um 9 [Uhr ]und [um ]17 Uhr`.

* **French** — `chaque {day} à 9h et [à ]17h`.

* **Spanish** — `cada {day} a las 9:00 y [a ]las 17:00`.

* **Italian** — `ogni {day} alle 9:00 e [al]le 17:00`.

* **Japanese** — `毎週{day}[の](午前9時と午後5時|9時と17時)`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [at: [{:time, 9, 0, 0}, {:time, 17, 0, 0}]]}
```

### `every_day_at_three_times`

Every day at three times.

* **English** — `every day at (9am, 1pm and 5pm|9, 1 and 5pm)`.

* **German** — `jeden Tag um 9, 13 und 17 Uhr`.

* **French** — `chaque jour à 9h, 13h et 17h`.

* **Spanish** — `cada día a las 9:00, 13:00 y 17:00`.

* **Italian** — `ogni giorno alle 9:00, 13:00 e 17:00`.

* **Japanese** — `毎日9時、13時と17時`.

```elixir
{:repeat, {1, "day"}, [], [at: [{:time, 9, 0, 0}, {:time, 13, 0, 0}, {:time, 17, 0, 0}]]}
```

### `every_weekday_during_two`

A weekday of every week with hours before and after a break.

* **English** — `every Monday from 9am to 12pm and [from ]2pm to 5pm`.

* **German** — `jeden Montag [von ]9 bis 12 und [von ]14 bis 17 Uhr`.

* **French** — `chaque lundi de 9h à 12h et de 14h à 17h`.

* **Spanish** — `cada lunes de 9:00 a 12:00 y de 14:00 a 17:00`.

* **Italian** — `ogni lunedì dalle 9:00 alle 12:00 e dalle 14:00 alle 17:00`.

* **Japanese** — `毎週月曜日9時から12時と14時から17時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [during: [{{:time, 9, 0, 0}, {:time, 12, 0, 0}}, {{:time, 14, 0, 0}, {:time, 17, 0, 0}}]]}
```

### `so_many_weekdays_at_two_times`

So many of a repeat that comes at two times, which counts each.

* **English** — `every Monday at 9am and 5pm 3 times`.

* **German** — `jeden Montag um 9 und 17 Uhr dreimal`.

* **French** — `chaque lundi à 9h et 17h 3 fois`.

* **Spanish** — `cada lunes a las 9:00 y las 17:00 3 veces`.

* **Italian** — `ogni lunedì alle 9:00 e alle 17:00 3 volte`.

* **Japanese** — `毎週月曜日9時と17時3回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [times: 3, at: [{:time, 9, 0, 0}, {:time, 17, 0, 0}]]}
```

### `every_weekday_at_in_a_place`

A weekday of every week at a time on the clock of a place, whose days they are.

* `{day}` is a `weekday`: `[1, 5]`.

* **English** — `every {day} at 6pm [in] Sydney`; `every {day} at 6pm Sydney time`; `every {day} in Sydney at 6pm`.

* **German** — `jeden {day} um 18 Uhr [in] Sydney`.

* **French** — `chaque {day} à 18h [à] Sydney`; `chaque {day} à 18h heure de Sydney`.

* **Spanish** — `cada {day} a las 18:00 [en] Sydney`.

* **Italian** — `ogni {day} alle 18:00 [a] Sydney`.

* **Japanese** — `毎週{day}シドニー時間午後6時`; `シドニーの毎週{day}午後6時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]],
 [at: {:time, 18, 0, 0}, zone: "Australia/Sydney"]}
```

### `every_day_during_in_a_place`

Every day from one time to another on the clock of a place.

* **English** — `every day from 9am to 5pm [in] Honolulu`.

* **German** — `jeden Tag von 9 bis 17 Uhr [in] Honolulu`.

* **French** — `chaque jour de 9h à 17h [à] Honolulu`.

* **Spanish** — `cada día de 9:00 a 17:00 [en] Honolulu`.

* **Italian** — `ogni giorno dalle 9:00 alle 17:00 [a] Honolulu`.

* **Japanese** — `毎日ホノルル時間9時から17時`.

```elixir
{:repeat, {1, "day"}, [],
 [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}, zone: "Pacific/Honolulu"]}
```

### `every_weekday_in_a_part`

A part of a weekday of every week, whose hours are those of the language.

* `{day}` is a `weekday`: `[1, 5]`.

* `{part}` is a `choice`: `[:morning, :evening]`.

* **English** — where `part` is `:morning`, `every {day} morning`, `every {day} in the morning`; where `part` is `:evening`, `every {day} evening`, `{day} evenings`.

* **German** — where `part` is `:morning`, `jeden {day} (morgens|Morgen)`; where `part` is `:evening`, `jeden {day} abends`, `jeden {day}abend`.

* **French** — where `part` is `:morning`, `chaque {day} matin`, `tous les {day.many} matin`; where `part` is `:evening`, `chaque {day} soir`, `tous les {day.many} soir`.

* **Spanish** — where `part` is `:morning`, `cada {day} por la mañana`, `todos los {day.many} por la mañana`; where `part` is `:evening`, not said: Spanish has no evening between `tarde` and `noche`.

* **Italian** — where `part` is `:morning`, `ogni {day} mattina`, `{day.many} mattina`; where `part` is `:evening`, `ogni {day} sera`.

* **Japanese** — where `part` is `:morning`, `毎週{day}[の]朝`; where `part` is `:evening`, `毎週{day}[の]夕方`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], [part: {:hours, {:slot, :part}}]}
```

### `every_weekday_at_night`

The night of a weekday of every week, which ends on the next day.

* **English** — `every Friday (night|at night)`.

* **German** — `jeden Freitag nachts`.

* **French** — `chaque vendredi (nuit|dans la nuit)`.

* **Spanish** — `cada viernes por la noche`.

* **Italian** — `ogni venerdì notte`.

* **Japanese** — `毎週金曜日[の]夜`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 5]], [part: {:hours, :night}]}
```

### `every_afternoon`

The afternoon of every day.

* **English** — `(every|each) afternoon`.

* **German** — `jeden Nachmittag`.

* **French** — `(chaque|tous les) après-midi`.

* **Spanish** — `(cada tarde|todas las tardes)`.

* **Italian** — `(ogni pomeriggio|tutti i pomeriggi)`.

* **Japanese** — not said: `毎昼` is not a word, and `昼` is the middle of the day.

```elixir
{:repeat, {1, "day"}, [], [part: {:hours, :afternoon}]}
```

### `every_evening_at`

An hour of the evening of every day, which is after noon.

* **English** — `every evening at (7|7pm)`; `every night at 7`.

* **German** — `jeden Abend um (7|19) Uhr`.

* **French** — `(chaque soir|tous les soirs) à (7h|19h)`.

* **Spanish** — `(cada noche|todas las noches) a las (7|19:00)`.

* **Italian** — `(ogni sera|tutte le sere) alle (7|19:00)`.

* **Japanese** — `毎晩7時`.

```elixir
{:repeat, {1, "day"}, [], [at: {:time, 19, 0, 0}]}
```

### `every_morning_at`

An hour of the morning of every day, as an hour with no part of the day is.

* **English** — `every morning at (7|7am)`; `daily at 7`.

* **German** — `jeden Morgen um 7[ Uhr]`; `täglich um 7`.

* **French** — `(chaque matin|tous les matins) à 7h`.

* **Spanish** — `cada mañana a las 7[:00]`; `a diario a las 7`.

* **Italian** — `(ogni mattina|tutte le mattine) alle 7[:00]`.

* **Japanese** — `毎朝7時`.

```elixir
{:repeat, {1, "day"}, [], [at: {:time, 7, 0, 0}]}
```

### `every_hour`

A moment every hour, the first of them now.

* **English** — `(every|each) hour`; `hourly`.

* **German** — `jede Stunde`; `stündlich`.

* **French** — `chaque heure`; `toutes les heures`.

* **Spanish** — `cada hora`.

* **Italian** — `ogni ora`.

* **Japanese** — `毎時[間]`; `1時間ごと`.

```elixir
{:repeat, {1, "hour"}, [], []}
```

### `every_so_many_hours`

A moment every so many hours or minutes.

* **English** — `every 2 hours`.

* **German** — `alle 2 Stunden`.

* **French** — `toutes les 2 heures`.

* **Spanish** — `cada 2 horas`.

* **Italian** — `ogni 2 ore`.

* **Japanese** — `2時間(ごと|おき)`.

```elixir
{:repeat, {2, "hour"}, [], []}
```

### `every_half_hour`

A moment every half hour, which is every thirty minutes.

* **English** — `every (half hour|half an hour|30 minutes)`.

* **German** — `jede halbe Stunde`; `alle 30 Minuten`.

* **French** — `toutes les (demi-heures|30 minutes)`.

* **Spanish** — `cada (media hora|30 minutos)`.

* **Italian** — `ogni (mezz'ora|30 minuti)`.

* **Japanese** — `30分(ごと|おき)`.

```elixir
{:repeat, {30, "minute"}, [], []}
```

### `every_so_many_hours_during`

The moments of every so many hours from one time of each day to another.

* **English** — `every 2 hours (from 9am to 5pm|between 9am and 5pm)`.

* **German** — `alle 2 Stunden von 9 bis 17 Uhr`.

* **French** — `toutes les 2 heures de 9h à 17h`.

* **Spanish** — `cada 2 horas de 9:00 a 17:00`.

* **Italian** — `ogni 2 ore dalle 9:00 alle 17:00`.

* **Japanese** — `2時間ごと9時から17時[まで]`.

```elixir
{:repeat, {2, "hour"}, [], [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `every_so_many_hours_in_a_place`

The moments of every so many hours of each day on the clock of a place.

* **English** — `every 2 hours from 9am to 5pm [in] Sydney`.

* **German** — `alle 2 Stunden von 9 bis 17 Uhr [in] Sydney`.

* **French** — `toutes les 2 heures de 9h à 17h [à] Sydney`.

* **Spanish** — `cada 2 horas de 9:00 a 17:00 [en] Sydney`.

* **Italian** — `ogni 2 ore dalle 9:00 alle 17:00 [a] Sydney`.

* **Japanese** — `2時間ごとシドニー時間9時から17時[まで]`.

```elixir
{:repeat, {2, "hour"}, [],
 [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}, zone: "Australia/Sydney"]}
```

### `every_hour_from`

A moment every hour, counted from a time today and still to come.

* **English** — `every hour (from|starting at) 9am`.

* **German** — `jede Stunde ab 9 Uhr`.

* **French** — `toutes les heures à partir de 9h`.

* **Spanish** — `cada hora (desde|a partir de) las 9:00`.

* **Italian** — `ogni ora (dalle|a partire dalle) 9:00`.

* **Japanese** — `1時間ごと9時から`.

```elixir
{:repeat, {1, "hour"}, [], [from: {:time, 9, 0, 0}]}
```

### `every_hour_until`

A moment every hour until a time today, which may be one of them.

* **English** — `every hour until 11:30pm`.

* **German** — `jede Stunde bis 23:30 Uhr`.

* **French** — `toutes les heures jusqu'à 23h30`.

* **Spanish** — `cada hora hasta las 23:30`.

* **Italian** — `ogni ora fino alle 23:30`.

* **Japanese** — `1時間ごと23:30まで`.

```elixir
{:repeat, {1, "hour"}, [], [until: {:time, 23, 30, 0}]}
```

### `so_many_hours_for`

A moment every so many hours for a length of time.

* **English** — `every 2 hours for 3 days`.

* **German** — `alle 2 Stunden für 3 Tage`.

* **French** — `toutes les 2 heures pendant 3 jours`.

* **Spanish** — `cada 2 horas durante 3 días`.

* **Italian** — `ogni 2 ore per 3 giorni`.

* **Japanese** — `2時間ごと3日間`.

```elixir
{:repeat, {2, "hour"}, [], [for: {3, "day"}]}
```

### `so_many_hours_counted`

So many moments, every so many hours.

* **English** — `every 2 hours 4 times`.

* **German** — `alle 2 Stunden 4 Mal`.

* **French** — `toutes les 2 heures 4 fois`.

* **Spanish** — `cada 2 horas 4 veces`.

* **Italian** — `ogni 2 ore 4 volte`.

* **Japanese** — `2時間ごと4回`.

```elixir
{:repeat, {2, "hour"}, [], [times: 4]}
```

### `every_weekday_but_a_place`

A weekday of every week without the first or the last of each month.

* `{place}` is a `choice`: `[1, -1]`.

* **English** — where `place` is `1`, `every Monday except the first[ Monday][ of the month]`; where `place` is `-1`, `every Monday except the last[ Monday][ of the month]`.

* **German** — where `place` is `1`, `jeden Montag außer dem ersten[ Montag][ im Monat]`; where `place` is `-1`, `jeden Montag außer dem letzten[ Montag][ des Monats]`.

* **French** — where `place` is `1`, `chaque lundi sauf le premier[ lundi][ du mois]`; where `place` is `-1`, `chaque lundi sauf le dernier[ lundi][ du mois]`.

* **Spanish** — where `place` is `1`, `cada lunes excepto el (primero|primer lunes)[ del mes]`; where `place` is `-1`, `cada lunes excepto el último[ lunes][ del mes]`.

* **Italian** — where `place` is `1`, `ogni lunedì tranne il primo[ lunedì][ del mese]`; where `place` is `-1`, `ogni lunedì tranne l'ultimo[ lunedì][ del mese]`.

* **Japanese** — where `place` is `1`, `(最初の|第1)月曜日を除く毎週月曜日`; where `place` is `-1`, `最後の月曜日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [except: [{:weekday, {:slot, :place}, 1}]]}
```

### `every_weekday_but_two_places`

A weekday of every week without two places of each month.

* **English** — `every Monday except the first and third[ Monday]`.

* **German** — `jeden Montag außer dem ersten und dritten[ Montag]`.

* **French** — `chaque lundi sauf le premier et le troisième`.

* **Spanish** — `cada lunes excepto el primero y el tercero`.

* **Italian** — `ogni lunedì tranne il primo e il terzo`.

* **Japanese** — `第1月曜日と第3月曜日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [except: [{:weekday, 1, 1}, {:weekday, 3, 1}]]}
```

### `every_weekday_but_the_first_two`

A weekday of every week without the first two of each month.

* **English** — `every Monday except the first (two|2)`.

* **German** — `jeden Montag außer den ersten zwei`.

* **French** — `chaque lundi sauf les deux premiers`.

* **Spanish** — `cada lunes excepto los dos primeros`.

* **Italian** — `ogni lunedì tranne i primi due`.

* **Japanese** — `最初の2回を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [except: [{:weekday, 1, 1}, {:weekday, 2, 1}]]}
```

### `bounded_weekday_but_a_place`

A weekday until a date without the first or the last of them all.

* `{place}` is a `choice`: `[1, -1]`.

* **English** — where `place` is `1`, `every Monday until December 15, 2028 except the first`; where `place` is `-1`, `every Monday until December 15, 2028 except the last`.

* **German** — where `place` is `1`, `jeden Montag bis 15. Dezember 2028 außer dem ersten`; where `place` is `-1`, `jeden Montag bis 15. Dezember 2028 außer dem letzten`.

* **French** — where `place` is `1`, `chaque lundi jusqu'au 15 décembre 2028 sauf le premier`; where `place` is `-1`, `chaque lundi jusqu'au 15 décembre 2028 sauf le dernier`.

* **Spanish** — where `place` is `1`, `cada lunes hasta el 15 de diciembre de 2028 excepto el primero`; where `place` is `-1`, `cada lunes hasta el 15 de diciembre de 2028 excepto el último`.

* **Italian** — where `place` is `1`, `ogni lunedì fino al 15 dicembre 2028 tranne il primo`; where `place` is `-1`, `ogni lunedì fino al 15 dicembre 2028 tranne l'ultimo`.

* **Japanese** — not said: said with the weekday, as in the rule every_weekday_but_a_place.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [until: ~D[2028-12-15], except: [{:place, {:slot, :place}, :all}]]}
```

### `every_weekday_but_a_day_of_the_month`

A weekday of every week without a day of every month.

* **English** — `every Friday except the 13th`.

* **German** — `jeden Freitag außer (am|dem) 13.`.

* **French** — `chaque vendredi sauf le 13`.

* **Spanish** — `cada viernes excepto el 13`.

* **Italian** — `ogni venerdì tranne il 13`.

* **Japanese** — `13日を除く毎週金曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 5]], [except: [{:date, :every, :every, 13}]]}
```

### `every_day_but_the_last`

Every day but the last of each month.

* **English** — `every day except the last day of the month`.

* **German** — `jeden Tag außer dem letzten Tag des Monats`.

* **French** — `chaque jour sauf le dernier jour du mois`.

* **Spanish** — `cada día excepto el último día del mes`.

* **Italian** — `ogni giorno tranne l'ultimo giorno del mese`.

* **Japanese** — `最終日を除く毎日`.

```elixir
{:repeat, {1, "day"}, [], [except: [{:date, :every, :every, -1}]]}
```

### `every_weekday_but_a_range`

A weekday of every week without the days from one of the year to another.

* **English** — `every Monday except [from ]June 7 to June 21`; `every Monday except June 7 to 21`; `every Monday except between June 7 and June 21`.

* **German** — `jeden Montag außer vom 7. bis [zum ]21. Juni`; `jeden Montag außer 7. bis 21. Juni`.

* **French** — `chaque lundi sauf du 7 au 21 juin`.

* **Spanish** — `cada lunes excepto del 7 al 21 de junio`.

* **Italian** — `ogni lunedì tranne dal 7 al 21 giugno`.

* **Japanese** — `6月7日から[6月]21日[まで]を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:through, {:date, :every, 6, 7}, {:date, :every, 6, 21}}]]}
```

### `every_weekday_but_over_new_year`

A weekday of every week without the days from one year into the next.

* **English** — `every Monday except December 20 to January 5`.

* **German** — `jeden Montag außer vom 20. Dezember bis 5. Januar`.

* **French** — `chaque lundi sauf du 20 décembre au 5 janvier`.

* **Spanish** — `cada lunes excepto del 20 de diciembre al 5 de enero`.

* **Italian** — `ogni lunedì tranne dal 20 dicembre al 5 gennaio`.

* **Japanese** — `12月20日から1月5日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:through, {:date, :every, 12, 20}, {:date, :every, 1, 5}}]]}
```

### `every_weekday_but_months`

A weekday of every week without the months from one to another.

* **English** — `every Monday except [from ]June to August`.

* **German** — `jeden Montag außer [von ]Juni bis August`.

* **French** — `chaque lundi sauf de juin à août`.

* **Spanish** — `cada lunes excepto de junio a agosto`.

* **Italian** — `ogni lunedì tranne da giugno ad agosto`.

* **Japanese** — `6月から8月を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:through, {:month, :every, 6}, {:month, :every, 8}}]]}
```

### `every_weekday_but_a_dated_range`

A weekday of every week without the days of one year from one to another.

* **English** — `every Monday except June 7 to June 21, 2027`.

* **German** — `jeden Montag außer vom 7. Juni bis 21. Juni 2027`.

* **French** — `chaque lundi sauf du 7 juin au 21 juin 2027`.

* **Spanish** — `cada lunes excepto del 7 de junio al 21 de junio de 2027`.

* **Italian** — `ogni lunedì tranne dal 7 giugno al 21 giugno 2027`.

* **Japanese** — `2027年6月7日から2027年6月21日を除く毎週月曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [except: [{:through, {:date, 2027, 6, 7}, {:date, 2027, 6, 21}}]]}
```

### `so_many_weekdays_after_a_day_left_out`

So many of a weekday, the count after the day that is left out.

* **English** — `every Monday except June 7 [and ]3 times`.

* **German** — `jeden Montag außer am 7. Juni [und ]3 Mal`.

* **French** — `chaque lundi sauf le 7 juin [et ]3 fois`.

* **Spanish** — `cada lunes excepto el 7 de junio [y ]3 veces`.

* **Italian** — `ogni lunedì tranne il 7 giugno [e ]3 volte`.

* **Japanese** — `6月7日を除く毎週月曜日3回`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [times: 3, except: [{:date, :every, 6, 7}]]}
```

### `every_year_but_one`

This day of every year but one.

* **English** — `every year except [in ]2028`.

* **German** — `jedes Jahr außer 2028`.

* **French** — `chaque année sauf [en ]2028`; `tous les ans sauf [en ]2028`.

* **Spanish** — `cada año excepto [en ]2028`.

* **Italian** — `ogni anno tranne (il|nel) 2028`.

* **Japanese** — `2028年を除く毎年`.

```elixir
{:repeat, {1, "year"}, [], [except: [year: 2028]]}
```

### `every_date_but_years`

A day of every year without the years from one to another.

* **English** — `every June 5 except [from ]2028 to 2030`.

* **German** — `jeden 5. Juni außer [von ]2028 bis 2030`.

* **French** — `chaque 5 juin sauf de 2028 à 2030`.

* **Spanish** — `cada 5 de junio excepto de 2028 a 2030`.

* **Italian** — `ogni 5 giugno tranne dal 2028 al 2030`.

* **Japanese** — `2028年から2030年を除く毎年6月5日`.

```elixir
{:repeat, {1, "year"}, [days: [5], months: [6]],
 [except: [{:through, {:year, 2028}, {:year, 2030}}]]}
```

## Repeat_ends

Meetings and working weeks that come round, and where they begin or end, said first or last.

### `workweek_until`

The days from one weekday to another in every week, until a date.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `Monday to Friday until {date.main}`.

* **German** — `[von ]Montag bis Freitag bis [zum ]{date.main}`.

* **French** — `du lundi au vendredi jusqu'au {date.main}`.

* **Spanish** — `de lunes a viernes hasta el {date.main}`.

* **Italian** — `dal lunedì al venerdì fino {date.al}`.

* **Japanese** — `{date.main}まで月曜日から金曜日`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [until: ~D[2028-12-15]]}
```

### `workweek_with_hours_until`

The hours of the days from one weekday to another in every week, until a date.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `until {date.main}, Monday to Friday 9 to 5`.

* **German** — `bis [zum ]{date.main}, Montag bis Freitag [von ]9 bis 17 Uhr`.

* **French** — `jusqu'au {date.main}, du lundi au vendredi de 9h à 17h`.

* **Spanish** — `hasta el {date.main}, de lunes a viernes de 9:00 a 17:00`.

* **Italian** — `fino {date.al}, dal lunedì al venerdì dalle 9 alle 17`.

* **Japanese** — `{date.main}まで月曜日から金曜日9時から17時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [until: ~D[2028-12-15], during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
```

### `closed_until`

A weekday of every week that something is closed on, until a date said first.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `until {date.main}, closed Mondays`.

* **German** — `bis [zum ]{date.main}, montags geschlossen`.

* **French** — `jusqu'au {date.main}, fermé le lundi`.

* **Spanish** — `hasta el {date.main}, cerrado los lunes`.

* **Italian** — `fino {date.al}, chiuso il lunedì`.

* **Japanese** — `{date.main}まで月曜定休`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [until: ~D[2028-12-15]]}
```

### `closed_from`

A weekday of every week that something is closed on, from a date said first.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `from {date.main}, closed Mondays`.

* **German** — `ab [dem ]{date.main}, montags geschlossen`.

* **French** — `à partir du {date.main}, fermé le lundi`.

* **Spanish** — `(desde el|a partir del) {date.main}, cerrado los lunes`.

* **Italian** — `{date.dal}, chiuso il lunedì`.

* **Japanese** — `{date.main}から月曜定休`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [from: ~D[2028-12-15]]}
```

### `weekly_meeting`

A weekday of every week that a meeting is on.

* `{day}` is a `weekday`: `[1, 4]`.

* **English** — `weekly meeting on {day}`.

* **German** — `wöchentliche Besprechung am {day}`.

* **French** — `réunion hebdomadaire le {day}`.

* **Spanish** — `reunión semanal el {day}`.

* **Italian** — `riunione settimanale il {day}`.

* **Japanese** — `毎週{day}の会議`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], []}
```

### `weekly_meeting_at_a_time`

A time of a weekday of every week that a meeting is at.

* `{day}` is a `weekday`: `[1, 4]`.

* **English** — `weekly meeting on {day} at 9am`.

* **German** — `wöchentliche Besprechung am {day} um 9 Uhr`.

* **French** — `réunion hebdomadaire le {day} à 9h`.

* **Spanish** — `reunión semanal el {day} a las 9:00`.

* **Italian** — `riunione settimanale il {day} alle 9`.

* **Japanese** — `毎週{day}9時の会議`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: {:slot, :day}]], [at: {:time, 9, 0, 0}]}
```

### `monthly_meeting_until`

The last of a weekday in every month that a meeting is on, until a date.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `monthly meeting on the last Friday until {date.main}`.

* **German** — `monatliches Treffen am letzten Freitag bis [zum ]{date.main}`.

* **French** — `réunion mensuelle le dernier vendredi jusqu'au {date.main}`.

* **Spanish** — `reunión mensual el último viernes hasta el {date.main}`.

* **Italian** — `riunione mensile l'ultimo venerdì fino {date.al}`.

* **Japanese** — `{date.main}まで毎月最終金曜日の会議`.

```elixir
{:repeat, {1, "month"}, [weekdays: [{-1, 5}]], [until: ~D[2028-12-15]]}
```

### `two_days_of_every_month_at`

A time on two days of every month.

* **English** — `every month on the 5th and [the ]10th at 9am`.

* **German** — `jeden Monat am 5. und [am ]10. um 9 Uhr`.

* **French** — `chaque mois le 5 et le 10 à 9h`.

* **Spanish** — `cada mes el 5 y el 10 a las 9:00`.

* **Italian** — `ogni mese il 5 e il 10 alle 9`.

* **Japanese** — `毎月5日と10日の9時`.

```elixir
{:repeat, {1, "month"}, [days: [5, 10]], [at: {:time, 9, 0, 0}]}
```

### `days_of_every_month_at`

A time on each of the days from one to another in every month.

* **English** — `every month from the 5th to the 10th at 9am`.

* **German** — `jeden Monat vom 5. bis [zum ]10. um 9 Uhr`.

* **French** — `chaque mois du 5 au 10 à 9h`.

* **Spanish** — `cada mes del 5 al 10 a las 9:00`.

* **Italian** — `ogni mese dal 5 al 10 alle 9`.

* **Japanese** — `毎月5日から10日まで9時`.

```elixir
{:repeat, {1, "month"}, [days: [5, 6, 7, 8, 9, 10]], [at: {:time, 9, 0, 0}]}
```

### `last_working_day_so_many_times`

The last working day of so many months.

* **English** — `last working day of the month 3 times`.

* **German** — `letzter Arbeitstag des Monats 3 Mal`.

* **French** — `dernier jour ouvré du mois 3 fois`.

* **Spanish** — `último día laborable del mes 3 veces`.

* **Italian** — `ultimo giorno lavorativo del mese 3 volte`.

* **Japanese** — `月の最終営業日を3回`.

```elixir
{:repeat, {1, "month"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5], position: [-1]],
 [times: 3]}
```

### `evening_hours_until`

The hours of every evening until a date.

* `{date}` is a `date`: `[{2028, 12, 15}]`.

* **English** — `every evening 7-9 until {date.main}`.

* **German** — `jeden Abend 19-21 Uhr bis [zum ]{date.main}`.

* **French** — `tous les soirs de 19h à 21h jusqu'au {date.main}`.

* **Spanish** — `cada noche de 19:00 a 21:00 hasta el {date.main}`.

* **Italian** — `ogni sera dalle 19 alle 21 fino {date.al}`.

* **Japanese** — `{date.main}まで毎晩19時から21時`.

```elixir
{:repeat, {1, "day"}, [], [until: ~D[2028-12-15], during: {{:time, 19, 0, 0}, {:time, 21, 0, 0}}]}
```

## Moments

A time on a day beside another, and the hours from one.

### `two_times_on_a_day`

Two times on one day, each of which is answered.

* **English** — `tomorrow at 9am and [at ]5pm`.

* **German** — `morgen um 9 Uhr und [um ]17 Uhr`.

* **French** — `demain à 9h et [à ]17h`.

* **Spanish** — `mañana a las 9:00 y a las 17:00`.

* **Italian** — `domani alle 9:00 e alle 17:00`.

* **Japanese** — `明日[の]9時と17時`.

```elixir
{:together, {:at, {:relative, :day, 1}, {:time, 9, 0, 0}},
 {:at, {:relative, :day, 1}, {:time, 17, 0, 0}}}
```

### `two_moments`

Two times, each on a day of its own.

* **English** — `Monday at 9am and Friday at 5pm`.

* **German** — `Montag um 9 Uhr und Freitag um 17 Uhr`.

* **French** — `lundi à 9h et vendredi à 17h`.

* **Spanish** — `lunes a las 9:00 y viernes a las 17:00`.

* **Italian** — `lunedì alle 9:00 e venerdì alle 17:00`.

* **Japanese** — `月曜日の9時と金曜日の17時`.

```elixir
{:together, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}},
 {:at, {:weekday, :coming, 5}, {:time, 17, 0, 0}}}
```

### `hours_until_two_times`

How many hours until each of two times on one day.

* **English** — `hours until tomorrow at 9am and 5pm`.

* **German** — `Stunden bis morgen um 9 Uhr und 17 Uhr`.

* **French** — `heures jusqu'à demain à 9h et 17h`.

* **Spanish** — `horas hasta mañana a las 9:00 y a las 17:00`.

* **Italian** — `ore fino a domani alle 9:00 e alle 17:00`.

* **Japanese** — `明日の9時と17時まで何時間`.

```elixir
{:together, {:until, "hour", {:at, {:relative, :day, 1}, {:time, 9, 0, 0}}},
 {:until, "hour", {:at, {:relative, :day, 1}, {:time, 17, 0, 0}}}}
```

### `hours_from_a_moment`

The hours from a time on a day, answered with both ends.

* **English** — `Monday at 9am for 2 hours`.

* **German** — `Montag um 9 Uhr für 2 Stunden`.

* **French** — `lundi à 9h pendant 2 heures`.

* **Spanish** — `lunes a las 9:00 durante 2 horas`.

* **Italian** — `lunedì alle 9:00 per 2 ore`.

* **Japanese** — `月曜日の9時から2時間`.

```elixir
{:lasting, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}}, {:quantity, 2, "hour"}}
```

### `hours_from_a_time`

The hours or minutes from a time today, answered with both ends.

* **English** — `[meeting at |from ]2pm for 90 minutes`.

* **German** — `[Besprechung um |ab ]14 Uhr für 90 Minuten`.

* **French** — `[réunion à |à |à partir de ]14h pendant 90 minutes`.

* **Spanish** — `(reunión a|a|desde) las 14:00 durante 90 minutos`.

* **Italian** — `[riunione ](alle|dalle) 14 per 90 minuti`.

* **Japanese** — `[会議 ]14時から90分[間]`.

```elixir
{:lasting, {:at, {:relative, :day, 0}, {:time, 14, 0, 0}}, {:quantity, 90, "minute"}}
```

### `moment_to_moment`

How long it is from a time on one day to a time on another.

* **English** — `[from ]Monday at 9am to Friday at 5pm`; `from Monday at 9am until Friday at 5pm`.

* **German** — `[von ]Montag um 9 Uhr bis Freitag um 17 Uhr`.

* **French** — `de lundi à 9h (à|jusqu'à) vendredi à 17h`.

* **Spanish** — `de lunes a las 9:00 a viernes a las 17:00`; `desde lunes a las 9:00 hasta viernes a las 17:00`.

* **Italian** — `da lunedì alle 9:00 a venerdì alle 17:00`; `da lunedì alle 9:00 fino a venerdì alle 17:00`.

* **Japanese** — `月曜日の9時から金曜日の17時まで`.

```elixir
{:span, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}},
 {:at, {:weekday, :coming, 5}, {:time, 17, 0, 0}}}
```

### `day_until_a_time`

The time on a day that something goes on until.

* **English** — `tomorrow until 5pm`.

* **German** — `morgen bis 17 Uhr`.

* **French** — `demain jusqu'à 17h`.

* **Spanish** — `mañana hasta las 17:00`.

* **Italian** — `domani fino alle 17:00`.

* **Japanese** — `明日の17時まで`.

```elixir
{:at, {:relative, :day, 1}, {:time, 17, 0, 0}}
```

### `hours_of_a_day_at_a_rate`

What the hours from one time of a day to another come to.

* **English** — `Monday 9am to 5pm at €20/hour`; `€20/hour Monday 9am to 5pm`.

* **German** — `Montag von 9 bis 17 Uhr zu 20 €/Stunde`.

* **French** — `lundi de 9h à 17h à 20 €/heure`.

* **Spanish** — `lunes de 9:00 a 17:00 a 20 €/hora`.

* **Italian** — `lunedì dalle 9:00 alle 17:00 a 20 €/ora`.

* **Japanese** — `月曜日の9時から17時まで時給20ユーロ`.

```elixir
{:at_price, {:span, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}}, {:time, 17, 0, 0}},
 {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `hours_from_a_moment_at_a_rate`

What a length from a time comes to.

* **English** — `Monday at 9am for 8 hours at €20/hour`.

* **German** — `Montag um 9 Uhr für 8 Stunden zu 20 €/Stunde`.

* **French** — `lundi à 9h pendant 8 heures à 20 €/heure`.

* **Spanish** — `lunes a las 9:00 durante 8 horas a 20 €/hora`.

* **Italian** — `lunedì alle 9:00 per 8 ore a 20 €/ora`.

* **Japanese** — not said: the wage comes first, as a product, `時給20ユーロで8時間`.

```elixir
{:at_price, {:quantity, 8, "hour"}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `times_in_two_places`

A time on the clock of each of two places.

* **English** — `9am in Berlin and 5pm in Tokyo`.

* **German** — `9 Uhr in Berlin und 17 Uhr in Tokio`.

* **French** — `9h à Berlin et 17h à Tokyo`.

* **Spanish** — `las 9:00 en Berlín y las 17:00 en Tokio`.

* **Italian** — `le 9:00 a Berlino e le 17:00 a Tokyo`.

* **Japanese** — `ベルリンの9時と東京の17時`.

```elixir
{:together, {:in_zone, {:time, 9, 0, 0}, "Europe/Berlin"},
 {:in_zone, {:time, 17, 0, 0}, "Asia/Tokyo"}}
```

### `one_time_in_two_places`

One time on the clock of each of two places.

* **English** — `9am in Berlin and [in ]Tokyo`.

* **German** — `9 Uhr in Berlin und [in ]Tokio`.

* **French** — `9h à Berlin et [à ]Tokyo`.

* **Spanish** — `las 9:00 en Berlín y [en ]Tokio`.

* **Italian** — `le 9:00 a Berlino e [a ]Tokyo`.

* **Japanese** — `ベルリンと東京の9時`.

```elixir
{:together, {:in_zone, {:time, 9, 0, 0}, "Europe/Berlin"},
 {:in_zone, {:time, 9, 0, 0}, "Asia/Tokyo"}}
```

### `now_in_two_places`

What time it is in each of two places.

* **English** — `time in Berlin and Tokyo`; `what time is it in Berlin and Tokyo`.

* **German** — `Uhrzeit in Berlin und Tokio`; `Wie spät ist es in Berlin und Tokio`.

* **French** — `quelle heure est-il à Berlin et [à ]Tokyo`.

* **Spanish** — `hora en Berlín y Tokio`.

* **Italian** — `ora a Berlino e Tokyo`; `che ore sono a Berlino e Tokyo`.

* **Japanese** — `ベルリンと東京は今何時`.

```elixir
{:together, {:convert, :now, {:zone, "Europe/Berlin"}}, {:convert, :now, {:zone, "Asia/Tokyo"}}}
```

### `length_to_a_place`

How long the way to a place takes, which is a length and no time there.

* **English** — `flight of 9 hours to Tokyo`; `9 hour flight to Tokyo`.

* **German** — `Flug von 9 Stunden nach Tokio`.

* **French** — `trajet de 9 heures à Tokyo`.

* **Spanish** — `vuelo de 9 horas a Tokio`.

* **Italian** — `volo di 9 ore per Tokyo`.

* **Japanese** — `東京まで9時間`.

```elixir
{:quantity, 9, "hour"}
```

### `hours_before_every_weekday_at`

A length before a time on a day that comes round.

* **English** — `3 hours before every Monday at noon`.

* **German** — `3 Stunden vor jedem Montag um 12 Uhr mittags`.

* **French** — `3 heures avant chaque lundi à midi`.

* **Spanish** — `3 horas antes de cada lunes al mediodía`.

* **Italian** — `3 ore prima di ogni lunedì a mezzogiorno`.

* **Japanese** — `毎週月曜日の正午の3時間前`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 9, 0, 0}]}
```

### `every_other_weekday_at`

A weekday of every other week at a time.

* **English** — `every other Wednesday at 9am`.

* **German** — `jeden zweiten Mittwoch um 9 Uhr`.

* **French** — `un mercredi sur deux à 9h`.

* **Spanish** — `un miércoles de cada dos a las 9:00`.

* **Italian** — `un mercoledì su due alle 9:00`.

* **Japanese** — `隔週水曜日の9時`.

```elixir
{:repeat, {2, "week"}, [weekdays: [nil: 3]], [at: {:time, 9, 0, 0}]}
```

### `every_weekday_in_two_places`

A day that comes round with a time in each of two places.

* **English** — `every Monday at 9am in Berlin and 5pm in Tokyo`.

* **German** — `jeden Montag um 9 Uhr in Berlin und [um ]17 Uhr in Tokio`.

* **French** — `chaque lundi à 9h à Berlin et [à ]17h à Tokyo`.

* **Spanish** — `cada lunes a las 9:00 en Berlín y a las 17:00 en Tokio`.

* **Italian** — `ogni lunedì alle 9:00 a Berlino e alle 17:00 a Tokyo`.

* **Japanese** — `毎週月曜日のベルリンの9時と東京の17時`.

```elixir
{:together,
 {:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 9, 0, 0}, zone: "Europe/Berlin"]},
 {:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 17, 0, 0}, zone: "Asia/Tokyo"]}}
```

## Parts_of_day

A part of one day, an hour in it, and what is counted from it.

### `weekday_in_a_part`

A part of the next weekday of a name, which names no hour.

* `{day}` is a `weekday`: `[1, 5]`.

* `{part}` is a `choice`: `[:morning, :afternoon, :evening]`.

* **English** — where `part` is `:morning`, `[on ]{day} morning`, `{day} in the morning`; where `part` is `:afternoon`, `{day} afternoon`; where `part` is `:evening`, `{day} evening`, `{day} in the evening`.

* **German** — where `part` is `:morning`, `[am ]{day}morgen`, `{day} Morgen`; where `part` is `:afternoon`, `{day}nachmittag`; where `part` is `:evening`, `[am ]{day}abend`, `{day} (Abend|abend)`.

* **French** — where `part` is `:morning`, `{day} matin`; where `part` is `:afternoon`, `{day} après-midi`; where `part` is `:evening`, `{day} soir`, `{day} au soir`.

* **Spanish** — where `part` is `:morning`, `[el ]{day} por la mañana`; where `part` is `:afternoon`, `[el ]{day} por la tarde`; where `part` is `:evening`, not said: Spanish has no evening between `tarde` and `noche`.

* **Italian** — where `part` is `:morning`, `{day} mattina`; where `part` is `:afternoon`, `{day} pomeriggio`; where `part` is `:evening`, `{day} sera`.

* **Japanese** — where `part` is `:morning`, `{day}[の]朝`; where `part` is `:afternoon`, `{day}[の]午後`; where `part` is `:evening`, `{day}[の]夕方`.

```elixir
{:day_part, {:hours, {:slot, :part}}, {:weekday, :coming, {:slot, :day}}}
```

### `weekday_night`

The night of a weekday, which ends on the next day.

* **English** — `Friday night`; `Friday at night`.

* **German** — `Freitagnacht`; `Freitag Nacht`.

* **French** — `vendredi (nuit|dans la nuit)`.

* **Spanish** — `[el ]viernes por la noche`.

* **Italian** — `venerdì notte`.

* **Japanese** — `金曜日[の]夜`.

```elixir
{:day_part, {:hours, :night}, {:weekday, :coming, 5}}
```

### `near_day_in_a_part`

A part of a day named from today.

* `{day}` is a `choice`: `[-1, 0, 1]`.

* `{part}` is a `choice`: `[:morning, :night]`.

* **English** — where `day` is `-1` and `part` is `:morning`, `yesterday morning`; where `day` is `-1` and `part` is `:night`, `last night`, `yesterday night`; where `day` is `0` and `part` is `:morning`, `this morning`; where `day` is `0` and `part` is `:night`, `tonight`; where `day` is `1` and `part` is `:morning`, `tomorrow morning`, `tomorrow in the morning`; where `day` is `1` and `part` is `:night`, `tomorrow night`.

* **German** — where `day` is `-1` and `part` is `:morning`, `gestern (Morgen|früh)`; where `day` is `-1` and `part` is `:night`, `letzte Nacht`, `gestern Nacht`; where `day` is `0` and `part` is `:morning`, `heute (Morgen|früh)`, `diesen Morgen`; where `day` is `0` and `part` is `:night`, `heute Nacht`, `diese Nacht`; where `day` is `1` and `part` is `:morning`, `morgen früh`; where `day` is `1` and `part` is `:night`, `morgen Nacht`.

* **French** — where `day` is `-1` and `part` is `:morning`, `hier matin`; where `day` is `-1` and `part` is `:night`, `[la ]nuit dernière`; where `day` is `0` and `part` is `:morning`, `ce matin`; where `day` is `0` and `part` is `:night`, `cette nuit`; where `day` is `1` and `part` is `:morning`, `demain matin`; where `day` is `1` and `part` is `:night`, `demain dans la nuit`.

* **Spanish** — where `day` is `-1` and `part` is `:morning`, `ayer por la mañana`; where `day` is `-1` and `part` is `:night`, `anoche`, `ayer por la noche`; where `day` is `0` and `part` is `:morning`, `esta mañana`, `hoy por la mañana`; where `day` is `0` and `part` is `:night`, `esta noche`; where `day` is `1` and `part` is `:morning`, `mañana por la mañana`; where `day` is `1` and `part` is `:night`, `mañana por la noche`.

* **Italian** — where `day` is `-1` and `part` is `:morning`, `ieri mattina`; where `day` is `-1` and `part` is `:night`, `ieri notte`, `la notte scorsa`, `la scorsa notte`; where `day` is `0` and `part` is `:morning`, `stamattina`, `questa mattina`, `oggi di mattina`; where `day` is `0` and `part` is `:night`, `stanotte`, `questa notte`; where `day` is `1` and `part` is `:morning`, `domani mattina`, `domattina`; where `day` is `1` and `part` is `:night`, `domani notte`.

* **Japanese** — where `day` is `-1` and `part` is `:morning`, `昨日[の]朝`; where `day` is `-1` and `part` is `:night`, `(昨夜|昨晩)`, `昨日[の]夜`; where `day` is `0` and `part` is `:morning`, `今朝`, `今日[の]朝`; where `day` is `0` and `part` is `:night`, `(今夜|今晩)`, `今日[の]夜`; where `day` is `1` and `part` is `:morning`, `(明日の朝|明朝)`; where `day` is `1` and `part` is `:night`, `(明日の夜|明晩)`.

```elixir
{:day_part, {:hours, {:slot, :part}}, {:relative, :day, {:slot, :day}}}
```

### `date_in_a_part`

A part of a date.

* `{part}` is a `choice`: `[:morning, :evening]`.

* **English** — where `part` is `:morning`, `June 7 in the morning`, `June 7 morning`, `the morning of June 7`; where `part` is `:evening`, `7 June in the evening`, `the evening of June 7`.

* **German** — where `part` is `:morning`, `[am ]7. Juni morgens`, `am Morgen des 7. Juni`; where `part` is `:evening`, `[am ]7. Juni (abends|am Abend)`, `am Abend des 7. Juni`.

* **French** — where `part` is `:morning`, `[le ]7 juin au matin`, `le matin du 7 juin`; where `part` is `:evening`, `[le ]7 juin au soir`, `le soir du 7 juin`.

* **Spanish** — where `part` is `:morning`, `[el ]7 de junio por la mañana`, `la mañana del 7 de junio`; where `part` is `:evening`, not said: Spanish has no evening between `tarde` and `noche`.

* **Italian** — where `part` is `:morning`, `[il ]7 giugno (di|la) mattina`, `la mattina del 7 giugno`; where `part` is `:evening`, `[il ]7 giugno (di|la) sera`, `la sera del 7 giugno`.

* **Japanese** — where `part` is `:morning`, `6月7日[の]朝`; where `part` is `:evening`, `6月7日[の]夕方`.

```elixir
{:day_part, {:hours, {:slot, :part}}, {:date, :nearest, 6, 7}}
```

### `holiday_in_a_part`

A part of a holiday.

* **English** — `Christmas morning`.

* **German** — `Weihnachten morgens`.

* **French** — `Noël au matin`; `le matin de Noël`.

* **Spanish** — `Navidad por la mañana`.

* **Italian** — `la mattina di Natale`; `Natale mattina`.

* **Japanese** — `クリスマスの朝`.

```elixir
{:day_part, {:hours, :morning}, {:holiday, :nearest, "Christmas Day"}}
```

### `weekday_to_weekday`

From one weekday to the next of another.

* **English** — `Monday to Friday`; `from Monday until Friday`.

* **German** — `Montag bis Freitag`.

* **French** — `de lundi à vendredi`; `de lundi jusqu'à vendredi`.

* **Spanish** — `de lunes a viernes`; `desde el lunes hasta el viernes`.

* **Italian** — `da lunedì a venerdì`; `da lunedì fino a venerdì`; `dal lunedì al venerdì`.

* **Japanese** — `月曜[日]から金曜[日][まで]`.

```elixir
{:span, {:weekday, :coming, 1}, {:weekday, :coming, 5}}
```

### `monday_of_june_in_a_part`

A part of a weekday of every June.

* **English** — `first Monday of June in the morning`.

* **German** — `erster Montag im Juni morgens`.

* **French** — `premier lundi de juin au matin`.

* **Spanish** — `primer lunes de junio por la mañana`.

* **Italian** — `primo lunedì di giugno di mattina`.

* **Japanese** — `6月の第1月曜日の朝`.

```elixir
{:repeat, {1, "year"}, [weekdays: [{1, 1}], months: [6]], [part: {:hours, :morning}]}
```

### `morning_after`

The morning of the day after another.

* **English** — `the morning after Christmas`.

* **German** — `(der|am) Morgen nach Weihnachten`.

* **French** — `le matin après Noël`.

* **Spanish** — `la mañana después de Navidad`.

* **Italian** — `la mattina dopo Natale`.

* **Japanese** — `クリスマスの(翌朝|次の朝|翌日の朝)`.

```elixir
{:add, {:day_part, {:hours, :morning}, {:holiday, :nearest, "Christmas Day"}},
 {:quantity, 1, "day"}}
```

### `night_before`

The night of the day before another.

* **English** — `the night before Christmas`.

* **German** — `die Nacht vor Weihnachten`.

* **French** — `la nuit avant Noël`.

* **Spanish** — `la noche antes de Navidad`.

* **Italian** — `la notte prima di Natale`.

* **Japanese** — `クリスマス[の](前夜|前の晩|前日の夜|前の日の夜)`.

```elixir
{:sub, {:day_part, {:hours, :night}, {:holiday, :nearest, "Christmas Day"}},
 {:quantity, 1, "day"}}
```

### `several_mornings`

A part of several weekdays of every week.

* **English** — `Saturday and Sunday mornings`; `every weekend morning`.

* **German** — `Samstag und Sonntag morgens`.

* **French** — `chaque samedi et dimanche matin`.

* **Spanish** — `cada sábado y domingo por la mañana`.

* **Italian** — `ogni sabato e domenica mattina`.

* **Japanese** — `毎週末の朝`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 6, nil: 7]], [part: {:hours, :morning}]}
```

### `workday_mornings`

A part of every day of work.

* **English** — `weekday mornings`; `every weekday morning`.

* **German** — `werktags morgens`.

* **French** — `en semaine le matin`.

* **Spanish** — `entre semana por la mañana`.

* **Italian** — `nei giorni feriali di mattina`; `ogni giorno feriale di mattina`.

* **Japanese** — `平日の朝`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
 [part: {:hours, :morning}]}
```

### `part_days_from_a_day`

A part of the day that is some days from another.

* **English** — `3 days before June 7 at night`.

* **German** — `3 Tage vor dem 7. Juni nachts`.

* **French** — `3 jours avant le 7 juin dans la nuit`.

* **Spanish** — `3 días antes del 7 de junio por la noche`.

* **Italian** — `3 giorni prima del 7 giugno di notte`.

* **Japanese** — `6月7日の3日前の(晩|夜)`.

```elixir
{:sub, {:day_part, {:hours, :night}, {:date, :nearest, 6, 7}}, {:quantity, 3, "day"}}
```

### `evening_at`

An hour of the evening of a weekday, which is after noon.

* **English** — `Friday evening at (7|7pm|7 pm|7:00|19:00)`; `Friday evening[,] 7pm`; `7pm[ on] Friday evening`; `dinner at 7 Friday evening`; `at 7 Friday evening`.

* **German** — `Freitagabend um (7|19)[ Uhr]`; `19 Uhr am Freitagabend`.

* **French** — `vendredi soir à (7h|19h)`.

* **Spanish** — `viernes por la tarde a las (7|19:00)`.

* **Italian** — `venerdì sera alle (7|19:00)`.

* **Japanese** — `金曜日[の]夜[の]7時`.

```elixir
{:at, {:weekday, :coming, 5}, {:time, 19, 0, 0}}
```

### `evening_of_date_at`

An hour of the evening of a date.

* **English** — `June 7 in the evening at 8`; `the evening of June 7 at 8`.

* **German** — `7. Juni abends um 8`.

* **French** — `7 juin au soir à 8h`.

* **Spanish** — `7 de junio por la noche a las 8`.

* **Italian** — `7 giugno di sera alle 8`; `la sera del 7 giugno alle 8`.

* **Japanese** — `6月7日の夜8時`.

```elixir
{:at, {:date, :nearest, 6, 7}, {:time, 20, 0, 0}}
```

### `night_at_after_midnight`

An hour of a night after midnight, which is on the next day.

* **English** — `Friday night at (1|1am)`.

* **German** — `Freitagnacht um 1[ Uhr]`.

* **French** — `vendredi dans la nuit à 1h`.

* **Spanish** — `viernes por la noche a la 1`.

* **Italian** — `venerdì notte all'1`; `venerdì notte all'una`.

* **Japanese** — `金曜日の夜[の]1時`.

```elixir
{:at, {:weekday, :coming, 5}, {:time, 25, 0, 0}}
```

### `every_night_at_after_midnight`

An hour of a night of every week after midnight, which is on the next day.

* **English** — `every Friday night at (1|1am)`.

* **German** — `jeden Freitag nachts um 1[ Uhr]`.

* **French** — `chaque vendredi dans la nuit à 1h`.

* **Spanish** — `cada viernes por la noche a la 1`.

* **Italian** — `ogni venerdì notte all'1`.

* **Japanese** — `毎週金曜日の夜1時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 5]], [at: {:time, 25, 0, 0}]}
```

### `midnight_at_the_end`

Midnight at the end of a day, written as hour 24.

* **English** — `Friday [at ]24:00`; `24:00 on Friday`.

* **German** — `Freitag um (24 Uhr|24:00)`.

* **French** — `vendredi à 24h`.

* **Spanish** — `viernes a las 24:00`.

* **Italian** — `venerdì alle 24:00`.

* **Japanese** — `金曜日[の]24時`.

```elixir
{:at, {:weekday, :coming, 5}, {:time, 24, 0, 0}}
```

### `hours_of_an_evening`

From one hour to another of an evening.

* **English** — `Friday evening (7 to 9|from 7 to 9|7pm to 9pm|7-9pm)`.

* **German** — `Freitagabend (7 bis 9|von 7 bis 9|19 Uhr bis 21 Uhr)`.

* **French** — `vendredi soir de 19h à 21h`.

* **Spanish** — `viernes por la tarde de 19:00 a 21:00`.

* **Italian** — `venerdì sera dalle 19:00 alle 21:00`.

* **Japanese** — `金曜日の夜7時から9時`.

```elixir
{:span, {:at, {:weekday, :coming, 5}, {:time, 19, 0, 0}}, {:time, 21, 0, 0}}
```

### `midnight_of_every_week`

Midnight at the end of a weekday of every week.

* **English** — `every Friday at 24:00`.

* **German** — `jeden Freitag um 24 Uhr`.

* **French** — `chaque vendredi à 24:00`.

* **Spanish** — `cada viernes a las 24:00`.

* **Italian** — `ogni venerdì alle 24:00`.

* **Japanese** — `毎週金曜日24時`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 5]], [at: {:time, 24, 0, 0}]}
```

### `from_an_evening_hour`

From an hour of the evening to another, which is in the evening too.

* **English** — `7( to |-)9 in the evening`; `from 7 to 9 in the evening`.

* **German** — `[von ]7 bis 9 Uhr abends`.

* **French** — `de 7h à 9h du soir`.

* **Spanish** — `de 7 a 9 de la noche`.

* **Italian** — `dalle 7 alle 9 di sera`.

* **Japanese** — `(夜|午後)7時から9時[まで]`.

```elixir
{:span, {:time, 19, 0, 0}, {:time, 21, 0, 0}}
```

### `midnight_tonight`

Midnight at the end of today, said beside its evening.

* **English** — `midnight tonight`; `tonight at midnight`.

* **German** — `Mitternacht heute Nacht`; `heute (Nacht|Abend) um Mitternacht`.

* **French** — `minuit ce soir`; `ce soir à minuit`.

* **Spanish** — `medianoche esta noche`; `esta noche a medianoche`.

* **Italian** — `mezzanotte stanotte`; `stanotte a mezzanotte`.

* **Japanese** — `(今夜|今晩)[の](0時|零時)`.

```elixir
{:at, {:relative, :day, 0}, {:time, 24, 0, 0}}
```

### `hour_alone_this_afternoon`

An hour of this afternoon with nothing before it.

* **English** — `(3|three) this afternoon`; `3pm this afternoon`.

* **German** — `(3|drei) heute Nachmittag`; `(um |)15 Uhr heute Nachmittag`.

* **French** — `(à |)3h cet après-midi`; `(à |)15h cet après-midi`; `trois heures cet après-midi`.

* **Spanish** — `(3|tres) esta tarde`; `(a |)las tres esta tarde`.

* **Italian** — `(3|tre) questo pomeriggio`; `alle 15 questo pomeriggio`.

* **Japanese** — `今日の午後3時`.

```elixir
{:at, {:relative, :day, 0}, {:time, 15, 0, 0}}
```

### `hour_tonight`

An hour said before the part of today it is in.

* **English** — `7pm tonight`; `dinner at 7 tonight`; `7pm this evening`.

* **German** — `19 Uhr heute Abend`.

* **French** — `19h ce soir`.

* **Spanish** — `19:00 esta noche`.

* **Italian** — `19:00 stasera`; `stasera alle 7`.

* **Japanese** — not said: the hour comes after the part.

```elixir
{:at, {:relative, :day, 0}, {:time, 19, 0, 0}}
```

### `workdays_until_a_part`

The days of work until a weekday, of which a part may be named, with that day.

* **English** — `working days until Friday[ evening]`.

* **German** — `Arbeitstage bis Freitagabend`.

* **French** — `jours ouvrés jusqu'à vendredi soir`.

* **Spanish** — `días laborables hasta el viernes por la noche`.

* **Italian** — `giorni lavorativi fino a venerdì[ sera]`.

* **Japanese** — `金曜日[の夜]まで何営業日`; `金曜日の夜までの営業日[数]`.

```elixir
{:workdays_between, {:relative, :day, 0}, {:weekday, :coming, 5}}
```

### `days_until_a_part`

The days until a day, of which a part was named.

* **English** — `[how many ]days until Monday morning`.

* **German** — `Tage bis Montagmorgen`.

* **French** — `jours jusqu'à lundi matin`.

* **Spanish** — `días hasta el lunes por la mañana`.

* **Italian** — `[quanti ]giorni fino a lunedì mattina`.

* **Japanese** — `月曜日の朝まで何日`.

```elixir
{:until, "day", {:day_part, {:hours, :morning}, {:weekday, :coming, 1}}}
```

### `days_from_a_part`

Days from a part of a day, which is the same part of another.

* **English** — `Monday morning + 3 days`; `3 days after Monday morning`.

* **German** — `Montagmorgen + 3 Tage`; `3 Tage nach Montagmorgen`.

* **French** — `lundi matin + 3 jours`; `3 jours après lundi matin`.

* **Spanish** — `lunes por la mañana + 3 días`.

* **Italian** — `lunedì mattina + 3 giorni`.

* **Japanese** — `月曜日の朝 + 3日`.

```elixir
{:add, {:day_part, {:hours, :morning}, {:weekday, :coming, 1}}, {:quantity, 3, "day"}}
```

### `from_part_to_part`

The days from a part of one day to a part of another.

* **English** — `Monday morning to Wednesday evening`; `from Monday morning until Wednesday evening`.

* **German** — `Montagmorgen bis Mittwochabend`.

* **French** — `de lundi matin à mercredi soir`.

* **Spanish** — not said: Spanish has no evening between `tarde` and `noche`.

* **Italian** — `da lunedì mattina a mercoledì sera`.

* **Japanese** — `月曜日の朝から水曜日の夕方`.

```elixir
{:span, {:day_part, {:hours, :morning}, {:weekday, :coming, 1}},
 {:day_part, {:hours, :evening}, {:weekday, :coming, 3}}}
```

### `month_that_repeats`

A month of every year, which does not say which of its days.

* **English** — `every June`; `yearly in June`; `monthly in June`; `every January and July`.

* **German** — `jeden Juni`; `jährlich im Juni`.

* **French** — `chaque juin`; `chaque année en juin`.

* **Spanish** — `cada junio`; `cada año en junio`.

* **Italian** — `ogni giugno`; `ogni anno a giugno`.

* **Japanese** — `毎年6月`.

```elixir
:refused
```

### `period_in_a_part`

A part of a day beside a week or a month, which has many.

* **English** — `next week in the evening`; `June evening`.

* **German** — `nächste Woche abends`.

* **French** — `juin au matin`.

* **Spanish** — `junio por la mañana`.

* **Italian** — `giugno di mattina`.

* **Japanese** — `来週の夜`.

```elixir
:refused
```

### `hour_not_in_its_part`

An hour that is not in the part of the day it is beside.

* **English** — `Friday evening at 9am`; `tomorrow morning at 9pm`; `every evening at 9am`.

* **German** — `Montagmorgen um 21 Uhr`.

* **French** — `lundi matin à 21h`; `chaque matin à 21h`.

* **Spanish** — `lunes por la mañana a las 21:00`.

* **Italian** — `lunedì mattina alle 21:00`.

* **Japanese** — `月曜日の朝21時`.

```elixir
:refused
```

### `hours_until_a_part`

The hours until a part of a day, which names none.

* **English** — `hours until Monday morning`.

* **German** — `Stunden bis Montagmorgen`.

* **French** — `heures jusqu'à lundi matin`.

* **Spanish** — `horas hasta el lunes por la mañana`.

* **Italian** — `ore fino a lunedì mattina`.

* **Japanese** — `月曜日の朝まで何時間`.

```elixir
:refused
```

### `hours_from_a_part`

Hours from a part of a day, which names none.

* **English** — `Monday morning + 2 hours`.

* **German** — `Montagmorgen + 2 Stunden`.

* **French** — `lundi matin + 2 heures`.

* **Spanish** — `lunes por la mañana + 2 horas`.

* **Italian** — `lunedì mattina + 2 ore`.

* **Japanese** — `月曜日の朝 + 2時間`.

```elixir
:refused
```

## Periods

Weekends, weeks and halves of a year, decades and years before the common era.

### `near_weekend`

A weekend: the one it is or the next to come, the one after or the one before.

* `{offset}` is a `choice`: `[-1, 0, 1]`.

* **English** — where `offset` is `-1`, `last weekend`; where `offset` is `0`, `this weekend`; where `offset` is `1`, `next weekend`.

* **German** — where `offset` is `-1`, `letztes Wochenende`, `am letzten Wochenende`; where `offset` is `0`, `dieses Wochenende`, `an diesem Wochenende`; where `offset` is `1`, `nächstes Wochenende`, `am nächsten Wochenende`.

* **French** — where `offset` is `-1`, `[le] week-end dernier`; where `offset` is `0`, `ce (week-end|weekend)`; where `offset` is `1`, `[le] (week-end|weekend) prochain`.

* **Spanish** — where `offset` is `-1`, `[el] fin de semana pasado`; where `offset` is `0`, `este fin de semana`; where `offset` is `1`, `[el] próximo fin de semana`, `fin de semana que viene`.

* **Italian** — where `offset` is `-1`, `[lo] scorso (fine settimana|weekend)`, `(fine settimana|weekend) scorso`; where `offset` is `0`, `questo (fine settimana|weekend)`; where `offset` is `1`, `[il] prossimo (fine settimana|weekend)`, `(fine settimana|weekend) prossimo`.

* **Japanese** — where `offset` is `-1`, `先週末`; where `offset` is `0`, `今週末`, `週末`; where `offset` is `1`, `来週末`.

```elixir
{:relative, :weekend, {:slot, :offset}}
```

### `week_of_year`

A week by its number, in the year that puts it nearest.

* **English** — `week 10`.

* **German** — `KW 10`; `Woche 10`; `Kalenderwoche 10`.

* **French** — `semaine 10`.

* **Spanish** — `semana 10`.

* **Italian** — `settimana 10`.

* **Japanese** — `第10週`.

```elixir
{:nth, 10, :week, {:year, :nearest}}
```

### `week_of_stated_year`

A week by its number in a year.

* `{year}` is a `year`: `[1999, 2027]`.

* **English** — `week 10[,] [of] {year}`; `[the] 10th week of {year}`.

* **German** — `(KW|Woche|Kalenderwoche) 10 {year}`; `KW 10/{year}`.

* **French** — `semaine 10 [de] {year}`.

* **Spanish** — `semana 10 de {year}`.

* **Italian** — `settimana 10 del {year}`.

* **Japanese** — `{year}年第10週`.

```elixir
{:nth, 10, :week, {:year, {:slot, :year}}}
```

### `iso_week_of_year`

A week as ISO 8601 writes it, which begins on a Monday.

* `{year}` is a `year`: `[1999, 2027]`.

* **English** — `{year}-W10`.

* **German** — `{year}-W10`.

* **French** — `{year}-W10`.

* **Spanish** — `{year}-W10`.

* **Italian** — `{year}-W10`.

* **Japanese** — `{year}-W10`.

```elixir
{:nth, 10, :iso_week, {:year, {:slot, :year}}}
```

### `half_of_year`

A half of a year.

* `{half}` is a `position`: `[1, 2]`.

* `{year}` is a `year`: `[1999, 2027]`.

* **English** — `[the] {half} half of {year}`; `H{half.number} {year}`.

* **German** — `{half.es} Halbjahr {year}`; `{half.digits} Halbjahr {year}`.

* **French** — `{half.m} semestre [de] {year}`; `S{half.number} {year}`.

* **Spanish** — `{half.m} semestre de {year}`.

* **Italian** — `{half.m} semestre del {year}`.

* **Japanese** — where `half` is `1`, `{year}年(上半期|前半)`; where `half` is `2`, `{year}年(下半期|後半)`.

```elixir
{:half, {:slot, :year}, {:slot, :half}}
```

### `decade`

Ten years by the first of them.

* **English** — `[the] 1990s`.

* **German** — `[die] 1990er [Jahre]`.

* **French** — `[les] années 1990`.

* **Spanish** — `[los] años 1990`; `[la] década de 1990`.

* **Italian** — `[gli] anni 1990`; `[gli] anni '90`.

* **Japanese** — `1990年代`.

```elixir
{:decade, 1990}
```

### `before_common_era`

A year before the common era, which has no year nought.

* `{year}` is a `choice`: `[1, 600]`.

* **English** — where `year` is `1`, `1 (BC|BCE)`; where `year` is `600`, `600 (BC|BCE)`.

* **German** — where `year` is `1`, `1 v. Chr.`; where `year` is `600`, `600 (v. Chr.|v.Chr.)`.

* **French** — where `year` is `1`, `1 av. J.-C.`; where `year` is `600`, `600 av. J.-C.`.

* **Spanish** — where `year` is `1`, `1 a. C.`; where `year` is `600`, `600 (a. C.|a.C.)`.

* **Italian** — where `year` is `1`, `1 a.C.`; where `year` is `600`, `600 (a.C.|a. C.)`.

* **Japanese** — where `year` is `1`, `紀元前1年`; where `year` is `600`, `紀元前600年`.

```elixir
# where year is 1
{:year, 0}

# where year is 600
{:year, -599}
```

## Questions

Lines that ask something in so many words.

### `units_in_unit`

How many of one unit there are in another.

* `{pair}` is a `choice`: `[{"hour", "week"}, {"minute", "day"}, {"month", "year"}]`.

* **English** — where `pair` is `{"hour", "week"}`, `[how many] hours in a week[?]`; where `pair` is `{"minute", "day"}`, `how many minutes are [there] in a day[?]`, `how many minutes does a day have[?]`; where `pair` is `{"month", "year"}`, `how many months in a year[?]`.

* **German** — where `pair` is `{"hour", "week"}`, `wie viele Stunden hat eine Woche[?]`, `[wie viele] Stunden in einer Woche`; where `pair` is `{"minute", "day"}`, `wie viele Minuten hat ein Tag[?]`; where `pair` is `{"month", "year"}`, `wie viele Monate hat ein Jahr[?]`.

* **French** — where `pair` is `{"hour", "week"}`, `combien d'heures (dans|en) une semaine[ ?]`; where `pair` is `{"minute", "day"}`, `combien de minutes dans un jour`; where `pair` is `{"month", "year"}`, `combien de mois dans un an`.

* **Spanish** — where `pair` is `{"hour", "week"}`, `cuántas horas (hay en|tiene) una semana`, `cuántas horas en una semana`; where `pair` is `{"minute", "day"}`, `cuántos minutos tiene un día`; where `pair` is `{"month", "year"}`, `cuántos meses tiene un año`.

* **Italian** — where `pair` is `{"hour", "week"}`, `quante ore (ci sono in|ha) una settimana[?]`, `quante ore in una settimana`; where `pair` is `{"minute", "day"}`, `quanti minuti ha un giorno[?]`; where `pair` is `{"month", "year"}`, `quanti mesi ha un anno[?]`.

* **Japanese** — where `pair` is `{"hour", "week"}`, `1週間は何時間[ですか][？]`; where `pair` is `{"minute", "day"}`, `1日は何分`; where `pair` is `{"month", "year"}`, `1年は何か月`.

```elixir
# where pair is {"hour", "week"}
{:convert, {:quantity, 1, "week"}, {:unit, "hour"}}

# where pair is {"minute", "day"}
{:convert, {:quantity, 1, "day"}, {:unit, "minute"}}

# where pair is {"month", "year"}
{:convert, {:quantity, 1, "year"}, {:unit, "month"}}
```

### `days_in_month`

How many days a month has.

* `{month}` is a `month`: `[2, 6, 12]`.

* **English** — `[how many] days in {month}[?]`; `how many days does {month} have[?]`.

* **German** — `wie viele Tage hat (|der ){month}[?]`; `[wie viele] Tage im {month}`.

* **French** — `[combien de] jours en {month}`.

* **Spanish** — `cuántos días tiene {month}`; `[cuántos] días en {month}`.

* **Italian** — `quanti giorni ha {month}[?]`; `[quanti] giorni (a|in) {month}`.

* **Japanese** — `{month}は何日`.

```elixir
{:convert, {:month, :nearest, {:slot, :month}}, {:unit, "day"}}
```

### `days_in_year`

How many days a year has.

* `{year}` is a `year`: `[2027, 2028]`.

* **English** — `[how many] days in {year}[?]`.

* **German** — `wie viele Tage hat [das Jahr] {year}[?]`.

* **French** — `[combien de] jours en {year}`.

* **Spanish** — `cuántos días tiene {year}`; `[cuántos] días en {year}`.

* **Italian** — `[quanti] giorni nel {year}[?]`.

* **Japanese** — `{year}年は何日`.

```elixir
{:convert, {:year, {:slot, :year}}, {:unit, "day"}}
```

### `how_long_until`

How far off a day or a time is.

* `{day}` is a `choice`: `[:day, :time]`.

* **English** — where `day` is `:day`, `how long until June 1[?]`; where `day` is `:time`, `how long until 5 pm[?]`.

* **German** — where `day` is `:day`, `wie lange [noch] bis 1. Juni[?]`, `wie lange bis zum 1. Juni`; where `day` is `:time`, `wie lange [noch] bis 17 Uhr[?]`.

* **French** — where `day` is `:day`, `combien de temps (jusqu'au|avant le) 1er juin`; where `day` is `:time`, `combien de temps jusqu'à 17 h`.

* **Spanish** — where `day` is `:day`, `cuánto [tiempo] falta para el 1 de junio`; where `day` is `:time`, `cuánto [tiempo] falta para las 17:00`.

* **Italian** — where `day` is `:day`, `quanto [tempo] manca al 1 giugno[?]`; where `day` is `:time`, `quanto [tempo] manca alle 17:00[?]`.

* **Japanese** — not said: asked in a unit, `6月1日まであと何日`.

```elixir
# where day is :day
{:until, :length, {:date, :nearest, 6, 1}}

# where day is :time
{:until, :length, {:time, 17, 0, 0}}
```

### `how_long_since`

How long it is since a day, and how old it makes somebody.

* **English** — `how long since June 1, 1980[?]`; `how old if born June 1, 1980[?]`.

* **German** — `wie lange seit 1. Juni 1980`; `wie alt wenn geboren am 1. Juni 1980`.

* **French** — `combien de temps depuis le 1er juin 1980`.

* **Spanish** — `cuánto tiempo desde el 1 de junio de 1980`.

* **Italian** — `quanto tempo dal 1 giugno 1980`.

* **Japanese** — not said: asked in a unit, `1980年6月1日から何年`.

```elixir
{:since, :length, {:date, 1980, 6, 1}}
```

### `proportion`

The number that is to one as two others are to each other.

* `{hole}` is a `choice`: `[1, 2, 3, 4]`.

* **English** — where `hole` is `1`, `what is to 10 as 3 is to 6[?]`; where `hole` is `2`, `5 is to what as 3 is to 6[?]`; where `hole` is `3`, `5 is to 10 as what is to 6[?]`; where `hole` is `4`, `5 is to 10 as 3 is to what[?]`.

* **German** — where `hole` is `1`, `was verhält sich zu 10 wie 3 zu 6`; where `hole` is `2`, `5 verhält sich zu was wie 3 zu 6`; where `hole` is `3`, `5 verhält sich zu 10 wie was zu 6`; where `hole` is `4`, `5 verhält sich zu 10 wie 3 zu was`.

* **French** — where `hole` is `1`, `quoi est à 10 ce que 3 est à 6`; where `hole` is `2`, `5 est à quoi ce que 3 est à 6`; where `hole` is `3`, `5 est à 10 ce que quoi est à 6`; where `hole` is `4`, `5 est à 10 ce que 3 est à quoi`.

* **Spanish** — where `hole` is `1`, `qué es a 10 como 3 es a 6`; where `hole` is `2`, `5 es a qué como 3 es a 6`; where `hole` is `3`, `5 es a 10 como qué es a 6`; where `hole` is `4`, `5 es a 10 como 3 es a qué`.

* **Italian** — where `hole` is `1`, `quanto sta a 10 come 3 sta a 6`; where `hole` is `2`, `5 sta a quanto come 3 sta a 6`; where `hole` is `3`, `5 sta a 10 come quanto sta a 6`; where `hole` is `4`, `5 sta a 10 come 3 sta a quanto`.

* **Japanese** — not said: written as a sum, `10 × 3 ÷ 5`.

```elixir
# where hole is 1
{:proportion, {:number, 6}, {:number, 10}, {:number, 3}}

# where hole is 2
{:proportion, {:number, 3}, {:number, 5}, {:number, 6}}

# where hole is 3
{:proportion, {:number, 10}, {:number, 5}, {:number, 6}}

# where hole is 4
{:proportion, {:number, 5}, {:number, 10}, {:number, 3}}
```

### `day_asked`

Which day it will be or was.

* **English** — `what day is it in 100 days[?]`; `what date will it be in 100 days[?]`.

* **German** — `welcher Tag ist in 100 Tagen[?]`.

* **French** — `quel jour (serons-nous|sera-t-on) dans 100 jours`.

* **Spanish** — `qué (día|fecha) será dentro de 100 días`.

* **Italian** — `che (giorno|data) sarà tra 100 giorni[?]`.

* **Japanese** — `100日後は何日[ですか]`; `100日後は何月何日`.

```elixir
{:add, {:relative, :day, 0}, {:quantity, 100, "day"}}
```

### `weekday_asked`

Which weekday it will be or was.

* **English** — `what day of the week is it in 100 days[?]`; `what weekday is it in 100 days`.

* **German** — `welcher Wochentag ist in 100 Tagen[?]`.

* **French** — `quel jour de la semaine (|serons-nous )dans 100 jours`.

* **Spanish** — `qué día de la semana será dentro de 100 días`.

* **Italian** — `che giorno della settimana sarà tra 100 giorni[?]`.

* **Japanese** — `100日後は何曜日[ですか]`.

```elixir
{:weekday_of, {:add, {:relative, :day, 0}, {:quantity, 100, "day"}}}
```

### `week_number`

The number of the week that a day is in, by the weeks of the reader's territory.

* `{date}` is a `date`: `[{2027, 6, 5}, {2027, 1, 1}, {2026, 12, 28}]`.

* **English** — `week number (of|for) {date.main}`; `what week (is|was) {date.main}[?]`.

* **German** — `welche (Kalenderwoche|KW) ist der {date.main}[?]`; `(Kalenderwoche|KW) am {date.main}`.

* **French** — `numéro de semaine du {date.main}`; `quelle semaine est le {date.main}[?]`.

* **Spanish** — `número de semana del {date.main}`; `en qué semana cae el {date.main}[?]`.

* **Italian** — `numero della settimana {date.del}`; `che settimana è {date.il}[?]`.

* **Japanese** — `{date.main}は(何週目|第何週)[ですか][?]`; `{date.main}の週番号`.

```elixir
{:place_in_year, :week, {:slot, :date}}
```

### `iso_week_number`

The number of the week that a day is in, by ISO 8601.

* `{date}` is a `date`: `[{2027, 6, 5}, {2027, 1, 1}]`.

* **English** — `ISO week number of {date.main}`.

* **German** — not said: `KW` is that week already.

* **French** — `ISO numéro de semaine du {date.main}`.

* **Spanish** — `ISO número de semana del {date.main}`.

* **Italian** — `ISO numero della settimana {date.del}`.

* **Japanese** — `ISO {date.main}の週番号`.

```elixir
{:place_in_year, :iso_week, {:slot, :date}}
```

### `week_number_now`

The number of this week.

* **English** — `what week (is it|number is it)[?]`; `current week number`.

* **German** — `welche (Kalenderwoche|KW) haben wir[?]`; `aktuelle KW`.

* **French** — `en quelle semaine sommes-nous`.

* **Spanish** — `en qué semana estamos`.

* **Italian** — `in che settimana siamo[?]`.

* **Japanese** — not said: names the day, `今日は第何週`.

```elixir
{:place_in_year, :week, {:relative, :day, 0}}
```

### `day_of_year`

The number of a day in its year.

* `{date}` is a `date`: `[{2027, 6, 5}, {2028, 12, 31}]`.

* **English** — `what day of the year is {date.main}[?]`.

* **German** — `welcher Tag des Jahres ist der {date.main}[?]`.

* **French** — `quel jour de l'année est le {date.main}[?]`.

* **Spanish** — `qué día del año es el {date.main}[?]`.

* **Italian** — `che giorno dell'anno è {date.il}[?]`.

* **Japanese** — `{date.main}は年の何日目[?]`.

```elixir
{:place_in_year, :day, {:slot, :date}}
```

### `leap_year`

Whether a year is a leap year.

* `{year}` is a `year`: `[2028, 2027, 2100, 2000]`.

* **English** — `is {year} a leap year[?]`.

* **German** — `ist {year} ein Schaltjahr[?]`.

* **French** — `{year} est-elle [une année ]bissextile[?]`.

* **Spanish** — `es {year} [un año ]bisiesto[?]`.

* **Italian** — `il {year} è [un anno ]bisestile[?]`.

* **Japanese** — `{year}年は(うるう年|閏年)[ですか][?]`.

```elixir
{:leap_year?, {:year, {:slot, :year}}}
```

### `time_until`

How long it is until a time of day.

* **English** — `time until 5 pm`.

* **German** — `Zeit bis 17 Uhr`.

* **French** — `temps jusqu'à 17 h`.

* **Spanish** — `tiempo hasta las 17:00`.

* **Italian** — `tempo fino alle 17:00`.

* **Japanese** — not said: asked in a unit, `17時まで何時間`.

```elixir
{:until, :length, {:time, 17, 0, 0}}
```

### `time_since`

How long it is since a time of day.

* **English** — `(time|how long) since 9 am[?]`.

* **German** — `wie lange seit 9 Uhr[?]`.

* **French** — `combien de temps depuis 9 h`.

* **Spanish** — `cuánto tiempo desde las 9:00`.

* **Italian** — `quanto tempo dalle 9:00`.

* **Japanese** — not said: asked in a unit, `9時から何時間`.

```elixir
{:since, :length, {:time, 9, 0, 0}}
```

### `one_held_in_another`

How many of one unit there are in one of another.

* **English** — `how many inches (are |)in a foot`; `inches in a foot`.

* **German** — `(wie viele |)Zoll in einem Fuß`.

* **French** — `(combien de |)pouces dans un pied`.

* **Spanish** — `(cuántas |)pulgadas en un pie`.

* **Italian** — `(quanti |)pollici in un piede`.

* **Japanese** — `1フィートは何インチ`.

```elixir
{:convert, {:quantity, 1, "foot"}, {:unit, "inch"}}
```

### `age_in_other_words`

The age of someone, in other words than how old they are.

* **English** — `age (born|if born|when born) March 3, 1985`; `age of someone born March 3, 1985`; `born March 3, 1985, how old`.

* **German** — `Alter bei Geburt am 3. März 1985`.

* **French** — `âge si né le 3 mars 1985`.

* **Spanish** — `cuántos años tiene alguien nacido el 3 de marzo de 1985`; `edad si nació el 3 de marzo de 1985`.

* **Italian** — `quanti anni ha chi è nato il 3 marzo 1985`; `età di chi è nato il 3 marzo 1985`.

* **Japanese** — not said: does not ask this.

```elixir
{:since, :length, {:date, 1985, 3, 3}}
```

## Spoken

Sums said in words.

### `told_sum`

A sum told as something to do.

* `{sum}` is a `choice`: `[:add, :sub, :mul, :div]`.

* **English** — where `sum` is `:add`, `add 12 and 4`; where `sum` is `:sub`, `(subtract|take) 4 from 12`; where `sum` is `:mul`, `multiply 12 by 4`; where `sum` is `:div`, `divide 12 by 4`.

* **German** — where `sum` is `:add`, `(addiere|addieren) 12 und 4`; where `sum` is `:sub`, `(subtrahiere|subtrahieren) 4 von 12`, `ziehe 4 von 12 ab`; where `sum` is `:mul`, `(multipliziere|multiplizieren) 12 mit 4`; where `sum` is `:div`, `(teile|dividiere) 12 durch 4`.

* **French** — where `sum` is `:add`, `(additionner|additionnez) 12 et 4`; where `sum` is `:sub`, `(soustraire|retirer) 4 de 12`, `enlever 4 à 12`; where `sum` is `:mul`, `(multiplier|multipliez) 12 par 4`; where `sum` is `:div`, `(diviser|divisez) 12 par 4`.

* **Spanish** — where `sum` is `:add`, `(suma|sumar) 12 y 4`; where `sum` is `:sub`, `(resta|restar) 4 (de|a) 12`; where `sum` is `:mul`, `(multiplica|multiplicar) 12 por 4`; where `sum` is `:div`, `(divide|dividir) 12 (entre|por) 4`.

* **Italian** — where `sum` is `:add`, `(somma|sommare) 12 e 4`; where `sum` is `:sub`, `(sottrai|sottrarre) 4 da 12`; where `sum` is `:mul`, `(moltiplica|moltiplicare) 12 per 4`; where `sum` is `:div`, `(dividi|dividere) 12 per 4`.

* **Japanese** — where `sum` is `:add`, `12と4を足す`, `12に4を足す`; where `sum` is `:sub`, `12から4を引く`; where `sum` is `:mul`, `12と4をかける`, `12に4をかける`; where `sum` is `:div`, `12を4で割る`.

```elixir
{{:slot, :sum}, {:number, 12}, {:number, 4}}
```

### `told_with_units`

Money, a measurement or days to take away, told as something to do.

* `{what}` is a `choice`: `[:money, :length, :days]`.

* **English** — where `what` is `:money`, `subtract 10% from €50`; where `what` is `:length`, `subtract 3 km from 10 km`; where `what` is `:days`, `subtract 3 days from June 5, 2027`.

* **German** — where `what` is `:money`, `subtrahiere 10 % von €50`; where `what` is `:length`, `subtrahiere 3 km von 10 km`; where `what` is `:days`, `subtrahiere 3 Tage von 5. Juni 2027`.

* **French** — where `what` is `:money`, `soustraire 10 % de €50`; where `what` is `:length`, `soustraire 3 km de 10 km`; where `what` is `:days`, `soustraire 3 jours de 5 juin 2027`.

* **Spanish** — where `what` is `:money`, `restar 10 % de €50`; where `what` is `:length`, `restar 3 km de 10 km`; where `what` is `:days`, `restar 3 días a 5 de junio de 2027`.

* **Italian** — where `what` is `:money`, `sottrarre 10% da 50 €`; where `what` is `:length`, `sottrarre 3 km da 10 km`; where `what` is `:days`, `sottrarre 3 giorni da 5 giugno 2027`.

* **Japanese** — where `what` is `:money`, `€50から10%を引く`; where `what` is `:length`, `10 kmから3 kmを引く`; where `what` is `:days`, `2027年6月5日から3日を引く`.

```elixir
# where what is :money
{:sub, {:money, :EUR, 50}, {:percent, 10}}

# where what is :length
{:sub, {:quantity, 10, "kilometer"}, {:quantity, 3, "kilometer"}}

# where what is :days
{:sub, {:date, 2027, 6, 5}, {:quantity, 3, "day"}}
```

### `double`

Twice a value.

* `{value}` is a `number`: `[40]`.

* **English** — `(double|twice) {value}`.

* **German** — `doppelt {value}`; `das Doppelte von {value}`.

* **French** — `le double de {value}`.

* **Spanish** — `el doble de {value}`.

* **Italian** — `il doppio di {value}`.

* **Japanese** — not said: after the value, as in the rule times_as_much.

```elixir
{:mul, {:number, 2}, {:slot, :value}}
```

### `times_as_much`

A value a number of times over, with the number last.

* `{value}` is a `number`: `[40]`.

* **English** — not said: before the value, as in the rule double.

* **German** — not said: before the value, as in the rule double.

* **French** — not said: before the value, as in the rule double.

* **Spanish** — not said: before the value, as in the rule double.

* **Italian** — not said: before the value, as in the rule double.

* **Japanese** — `{value}の2倍`; `{value}の倍`.

```elixir
{:mul, {:slot, :value}, {:number, 2}}
```

### `squared`

A number to the second power.

* `{value}` is a `number`: `[5, 12]`.

* **English** — `{value} squared`; `{value} to the power of 2`; `{value}^2`; `{value}²`.

* **German** — `{value} (zum|im) Quadrat`; `{value} hoch 2`; `{value}^2`; `{value}²`.

* **French** — `{value} au carré`; `{value} puissance 2`; `{value}^2`; `{value}²`.

* **Spanish** — `{value} al cuadrado`; `{value} elevado a 2`; `{value}^2`; `{value}²`.

* **Italian** — `{value} al quadrato`; `{value} elevato a 2`; `{value}^2`; `{value}²`.

* **Japanese** — `{value}の2乗`; `{value}^2`; `{value}²`.

```elixir
{:pow, {:slot, :value}, {:number, 2}}
```

### `square_root`

The square root of a number.

* `{value}` is a `number`: `[16, 2]`.

* **English** — `[the] square root of {value}`.

* **German** — `[die] Quadratwurzel aus {value}`; `Wurzel aus {value}`.

* **French** — `[la] racine carrée de {value}`.

* **Spanish** — `[la] raíz cuadrada de {value}`.

* **Italian** — `[la] radice quadrata di {value}`.

* **Japanese** — `{value}の平方根`.

```elixir
{:pow, {:slot, :value}, {:number, 0.5}}
```

### `split`

An amount shared by a number of people.

* `{money}` is a `money`: `[EUR: 90]`.

* **English** — `split {money} (between|among) 3 people`; `{money} / 3 people`; `split {money} by 3`.

* **German** — `teile {money} durch 3`; `{money} durch 3 Personen`; `{money} / 3 Personen`.

* **French** — `partager {money} entre 3 personnes`; `{money} / 3 personnes`.

* **Spanish** — `dividir {money} entre 3 personas`; `{money} / 3 personas`.

* **Italian** — `dividere {money} (tra|fra) 3 persone`; `{money} / 3 persone`.

* **Japanese** — `{money}を3人で割る`; `{money} ÷ 3人`.

```elixir
{:div, {:slot, :money}, {:number, 3}}
```

### `percent_more`

A value and a percentage more, with the percentage first.

* `{value}` is a `number`: `[100, 80]`.

* **English** — `20% more than {value}`.

* **German** — `20 % mehr als {value}`.

* **French** — `20 % de plus que {value}`.

* **Spanish** — `20 % más que {value}`.

* **Italian** — `20% in più di {value}`.

* **Japanese** — `{value}より20%多い`.

```elixir
{:on, {:percent, 20}, {:slot, :value}}
```

### `percent_less`

A value and a percentage less, with the percentage first.

* `{value}` is a `number`: `[100, 80]`.

* **English** — `20% less than {value}`.

* **German** — `20 % weniger als {value}`.

* **French** — `20 % de moins que {value}`.

* **Spanish** — `20 % menos que {value}`.

* **Italian** — `20% in meno di {value}`.

* **Japanese** — `{value}より20%少ない`.

```elixir
{:off, {:percent, 20}, {:slot, :value}}
```

### `increase`

A value made larger by a percentage.

* `{value}` is a `number`: `[100, 80]`.

* **English** — `increase {value} by 20%`.

* **German** — `erhöhe {value} um 20 %`.

* **French** — `augmenter {value} de 20 %`.

* **Spanish** — `aumentar {value} un 20 %`.

* **Italian** — `aumentare {value} del 20%`.

* **Japanese** — not said: with the verb last, as in the rule increase_verb_last.

```elixir
{:add, {:slot, :value}, {:percent, 20}}
```

### `increase_verb_last`

A value made larger by a percentage, with the verb last.

* `{value}` is a `number`: `[100, 80]`.

* **English** — not said: with the verb first, as in the rule increase.

* **German** — not said: with the verb first, as in the rule increase.

* **French** — not said: with the verb first, as in the rule increase.

* **Spanish** — not said: with the verb first, as in the rule increase.

* **Italian** — not said: with the verb first, as in the rule increase.

* **Japanese** — `{value}を20%増やす`.

```elixir
{:on, {:percent, 20}, {:slot, :value}}
```

### `tenths_off`

An amount less a number of tenths.

* **English** — not said: in percent, as in the rule percent_off.

* **German** — not said: in percent, as in the rule percent_off.

* **French** — not said: in percent, as in the rule percent_off.

* **Spanish** — not said: in percent, as in the rule percent_off.

* **Italian** — not said: in percent, as in the rule percent_off.

* **Japanese** — `8000円の(3|三)割引`.

```elixir
{:off, {:percent, 30}, {:money, :JPY, 8000}}
```

### `tip`

A tip on an amount, answered with the tip alone.

* `{money}` is a `money`: `[EUR: 45]`.

* **English** — `20% tip on {money}`.

* **German** — `20 % Trinkgeld auf {money}`.

* **French** — `20 % de pourboire sur {money}`.

* **Spanish** — `20 % de propina sobre {money}`.

* **Italian** — `20% di mancia su {money}`.

* **Japanese** — `{money}の20%`.

```elixir
{:of, {:percent, 20}, {:slot, :money}}
```

### `dozen`

Twelve of something.

* **English** — `a dozen [eggs]`.

* **German** — `ein Dutzend [Eier]`.

* **French** — `une douzaine [d'œufs]`.

* **Spanish** — `una docena`.

* **Italian** — `una dozzina`.

* **Japanese** — `1ダース`.

```elixir
{:number, 12}
```

### `decrease`

A value made smaller by a percentage.

* `{value}` is a `number`: `[100, 80]`.

* **English** — `(decrease|reduce) {value} by 20%`; `{value} less 20%`.

* **German** — `(reduziere|verringere) {value} um 20 %`; `{value} abzüglich 20 %`.

* **French** — `réduire {value} de 20 %`.

* **Spanish** — `reducir {value} un 20 %`.

* **Italian** — `ridurre {value} del 20%`.

* **Japanese** — not said: with the verb last, `100を20%減らす`.

```elixir
{:sub, {:slot, :value}, {:percent, 20}}
```

### `shared_after`

An amount shared by a number of people, with the sharing said after it.

* `{money}` is a `money`: `[EUR: 90]`.

* **English** — `{money} (split|shared|divided) (between|among) 3 [people]`; `{money} (split|shared) equally between 3 [people]`; `{money} split 3 ways`; `{money} (among|between) 3 people`.

* **German** — `{money} (aufgeteilt|verteilt) auf 3 [Personen]`; `{money} (auf|unter) 3 Personen`.

* **French** — `{money} (partagé|partagés|répartis) entre 3 [personnes]`; `{money} entre 3 personnes`.

* **Spanish** — `{money} (repartidos|divididos) entre 3 [personas]`; `{money} entre 3 [personas]`.

* **Italian** — `{money} divisi (tra|fra) 3 [persone]`.

* **Japanese** — `{money}を3人で(割り勘|分ける)`; `{money}を3等分`.

```elixir
{:div, {:slot, :money}, {:number, 3}}
```

### `sum_shared`

An amount with a tip, the whole of it shared.

* `{money}` is a `money`: `[EUR: 90]`.

* **English** — `{money} (plus|with) 20% tip split 3 ways`; `{money} + 20% split between 3 people`.

* **German** — `{money} plus 20 % Trinkgeld aufgeteilt auf 3 Personen`.

* **French** — `{money} plus 20 % de pourboire partagés entre 3 personnes`.

* **Spanish** — `{money} más 20 % de propina repartidos entre 3 personas`.

* **Italian** — `{money} più 20% di mancia divisi tra 3 persone`.

* **Japanese** — not said: in two lines, the tip and then the share.

```elixir
{:div, {:add, {:slot, :money}, {:percent, 20}}, {:number, 3}}
```

### `amount_each`

An amount for each of a number of people.

* `{money}` is a `money`: `[EUR: 15]`.

* **English** — `{money} (each|per person|a head) for 4 [people]`.

* **German** — `{money} pro (Person|Kopf) für 4 Personen`.

* **French** — `{money} (par personne|chacun) pour 4 personnes`.

* **Spanish** — `{money} (por persona|cada uno) para 4 personas`.

* **Italian** — `{money} (a persona|ciascuno) per 4 persone`.

* **Japanese** — `(1|一)人[あたり]{money}で4人`.

```elixir
{:mul, {:slot, :money}, {:number, 4}}
```

### `discount_after`

An amount with a percentage taken off, said after it.

* `{money}` is a `money`: `[EUR: 90]`.

* **English** — `{money} (with|at) 20% off`; `{money} with a 20% discount`; `{money} (reduced|decreased|discounted) by 20%`.

* **German** — `{money} (mit|abzüglich) 20 % Rabatt`; `{money} um 20 % (reduziert|billiger)`; `{money} reduziert um 20 %`.

* **French** — `{money} avec 20 % de (réduction|remise)`; `{money} réduit de 20 %`.

* **Spanish** — `{money} con [un] 20 % de descuento`; `{money} (reducido|rebajado) un 20 %`.

* **Italian** — `{money} con [il] 20% di sconto`; `{money} (ridotto|scontato) del 20%`.

* **Japanese** — `{money}から20%(引き|割引)`.

```elixir
{:sub, {:slot, :money}, {:percent, 20}}
```

### `rise_after`

An amount with a percentage added, said after it.

* `{money}` is a `money`: `[EUR: 90]`.

* **English** — `{money} with [a] 20% tip`; `{money} plus [a] 20% tip`; `{money} (increased|raised) by 20%`.

* **German** — `{money} (mit|plus) 20 % Trinkgeld`; `{money} um 20 % (erhöht|teurer)`; `{money} erhöht um 20 %`.

* **French** — `{money} (avec|plus) 20 % de pourboire`; `{money} augmenté de 20 %`.

* **Spanish** — `{money} (con|más) [un] 20 % de propina`; `{money} aumentado un 20 %`.

* **Italian** — `{money} (con|più) [il] 20% di mancia`; `{money} aumentato del 20%`.

* **Japanese** — `{money}に20%(上乗せ|増し)`.

```elixir
{:add, {:slot, :money}, {:percent, 20}}
```

### `half_price`

Half of a price.

* `{money}` is a `money`: `[EUR: 90]`.

* `{said}` is a `choice`: `[:before, :after]`.

* **English** — where `said` is `:before`, `half (off|price) {money}`; where `said` is `:after`, `{money} half (off|price)`, `{money} at half price`.

* **German** — where `said` is `:before`, `halber Preis {money}`; where `said` is `:after`, `{money} zum halben Preis`.

* **French** — where `said` is `:before`, `(moitié prix|demi-tarif) {money}`; where `said` is `:after`, `{money} (à moitié prix|demi-tarif)`.

* **Spanish** — where `said` is `:before`, `[a] mitad de precio {money}`; where `said` is `:after`, `{money} a mitad de precio`.

* **Italian** — where `said` is `:before`, `[a] metà prezzo {money}`; where `said` is `:after`, `{money} a metà prezzo`.

* **Japanese** — where `said` is `:before`, `半額 {money}`; where `said` is `:after`, `{money}[の]半額`.

```elixir
# where said is :before
{:mul, {:number, 0.5}, {:slot, :money}}

# where said is :after
{:mul, {:slot, :money}, {:number, 0.5}}
```

### `portion_told`

A tip, asked for before its percentage.

* `{money}` is a `money`: `[EUR: 45]`.

* **English** — `tip 20% on {money}`.

* **German** — `Trinkgeld 20 % auf {money}`.

* **French** — `pourboire 20 % sur {money}`.

* **Spanish** — `propina 20 % sobre {money}`.

* **Italian** — `mancia 20% su {money}`.

* **Japanese** — not said: with the amount first, as in the rule tip.

```elixir
{:of, {:percent, 20}, {:slot, :money}}
```

### `in_percent`

A part of a whole, answered in percent.

* **English** — `50 (out of|of|/) 200 (as a percentage|in percent|in %)`.

* **German** — `50 (von|/) 200 (in Prozent|in %)`.

* **French** — `50 (sur|/) 200 (en pourcentage|en %)`.

* **Spanish** — `50 (de|/) 200 (en porcentaje|en %)`.

* **Italian** — `50 (su|/) 200 (in percentuale|in %)`.

* **Japanese** — `200のうち50は何(%|パーセント)`.

```elixir
{:what_percent, :percent_of, {:number, 50}, {:number, 200}}
```

### `fraction_in_percent`

A number written as a percentage.

* **English** — `0.25 (as a percentage|in percent|in %|to percent)`.

* **German** — `0,25 (in Prozent|in %)`.

* **French** — `0,25 (en pourcentage|en %)`.

* **Spanish** — `0,25 (en porcentaje|en %)`.

* **Italian** — `0,25 (in percentuale|in %)`.

* **Japanese** — `0.25を(パーセント|%)で`.

```elixir
{:what_percent, :percent_of, {:number, 0.25}, {:number, 1}}
```

### `difference`

How far apart two values are.

* `{pair}` is a `choice`: `[:rising, :falling]`.

* **English** — where `pair` is `:rising`, `[the] difference between 50 and 60`; where `pair` is `:falling`, `[the] difference between 60 and 50`.

* **German** — where `pair` is `:rising`, `(Differenz|Unterschied) zwischen 50 und 60`; where `pair` is `:falling`, `(Differenz|Unterschied) zwischen 60 und 50`.

* **French** — where `pair` is `:rising`, `différence entre 50 et 60`; where `pair` is `:falling`, `différence entre 60 et 50`.

* **Spanish** — where `pair` is `:rising`, `diferencia entre 50 y 60`; where `pair` is `:falling`, `diferencia entre 60 y 50`.

* **Italian** — where `pair` is `:rising`, `differenza tra 50 e 60`; where `pair` is `:falling`, `differenza tra 60 e 50`.

* **Japanese** — where `pair` is `:rising`, `50と60の差`; where `pair` is `:falling`, `60と50の差`.

```elixir
# where pair is :rising
{:difference, {:number, 50}, {:number, 60}}

# where pair is :falling
{:difference, {:number, 60}, {:number, 50}}
```

### `percent_change`

How much more or less one value is than an earlier one, in percent.

* `{change}` is a `choice`: `[:rise, :fall]`.

* **English** — where `change` is `:rise`, `(percent|percentage) (change|increase) from 50 to 60`; where `change` is `:fall`, `(percent|percentage) decrease from 60 to 50`.

* **German** — where `change` is `:rise`, `prozentuale (Änderung|Steigerung) von 50 auf 60`; where `change` is `:fall`, `prozentualer Rückgang von 60 auf 50`.

* **French** — where `change` is `:rise`, `(augmentation|variation) en pourcentage de 50 à 60`; where `change` is `:fall`, `baisse en pourcentage de 60 à 50`.

* **Spanish** — where `change` is `:rise`, `(aumento|variación) porcentual de 50 a 60`; where `change` is `:fall`, `disminución porcentual de 60 a 50`.

* **Italian** — where `change` is `:rise`, `(aumento|variazione) percentuale da 50 a 60`; where `change` is `:fall`, `diminuzione percentuale da 60 a 50`.

* **Japanese** — where `change` is `:rise`, `50から60への(変化率|増加率)`; where `change` is `:fall`, `60から50への減少率`.

```elixir
# where change is :rise
{:what_percent, :percent_more, {:number, 60}, {:number, 50}}

# where change is :fall
{:what_percent, :percent_off, {:number, 50}, {:number, 60}}
```

### `small_change`

An amount with its hundredths named.

* `{said}` is a `choice`: `[:both, :alone]`.

* **English** — where `said` is `:both`, `€5 [and] 50 cents`; where `said` is `:alone`, not said: of a currency of the reader's own.

* **German** — where `said` is `:both`, `5 (€|Euro) [und] 50 Cent`, `5 (€|Euro) 50`; where `said` is `:alone`, `50 Cent`.

* **French** — where `said` is `:both`, `5 (€|euros) [et] 50 centimes`, `5 (€|euros) 50`; where `said` is `:alone`, `50 centimes`.

* **Spanish** — where `said` is `:both`, `5 (€|euros) (con|y) 50 céntimos`, `5 euros con 50`; where `said` is `:alone`, `50 céntimos`.

* **Italian** — where `said` is `:both`, `5 (€|euro) e 50 centesimi`, `5 euro e 50`; where `said` is `:alone`, `50 centesimi`.

* **Japanese** — not said: of the yen, which has no hundredths in use.

```elixir
# where said is :both
{:money, :EUR, Decimal.new("5.5")}

# where said is :alone
{:money, :EUR, Decimal.new("0.5")}
```

### `rate_for_length`

A rate paid for a length of time.

* `{money}` is a `money`: `[EUR: 20]`.

* **English** — `{money}/hour for 8 hours`; `{money} (an|per) hour for 8 hours`.

* **German** — `{money}/Stunde für 8 Stunden`; `{money} pro Stunde für 8 Stunden`.

* **French** — `{money}/heure pendant 8 heures`; `{money} par heure pendant 8 heures`.

* **Spanish** — `{money}/hora durante 8 horas`; `{money} por hora durante 8 horas`.

* **Italian** — `{money}/ora per 8 ore`; `{money} all'ora per 8 ore`.

* **Japanese** — `時給{money}で8時間`; `1時間{money}で8時間`.

```elixir
{:mul, {:div, {:slot, :money}, {:unit, "hour"}}, {:quantity, 8, "hour"}}
```

### `length_each_day`

A length of time each day, for a number of days.

* **English** — `8 hours (a|per) day for 5 days`.

* **German** — `8 Stunden pro Tag für 5 Tage`.

* **French** — `8 heures par jour pendant 5 jours`.

* **Spanish** — `8 horas (al|por) día durante 5 días`.

* **Italian** — `8 ore al giorno per 5 giorni`.

* **Japanese** — not said: `5日` is the fifth of a month, so the days are counted first.

```elixir
{:mul, {:div, {:quantity, 8, "hour"}, {:unit, "day"}}, {:quantity, 5, "day"}}
```

### `distance_over_speed`

A distance divided by a speed.

* **English** — `100 km / 80 km/h`; `100 km divided by 80 km/h`.

* **German** — `100 km / 80 km/h`; `100 km geteilt durch 80 km/h`.

* **French** — `100 km / 80 km/h`; `100 km divisé par 80 km/h`.

* **Spanish** — `100 km / 80 km/h`; `100 km dividido por 80 km/h`.

* **Italian** — `100 km / 80 km/h`; `100 km diviso 80 km/h`.

* **Japanese** — `100 km / 80 km/h`; `100 km ÷ 80 km/h`.

```elixir
{:div, {:quantity, 100, "kilometer"}, {:div, {:quantity, 80, "kilometer"}, {:unit, "hour"}}}
```

### `listed_values`

What several values on one line come to.

* `{wanted}` is a `choice`: `[:sum, :average, :median, :minimum, :maximum]`.

* **English** — where `wanted` is `:sum`, `[the] (sum|total) of 10, 20 and 60`; where `wanted` is `:average`, `[what is] [the] (average|mean) of 10, 20[,] and 60`; where `wanted` is `:median`, `median of 10, 20, 60`; where `wanted` is `:minimum`, `(min|minimum|smallest) of 10, 20 and 60`; where `wanted` is `:maximum`, `(max|maximum|largest) of 10, 20 and 60`.

* **German** — where `wanted` is `:sum`, `[die] Summe (von|aus) 10, 20 und 60`; where `wanted` is `:average`, `[der] (Durchschnitt|Mittelwert) von 10, 20 und 60`; where `wanted` is `:median`, `Median von 10, 20 und 60`; where `wanted` is `:minimum`, `Minimum von 10, 20 und 60`; where `wanted` is `:maximum`, `Maximum von 10, 20 und 60`.

* **French** — where `wanted` is `:sum`, `[la] somme de 10, 20 et 60`; where `wanted` is `:average`, `[la] moyenne de 10, 20 et 60`; where `wanted` is `:median`, `médiane de 10, 20 et 60`; where `wanted` is `:minimum`, `minimum de 10, 20 et 60`; where `wanted` is `:maximum`, `maximum de 10, 20 et 60`.

* **Spanish** — where `wanted` is `:sum`, `[la] suma de 10, 20 y 60`; where `wanted` is `:average`, `[el] promedio de 10, 20 y 60`, `media de 10, 20 y 60`; where `wanted` is `:median`, `mediana de 10, 20 y 60`; where `wanted` is `:minimum`, `mínimo de 10, 20 y 60`; where `wanted` is `:maximum`, `máximo de 10, 20 y 60`.

* **Italian** — where `wanted` is `:sum`, `[la] somma di 10, 20 e 60`; where `wanted` is `:average`, `[la] media di 10, 20 e 60`; where `wanted` is `:median`, `mediana di 10, 20 e 60`; where `wanted` is `:minimum`, `minimo di 10, 20 e 60`; where `wanted` is `:maximum`, `massimo di 10, 20 e 60`.

* **Japanese** — where `wanted` is `:sum`, `10と20と60の合計`; where `wanted` is `:average`, `10と20と60の平均[は]`; where `wanted` is `:median`, `10と20と60の中央値`; where `wanted` is `:minimum`, `10と20と60の最小値`; where `wanted` is `:maximum`, `10と20と60の最大値`.

```elixir
{:aggregate, {:slot, :wanted}, [number: 10, number: 20, number: 60]}
```

### `listed_measures`

The average of several measures.

* **English** — `average of 5 km, 10 km and 600 m`.

* **German** — `Durchschnitt von 5 km, 10 km und 600 m`.

* **French** — `moyenne de 5 km, 10 km et 600 m`.

* **Spanish** — `promedio de 5 km, 10 km y 600 m`.

* **Italian** — `media di 5 km, 10 km e 600 m`.

* **Japanese** — `5kmと10kmと600mの平均`.

```elixir
{:aggregate, :average,
 [{:quantity, 5, "kilometer"}, {:quantity, 10, "kilometer"}, {:quantity, 600, "meter"}]}
```

### `product_of`

Two numbers multiplied.

* **English** — `[the] product of 4 and 5`.

* **German** — `[das] Produkt von 4 und 5`.

* **French** — `[le] produit de 4 et 5`.

* **Spanish** — `[el] producto de 4 y 5`.

* **Italian** — `[il] prodotto di 4 e 5`.

* **Japanese** — `4と5の積`.

```elixir
{:mul, {:number, 4}, {:number, 5}}
```

### `more_than`

A number more or less than another.

* `{way}` is a `choice`: `[:add, :sub]`.

* **English** — where `way` is `:add`, `3 more than 10`; where `way` is `:sub`, `3 (less|fewer) than 10`.

* **German** — where `way` is `:add`, `3 mehr als 10`; where `way` is `:sub`, `3 weniger als 10`.

* **French** — where `way` is `:add`, `3 de plus que 10`; where `way` is `:sub`, `3 de moins que 10`.

* **Spanish** — where `way` is `:add`, `3 más que 10`; where `way` is `:sub`, `3 menos que 10`.

* **Italian** — where `way` is `:add`, `3 più di 10`; where `way` is `:sub`, `3 meno di 10`.

* **Japanese** — where `way` is `:add`, `10より3(多い|大きい)`; where `way` is `:sub`, `10より3(少ない|小さい)`.

```elixir
# where way is :add
{:add, {:number, 10}, {:number, 3}}

# where way is :sub
{:sub, {:number, 10}, {:number, 3}}
```

### `slashed_share`

A part of a number, written with a slash.

* **English** — `1/3 of 90`.

* **German** — `1/3 von 90`.

* **French** — `1/3 de 90`.

* **Spanish** — `1/3 de 90`.

* **Italian** — `1/3 di 90`.

* **Japanese** — `90の3分の1`.

```elixir
{:of, {:div, {:number, 1}, {:number, 3}}, {:number, 90}}
```

### `percentage_asked`

What percentage one number is of another, with the question first.

* **English** — `what (percent|percentage) is 50 of 200[?]`.

* **German** — `wie viel Prozent sind 50 von 200[?]`.

* **French** — `quel pourcentage (est|représente) 50 sur 200`.

* **Spanish** — `qué porcentaje es 50 de 200`.

* **Italian** — `che percentuale è 50 di 200`.

* **Japanese** — `200のうち50は何%`.

```elixir
{:what_percent, :percent_of, {:number, 50}, {:number, 200}}
```

### `sign_in_words`

A negative number in words.

* **English** — `(minus|negative) ten + 5`.

* **German** — `minus zehn + 5`.

* **French** — `moins dix + 5`.

* **Spanish** — `menos diez + 5`.

* **Italian** — `meno dieci + 5`.

* **Japanese** — `マイナス10 + 5`.

```elixir
{:add, {:number, -10}, {:number, 5}}
```

### `about_a_number`

A number that is about right, which is that number.

* **English** — `(about|around|approximately) 50`.

* **German** — `(etwa|ungefähr) 50`.

* **French** — `environ 50`.

* **Spanish** — `(unos|alrededor de|aproximadamente) 50`.

* **Italian** — `(circa|approssimativamente) 50`.

* **Japanese** — `約50`.

```elixir
{:number, 50}
```

### `about_a_measure`

A measure that is about right.

* **English** — `(about|around) 50 km`.

* **German** — `etwa 50 km`.

* **French** — `environ 50 km`.

* **Spanish** — `unos 50 km`.

* **Italian** — `circa 50 km`.

* **Japanese** — `約50km`.

```elixir
{:quantity, 50, "kilometer"}
```

### `remark_in_brackets`

A remark in brackets beside an amount.

* **English** — `€50 \(lunch\)`.

* **German** — `50 € \(Mittagessen\)`.

* **French** — `50 € \(déjeuner\)`.

* **Spanish** — `50 € \(comida\)`.

* **Italian** — `50 € \(pranzo\)`.

* **Japanese** — `50ユーロ(\(|（)昼食(\)|）)`.

```elixir
{:money, :EUR, 50}
```

### `named_portion`

The part of an amount that is named before its rate.

* **English** — `(tip|commission|fee|discount) [of ]20% on €80`; `a (tip|discount) of 20% on €80`.

* **German** — `(Trinkgeld|Provision|Gebühr|Rabatt) [von ]20 % auf 80 €`.

* **French** — `(pourboire|commission|remise|réduction|frais) de 20 % sur 80 €`.

* **Spanish** — `(propina|comisión|descuento|recargo) (del|de) 20 % sobre 80 €`.

* **Italian** — `(mancia|commissione|sconto) del 20% su 80 €`.

* **Japanese** — not said: after the amount, `80ユーロの20%`.

```elixir
{:of, {:percent, 20}, {:money, :EUR, 80}}
```

### `named_fee`

A fee with its rate before it.

* **English** — `20% (fee|commission|royalty) on €80`.

* **German** — `20 % (Gebühr|Provision) auf 80 €`.

* **French** — `20 % de (frais|commission) sur 80 €`.

* **Spanish** — `20 % de comisión sobre 80 €`.

* **Italian** — `20% di commissione su 80 €`.

* **Japanese** — not said: after the amount, `80ユーロの20%`.

```elixir
{:of, {:percent, 20}, {:money, :EUR, 80}}
```

### `root_sign`

A square root as a calculator writes it.

* **English** — `sqrt\(16\)`; `√16`; `sqrt 16`.

* **German** — `sqrt\(16\)`; `√16`.

* **French** — `sqrt\(16\)`; `√16`.

* **Spanish** — `sqrt\(16\)`; `√16`.

* **Italian** — `sqrt\(16\)`; `√16`.

* **Japanese** — `sqrt\(16\)`; `√16`.

```elixir
{:pow, {:number, 16}, {:number, 0.5}}
```

### `root_of_a_sum`

The square root of a sum in brackets.

* **English** — `sqrt\(\(2+2\)*4\)`.

* **German** — `sqrt\(\(2+2\)*4\)`.

* **French** — `sqrt\(\(2+2\)*4\)`.

* **Spanish** — `sqrt\(\(2+2\)*4\)`.

* **Italian** — `sqrt\(\(2+2\)*4\)`.

* **Japanese** — `sqrt\(\(2+2\)*4\)`.

```elixir
{:pow, {:mul, {:add, {:number, 2}, {:number, 2}}, {:number, 4}}, {:number, 0.5}}
```

### `sum_with_equals`

A sum with the sign that ends it on paper.

* **English** — `5 + 6 =`.

* **German** — `5 + 6 =`.

* **French** — `5 + 6 =`.

* **Spanish** — `5 + 6 =`.

* **Italian** — `5 + 6 =`.

* **Japanese** — `5+6=`.

```elixir
{:add, {:number, 5}, {:number, 6}}
```

### `so_many_times`

A value so many times over in one word.

* **English** — `thrice 15`.

* **German** — `dreimal 15`.

* **French** — not said: in two words, `trois fois 15`.

* **Spanish** — not said: in two words, `tres veces 15`.

* **Italian** — not said: in two words, `tre volte 15`.

* **Japanese** — not said: after the value, `15の3倍`.

```elixir
{:mul, {:number, 3}, {:number, 15}}
```

### `sum_asked_with_wa`

A sum with the particle that asks what it is.

* **English** — not said: asked with words, `what is 5 + 6`.

* **German** — not said: asked with words.

* **French** — not said: asked with words.

* **Spanish** — not said: asked with words.

* **Italian** — not said: asked with words.

* **Japanese** — `5+6は`.

```elixir
{:add, {:number, 5}, {:number, 6}}
```

### `percentage_of_money`

What percentage one amount of money is of another.

* **English** — `€20 is what (%|percent|percentage) of €80[?]`; `what (percent|percentage) is €20 of €80`; `€20 as a percentage of €80`; `€20 of €80 in percent`.

* **German** — `20 € sind wie viel (%|Prozent) von 80 €[?]`; `wie viel Prozent sind 20 € von 80 €`; `20 € in Prozent von 80 €`.

* **French** — `20 € représentent quel pourcentage de 80 €`; `quel pourcentage de 80 € représentent 20 €`; `20 € en pourcentage de 80 €`.

* **Spanish** — `20 € es qué porcentaje de 80 €`; `qué porcentaje de 80 € es 20 €`; `20 € como porcentaje de 80 €`.

* **Italian** — `20 € è che percentuale di 80 €`; `che percentuale di 80 € è 20 €`.

* **Japanese** — `20ユーロは80ユーロの何(%|パーセント)`.

```elixir
{:what_percent, :percent_of, {:money, :EUR, 20}, {:money, :EUR, 80}}
```

### `change_of_length`

How much longer one length is than another, in percent.

* **English** — `percent (change|increase) from 50 km to 60 km`.

* **German** — `prozentuale (Änderung|Steigerung) von 50 km auf 60 km`.

* **French** — `(augmentation|variation) en pourcentage de 50 km à 60 km`.

* **Spanish** — `(aumento|variación) porcentual de 50 km a 60 km`.

* **Italian** — `(aumento|variazione) percentuale da 50 km a 60 km`.

* **Japanese** — `50 kmから60 kmへの(変化率|増加率)`.

```elixir
{:what_percent, :percent_more, {:quantity, 60, "kilometer"}, {:quantity, 50, "kilometer"}}
```

### `power_said_first`

A power said before the number it is of.

* **English** — `[the] square of 5`.

* **German** — `[das] Quadrat von 5`.

* **French** — `[le] carré de 5`.

* **Spanish** — `[el] cuadrado de 5`.

* **Italian** — `[il] quadrato di 5`.

* **Japanese** — not said: as 5の2乗.

```elixir
{:pow, {:number, 5}, {:number, 2}}
```

### `power_of_a_length`

A power of a length in words, which may be of its number alone.

* **English** — `3 m (squared|cubed)`; `square root of 16 m²`; `√16 m²`; `12 km ^ 5 km`.

* **German** — `3 m zum Quadrat`; `Quadratwurzel aus 16 m²`; `√16 m²`; `12 km ^ 5 km`.

* **French** — `3 m au (carré|cube)`; `racine carrée de 16 m²`; `√16 m²`; `12 km ^ 5 km`.

* **Spanish** — `3 m al (cuadrado|cubo)`; `raíz cuadrada de 16 m²`; `√16 m²`; `12 km ^ 5 km`.

* **Italian** — `3 m al (quadrato|cubo)`; `radice quadrata di 16 m²`; `√16 m²`; `12 km ^ 5 km`.

* **Japanese** — `16平方メートルの平方根`; `√16 m²`; `12 km ^ 5 km`.

```elixir
:refused
```

### `sum_in_square_brackets`

A sum of money in square or curly brackets.

* **English** — `\[€2 + €3\] * 4`; `\{€2 + €3\} * 4`.

* **German** — `\[2 € + 3 €\] * 4`.

* **French** — `\[2 € + 3 €\] * 4`.

* **Spanish** — `\[2 € + 3 €\] * 4`.

* **Italian** — `\[2 € + 3 €\] * 4`.

* **Japanese** — `\[2ユーロ + 3ユーロ\] * 4`.

```elixir
{:mul, {:add, {:money, :EUR, 2}, {:money, :EUR, 3}}, {:number, 4}}
```

### `so_many_of_a_measure`

A number of things, each of one size.

* **English** — `6 bottles of 750 ml`.

* **German** — `6 Flaschen (à|zu|von) 750 ml`.

* **French** — `6 bouteilles de 750 ml`.

* **Spanish** — `6 botellas de 750 ml`.

* **Italian** — `6 bottiglie da 750 ml`.

* **Japanese** — not said: as 750 ml × 6.

```elixir
{:mul, {:number, 6}, {:quantity, 750, "milliliter"}}
```

### `periods_of_work`

A number of days or weeks, each with so many hours.

* **English** — `5 weeks of 38 hours`.

* **German** — `5 Wochen (à|zu) 38 Stunden`.

* **French** — `5 semaines de 38 heures`.

* **Spanish** — `5 semanas de 38 horas`.

* **Italian** — `5 settimane da 38 ore`.

* **Japanese** — not said: as 38時間 × 5.

```elixir
{:mul, {:number, 5}, {:quantity, 38, "hour"}}
```

### `heads_at_a_price`

A price a head for a number of people.

* **English** — `12 people at €35 (a|per) head`.

* **German** — `12 Personen zu 35 € pro Kopf`.

* **French** — `12 personnes à 35 € par tête`.

* **Spanish** — `12 personas a 35 € por cabeza`.

* **Italian** — `12 persone a 35 € a testa`.

* **Japanese** — not said: as 1人35ユーロで12人.

```elixir
{:at_price, {:number, 12}, {:money, :EUR, 35}}
```

### `discount_after_a_comma`

A percentage taken off the price before a comma.

* **English** — `€120, 25% off`; `€120, (less|minus) 25%`.

* **German** — `120 €, 25 % Rabatt`; `120 €, minus 25 %`.

* **French** — `120 €, 25 % de (remise|réduction)`; `120 €, moins 25 %`.

* **Spanish** — `120 €, 25 % de descuento`; `120 €, menos 25 %`.

* **Italian** — `120 €, 25% di sconto`; `120 €, meno 25%`.

* **Japanese** — not said: with の, as 120ユーロの25%引き.

```elixir
{:sub, {:money, :EUR, 120}, {:percent, 25}}
```

### `day_with_a_break`

The hours worked in a day, without its break.

* **English** — `9am to 5pm with a 30 (min|minute) break`; `9:00-17:00, 30 min lunch`.

* **German** — `9 bis 17 Uhr mit 30 Minuten Pause`; `9:00-17:00, 30 Minuten Pause`.

* **French** — `9h à 17h avec 30 minutes de pause`.

* **Spanish** — `de 9:00 a 17:00 con 30 minutos de descanso`.

* **Italian** — `dalle 9:00 alle 17:00 con 30 minuti di pausa`.

* **Japanese** — `9時から17時、休憩30分`.

```elixir
{:span, {:time, 9, 0, 0}, {:sub, {:time, 17, 0, 0}, {:quantity, 30, "minute"}}}
```

### `length_said_twice`

A length of time from a date to another, which says it twice.

* **English** — `2 weeks from June 1 to June 15`.

* **German** — `2 Wochen vom 1. Juni bis 15. Juni`.

* **French** — `2 semaines du 1er juin au 15 juin`.

* **Spanish** — `2 semanas del 1 de junio al 15 de junio`.

* **Italian** — `2 settimane dal 1 giugno al 15 giugno`.

* **Japanese** — `6月1日から6月15日まで2週間`.

```elixir
:refused
```

### `people_at_a_time`

A day at a number of people, which is no time of day.

* **English** — `Friday at 20 people`.

* **German** — `Freitag um 20 Personen`.

* **French** — `vendredi à 20 personnes`.

* **Spanish** — `viernes a 20 personas`.

* **Italian** — `venerdì alle 20 persone`.

* **Japanese** — not said: 金曜 has no word for at.

```elixir
:refused
```

### `nights_at_a_price`

A price a night, for a number of nights.

* **English** — `€80 (a|per) night for 5 nights`.

* **German** — `80 € pro Nacht für 5 Nächte`.

* **French** — `80 € par nuit pour 5 nuits`.

* **Spanish** — `80 € por noche para 5 noches`.

* **Italian** — `80 € a notte per 5 notti`.

* **Japanese** — `1泊80ユーロで5泊`.

```elixir
{:mul, {:div, {:money, :EUR, 80}, {:unit, "night"}}, {:quantity, 5, "night"}}
```

### `rent_for_months`

A price a month, with what it is for and how long.

* **English** — `€900 a month rent for 6 months`.

* **German** — `900 €/Monat Miete für 6 Monate`.

* **French** — `900 €/mois loyer pour 6 mois`.

* **Spanish** — `900 €/mes alquiler para 6 meses`.

* **Italian** — `900 €/mese affitto per 6 mesi`.

* **Japanese** — not said: with what it is for first, as 家賃.

```elixir
{:mul, {:div, {:money, :EUR, 900}, {:unit, "month"}}, {:quantity, 6, "month"}}
```

### `price_for_two_counts`

A price for some people for some nights, which may be for each night or for them all.

* **English** — `€45 per person for 3 people for 2 nights`.

* **German** — `45 € pro Person für 3 Personen für 2 Nächte`.

* **French** — `45 € par personne pour 3 personnes pour 2 nuits`.

* **Spanish** — `45 € por persona para 3 personas para 2 noches`.

* **Italian** — `45 € a persona per 3 persone per 2 notti`.

* **Japanese** — `1人45ユーロで3人で2泊`.

```elixir
:refused
```

### `about_ten`

Ten of something, as one word.

* **English** — not said: has no such word.

* **German** — not said: has no such word.

* **French** — `une dizaine [d'œufs]`.

* **Spanish** — `una decena [de huevos]`.

* **Italian** — `una decina [di uova]`.

* **Japanese** — not said: has no such word.

```elixir
{:number, 10}
```

### `about_twenty`

Twenty of something, as one word.

* **English** — not said: has no such word.

* **German** — not said: has no such word.

* **French** — `une vingtaine [d'œufs]`.

* **Spanish** — `una veintena [de huevos]`.

* **Italian** — `una ventina [di uova]`.

* **Japanese** — not said: has no such word.

```elixir
{:number, 20}
```

### `about_fifty`

Fifty of something, as one word.

* **English** — not said: has no such word.

* **German** — not said: has no such word.

* **French** — `une cinquantaine [d'œufs]`.

* **Spanish** — not said: has no such word.

* **Italian** — not said: as in the rule about_twenty.

* **Japanese** — not said: has no such word.

```elixir
{:number, 50}
```

### `hundreds_of`

Two hundred, as a word for a hundred of something.

* **English** — `two hundred`.

* **German** — `zweihundert`.

* **French** — `deux centaines`.

* **Spanish** — `dos centenares`.

* **Italian** — `due centinaia`.

* **Japanese** — `二百`.

```elixir
{:number, 200}
```

### `hundreds_of_thousands`

A hundred of a thousand, which is no hundred and a thousand.

* **English** — `two hundred thousand`.

* **German** — `zweihunderttausend`.

* **French** — `deux cent mille`.

* **Spanish** — `doscientos mil`.

* **Italian** — `duecentomila`.

* **Japanese** — `二十万`.

```elixir
{:number, 200_000}
```

### `hundred_and_eighty`

A hundred with more after it.

* **English** — `one hundred [and] eighty`.

* **German** — `einhundertachtzig`; `hundertachtzig`.

* **French** — `cent quatre-vingts`.

* **Spanish** — `ciento ochenta`.

* **Italian** — `centottanta`.

* **Japanese** — `百八十`.

```elixir
{:number, 180}
```

## Everyday

What is said rather than written: the clock read aloud, sizes and speeds.

### `half_past`

Half an hour after an hour.

* **English** — `[at] half past (3|three)`.

* **German** — `[um] halb (4|vier)`.

* **French** — `à (3|trois) heures et demie`.

* **Spanish** — `[a] las (3|tres) y media`.

* **Italian** — `[al]le (3|tre) e (mezza|mezzo)`.

* **Japanese** — `3時半`.

```elixir
{:time, 3, 30, 0}
```

### `quarter_past`

A quarter of an hour after an hour.

* **English** — `[at] [a] quarter past (5|five)`.

* **German** — `[um] Viertel nach (5|fünf)`.

* **French** — `[à] (5|cinq) heures et quart`.

* **Spanish** — `[a] las (5|cinco) y cuarto`.

* **Italian** — `[al]le (5|cinque) e un quarto`.

* **Japanese** — `5時15分`.

```elixir
{:time, 5, 15, 0}
```

### `quarter_to`

A quarter of an hour before an hour.

* **English** — `[at] [a] quarter to (5|five)`.

* **German** — `[um] Viertel vor (5|fünf)`.

* **French** — `[à] (5|cinq) heures moins le quart`.

* **Spanish** — `[a] las (5|cinco) menos cuarto`.

* **Italian** — `[al]le (5|cinque) meno un quarto`.

* **Japanese** — `5時15分前`.

```elixir
{:time, 4, 45, 0}
```

### `minutes_past`

Some minutes after an hour.

* **English** — `[at] (10|ten) [minutes] past (3|three)`.

* **German** — `[um] (10|zehn) [Minuten] nach (3|drei)`.

* **French** — `à (3|trois) heures dix`.

* **Spanish** — `[a] las (3|tres) y (10|diez)`.

* **Italian** — `[al]le (3|tre) e (10|dieci)`.

* **Japanese** — `3時10分`.

```elixir
{:time, 3, 10, 0}
```

### `minutes_to`

Some minutes before an hour.

* **English** — `(10|ten) minutes to (5|five)`.

* **German** — `[um] (10|zehn) [Minuten] vor (5|fünf)`.

* **French** — `[à] (5|cinq) heures moins dix`.

* **Spanish** — `[a] las (5|cinco) menos (10|diez)`.

* **Italian** — `[al]le (5|cinque) meno (10|dieci)`.

* **Japanese** — `5時10分前`.

```elixir
{:time, 4, 50, 0}
```

### `minutes_to_half`

Some minutes before the half hour.

* **English** — not said: minutes are counted to and from the hour alone.

* **German** — `[um] (5|fünf) vor halb (3|drei)`.

* **French** — not said: minutes are counted to and from the hour alone.

* **Spanish** — not said: minutes are counted to and from the hour alone.

* **Italian** — not said: minutes are counted to and from the hour alone.

* **Japanese** — not said: minutes are counted to and from the hour alone.

```elixir
{:time, 2, 25, 0}
```

### `in_the_morning`

An hour of the morning.

* **English** — `9 [o'clock] in the morning`; `9:00 in the morning`.

* **German** — `9 Uhr (morgens|vormittags|früh)`.

* **French** — `9 (heures|h) du matin`.

* **Spanish** — `[a] las 9 de la mañana`.

* **Italian** — `[al]le 9 (di mattina|del mattino)`.

* **Japanese** — `朝[の]9時`; `午前9時`.

```elixir
{:time, 9, 0, 0}
```

### `in_the_afternoon`

An hour of the afternoon.

* **English** — `3 [o'clock] in the afternoon`; `3:00 in the afternoon`.

* **German** — `3 Uhr nachmittags`.

* **French** — `3 (heures|h) de l'après-midi`.

* **Spanish** — `[a] las 3 de la tarde`.

* **Italian** — `[al]le 3 (del|di) pomeriggio`.

* **Japanese** — `午後3時`.

```elixir
{:time, 15, 0, 0}
```

### `in_the_evening`

An hour of the evening.

* **English** — `9 [o'clock] in the evening`; `9 at night`.

* **German** — `9 Uhr abends`.

* **French** — `9 (heures|h) du soir`.

* **Spanish** — `[a] las 9 de la noche`.

* **Italian** — `[al]le 9 (di|della) sera`.

* **Japanese** — `夜[の]9時`; `午後9時`.

```elixir
{:time, 21, 0, 0}
```

### `short_date`

A date with its month shortened.

* **English** — `(Sep|Sept|Sept.|Sep.) 5, 2027`; `5 (Sep|Sept) 2027`.

* **German** — `5. (Sep|Sep.|Sept|Sept.) 2027`.

* **French** — `5 (sept|sept.|sep) 2027`.

* **Spanish** — `5 (sep|sept|sept.) 2027`; `5 de sept. de 2027`.

* **Italian** — `5 (set|sett|set.) 2027`.

* **Japanese** — not said: a month is a number.

```elixir
{:date, 2027, 9, 5}
```

### `short_date_of_no_year`

A date with its month shortened and no year.

* **English** — `Jun 5`; `5 Jun`.

* **German** — `5. Jun[.]`; `[am] 5.6.`; `[am] 05.06.`.

* **French** — not said: June is short already.

* **Spanish** — `5 jun`.

* **Italian** — `5 giu`.

* **Japanese** — not said: a month is a number.

```elixir
{:date, :nearest, 6, 5}
```

### `short_weekday_and_date`

A date with its weekday shortened.

* **English** — `Mon, Jun 7, 2027`; `Mon Jun 7, 2027`.

* **German** — `Mo, 7. Juni 2027`; `Mo., 7. Juni 2027`; `Mo 7. Juni 2027`.

* **French** — `lun. 7 juin 2027`; `lun 7 juin 2027`.

* **Spanish** — `lun 7 de junio de 2027`; `lun, 7 de junio de 2027`.

* **Italian** — `lun 7 giugno 2027`; `lun, 7 giugno 2027`.

* **Japanese** — `2027年6月7日\(月\)`.

```elixir
{:named_day, 1, {:date, 2027, 6, 7}}
```

### `numeric_date`

A date in figures, in the order of the place.

* **English** — `6/5/2027`; `06/05/2027`; `2027-06-05`.

* **German** — `5.6.2027`; `05.06.2027`.

* **French** — `5/6/2027`; `05/06/2027`.

* **Spanish** — `5/6/2027`; `05/06/2027`.

* **Italian** — `5/6/2027`; `05/06/2027`.

* **Japanese** — `2027/6/5`; `2027/06/05`.

```elixir
{:date, 2027, 6, 5}
```

### `between_times`

The time between two times of day.

* `{from}` is a `time`: `[{9, 0}]`.

* `{to}` is a `time`: `[{17, 0}, {17, 30}]`.

* **English** — `between {from.main} and {to.main}`.

* **German** — `zwischen {from.main} und {to.main}`.

* **French** — `entre {from.main} et {to.main}`.

* **Spanish** — `entre las {from.main} y las {to.main}`.

* **Italian** — `tra {from.le} e {to.le}`.

* **Japanese** — `{from.main}(から|と){to.main}の間`.

```elixir
{:span, {:slot, :from}, {:slot, :to}}
```

### `between_dates`

The time between two dates.

* `{from}` is a `date`: `[{2027, 6, 1}]`.

* `{to}` is a `date`: `[{2027, 6, 5}, {2028, 8, 12}]`.

* **English** — `between {from.main} and {to.main}`.

* **German** — `zwischen [dem] {from.main} und [dem] {to.main}`.

* **French** — `entre le {from.main} et le {to.main}`.

* **Spanish** — `entre el {from.main} y el {to.main}`.

* **Italian** — `tra {from.il} e {to.il}`.

* **Japanese** — `{from.main}(から|と){to.main}の間`.

```elixir
{:span, {:slot, :from}, {:slot, :to}}
```

### `months_and_days`

A length of time in months and days, which no one unit holds.

* **English** — `1 month [and] 10 days`.

* **German** — `1 Monat [und] 10 Tage`.

* **French** — `1 mois [et] 10 jours`.

* **Spanish** — `1 mes [y] 10 días`.

* **Italian** — `1 mese [e] 10 giorni`.

* **Japanese** — `1か月[と]10日`.

```elixir
{:length, [month: 1, day: 10]}
```

### `date_plus_months_and_days`

A date with months and days added to it.

* `{date}` is a `date`: `[{2027, 6, 15}, {2028, 1, 31}]`.

* **English** — `{date.main} + 1 month 10 days`.

* **German** — `{date.main} + 1 Monat 10 Tage`.

* **French** — `{date.main} + 1 mois 10 jours`.

* **Spanish** — `{date.main} + 1 mes 10 días`.

* **Italian** — `{date.main} + 1 mese 10 giorni`.

* **Japanese** — `{date.main} + 1か月10日`.

```elixir
{:add, {:slot, :date}, {:length, [month: 1, day: 10]}}
```

### `hours_and_minutes`

A length of time in hours and minutes, as they are shortened.

* **English** — `1h 15m`; `1 hr 15 min`; `1h15m`.

* **German** — `1 Std. 15 Min.`; `1 h 15 min`.

* **French** — `1 h 15 min`.

* **Spanish** — `1 h 15 min`.

* **Italian** — `1 h 15 min`.

* **Japanese** — `1時間15分`.

```elixir
{:quantity, 1.25, "hour"}
```

### `area`

One side of an area by the other.

* **English** — `10 m (x|×|by) 12 m`.

* **German** — `10 m (x|×|mal) 12 m`.

* **French** — `10 m (x|×|sur|par) 12 m`.

* **Spanish** — `10 m (x|×|por) 12 m`.

* **Italian** — `10 m (x|×|per) 12 m`.

* **Japanese** — `10 m (x|×) 12 m`.

```elixir
{:mul, {:quantity, 10, "meter"}, {:quantity, 12, "meter"}}
```

### `percent_of_measure`

A percentage of an amount of a unit.

* **English** — `15% of 80 kg`.

* **German** — `15 % von 80 kg`.

* **French** — `15 % de 80 kg`.

* **Spanish** — `[el] 15 % de 80 kg`.

* **Italian** — `[il] 15% di 80 kg`.

* **Japanese** — `80 kgの15%`.

```elixir
{:of, {:percent, 15}, {:quantity, 80, "kilogram"}}
```

### `measure_and_percent`

An amount of a unit with a percentage added or taken away.

* `{sign}` is a `choice`: `[:add, :sub]`.

* **English** — where `sign` is `:add`, `80 kg + 10%`; where `sign` is `:sub`, `80 kg - 10%`.

* **German** — where `sign` is `:add`, `80 kg + 10%`; where `sign` is `:sub`, `80 kg - 10%`.

* **French** — where `sign` is `:add`, `80 kg + 10%`; where `sign` is `:sub`, `80 kg - 10%`.

* **Spanish** — where `sign` is `:add`, `80 kg + 10%`; where `sign` is `:sub`, `80 kg - 10%`.

* **Italian** — where `sign` is `:add`, `80 kg + 10%`; where `sign` is `:sub`, `80 kg - 10%`.

* **Japanese** — where `sign` is `:add`, `80 kg + 10%`; where `sign` is `:sub`, `80 kg - 10%`.

```elixir
{{:slot, :sign}, {:quantity, 80, "kilogram"}, {:percent, 10}}
```

### `measures_by_measures`

How many times one amount goes into another.

* **English** — `5 km / 500 m`.

* **German** — `5 km / 500 m`.

* **French** — `5 km / 500 m`.

* **Spanish** — `5 km / 500 m`.

* **Italian** — `5 km / 500 m`.

* **Japanese** — `5 km / 500 m`.

```elixir
{:div, {:quantity, 5, "kilometer"}, {:quantity, 500, "meter"}}
```

### `degrees_and_scale`

A temperature whose scale is said after the degrees.

* **English** — `20 degrees (Celsius|C)`; `20°C`.

* **German** — `20 Grad (Celsius|C)`; `20 °C`.

* **French** — `20 degrés (Celsius|C)`; `20 °C`.

* **Spanish** — `20 grados (Celsius|C)`; `20 °C`.

* **Italian** — `20 gradi (Celsius|C)`; `20 °C`.

* **Japanese** — `摂氏20度`; `20°C`.

```elixir
{:quantity, 20, "celsius"}
```

### `degrees_to_other_scale`

A temperature converted to the other scale.

* **English** — `20 degrees [C] (in|to) Fahrenheit`; `20 degrees Celsius (in|to) Fahrenheit`.

* **German** — `20 Grad [Celsius ]in Fahrenheit`.

* **French** — `20 degrés [Celsius ]en Fahrenheit`.

* **Spanish** — `20 grados [Celsius ]en Fahrenheit`.

* **Italian** — `20 gradi [Celsius ]in Fahrenheit`.

* **Japanese** — `[摂氏]20度を華氏[に]`.

```elixir
{:convert, {:quantity, 20, "celsius"}, {:unit, "fahrenheit"}}
```

### `amount_and_date`

An amount with a date beside it, which is a remark.

* **English** — `hotel €200 June 5`; `hotel €200 late June`; `€200 end of March`.

* **German** — `Hotel 200 € 5. Juni`; `Hotel 200 € Ende März`.

* **French** — `hôtel 200 € 5 juin`; `hôtel 200 € fin mars`.

* **Spanish** — `hotel 200 € 5 de junio`; `hotel 200 € fin de mes`.

* **Italian** — `hotel 200 € 5 giugno`; `hotel 200 € fine mese`.

* **Japanese** — `ホテル €200 6月5日`.

```elixir
{:money, :EUR, 200}
```

### `bare_degrees`

A temperature by the letters of its scales.

* **English** — `180 (C|°C) (to|in) (F|°F)`.

* **German** — `180 °C in °F`.

* **French** — `180 °C en °F`.

* **Spanish** — `180 °C (en|a) °F`.

* **Italian** — `180 °C in °F`.

* **Japanese** — `180 °Cを°Fで`.

```elixir
{:convert, {:quantity, 180, "celsius"}, {:unit, "fahrenheit"}}
```

### `speed`

A speed in another unit.

* **English** — `60 km/h (in|to) m/s`.

* **German** — `60 km/h in m/s`.

* **French** — `60 km/h en m/s`.

* **Spanish** — `60 km/h (en|a) m/s`.

* **Italian** — `60 km/h in m/s`.

* **Japanese** — `60 km/hをm/sで`.

```elixir
{:convert, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}},
 {:div, {:unit, "meter"}, {:unit, "second"}}}
```

### `rate_in_unit`

A price for one length of time as a price for another.

* **English** — `€30/day (in|to) €/week`.

* **German** — `30 €/Tag in €/Woche`.

* **French** — `30 €/jour en €/semaine`.

* **Spanish** — `30 €/día en €/semana`.

* **Italian** — `30 €/giorno in €/settimana`.

* **Japanese** — `€30/日を€/週で`.

```elixir
{:convert, {:div, {:money, :EUR, 30}, {:unit, "day"}}, {:div, {:currency, :EUR}, {:unit, "week"}}}
```

### `tagged`

A sum with a tag, which is no part of it.

* **English** — `€20 * 3 #food`.

* **German** — `20 € * 3 #essen`.

* **French** — `20 € * 3 #repas`.

* **Spanish** — `20 € * 3 #comida`.

* **Italian** — `20 € * 3 #cibo`.

* **Japanese** — `€20 * 3 #食費`.

```elixir
{:mul, {:money, :EUR, 20}, {:number, 3}}
```

### `brackets`

A sum in brackets, which is worked out first.

* **English** — `\(2 + 3\) * 4`; `\(2 + 3\) × 4`.

* **German** — `\(2 + 3\) * 4`; `\(2 + 3\) × 4`.

* **French** — `\(2 + 3\) * 4`; `\(2 + 3\) × 4`.

* **Spanish** — `\(2 + 3\) * 4`; `\(2 + 3\) × 4`.

* **Italian** — `\(2 + 3\) * 4`; `\(2 + 3\) × 4`.

* **Japanese** — `\(2 + 3\) * 4`; `\(2 + 3\) × 4`.

```elixir
{:mul, {:add, {:number, 2}, {:number, 3}}, {:number, 4}}
```

### `negated`

A sum in brackets with its sign turned.

* **English** — `-\(2 + 3\)`.

* **German** — `-\(2 + 3\)`.

* **French** — `-\(2 + 3\)`.

* **Spanish** — `-\(2 + 3\)`.

* **Italian** — `-\(2 + 3\)`.

* **Japanese** — `-\(2 + 3\)`.

```elixir
{:neg, {:add, {:number, 2}, {:number, 3}}}
```

### `rate_by_another_unit`

What a price for one length of time comes to for another.

* **English** — `€30/day is (what|how much) per year`.

* **German** — `30 €/Tag (ist|sind) wie viel pro Jahr`.

* **French** — `30 €/jour est combien par an`.

* **Spanish** — `30 €/día es cuánto por año`.

* **Italian** — `30 €/giorno è quanto all'anno`.

* **Japanese** — `€30/日は年にいくら`.

```elixir
{:per, {:div, {:money, :EUR, 30}, {:unit, "day"}}, "year"}
```

### `overlap`

What two spans share.

* **English** — `9:00-17:00 (and|∩) 12:00-20:00`.

* **German** — `9:00-17:00 und 12:00-20:00`.

* **French** — `9:00-17:00 et 12:00-20:00`.

* **Spanish** — `9:00-17:00 y 12:00-20:00`.

* **Italian** — `9:00-17:00 (e|∩) 12:00-20:00`.

* **Japanese** — `9:00-17:00と12:00-20:00`.

```elixir
{:both, {:span, {:time, 9, 0, 0}, {:time, 17, 0, 0}},
 {:span, {:time, 12, 0, 0}, {:time, 20, 0, 0}}}
```

### `power`

A number to the power of another.

* **English** — `2^10`; `2 ** 10`.

* **German** — `2^10`; `2 ** 10`.

* **French** — `2^10`; `2 ** 10`.

* **Spanish** — `2^10`; `2 ** 10`.

* **Italian** — `2^10`; `2 ** 10`.

* **Japanese** — `2^10`; `2 ** 10`.

```elixir
{:pow, {:number, 2}, {:number, 10}}
```

### `zone_by_letters`

A time in a zone named by its letters, in another place.

* **English** — `9am EST (in|to) Tokyo`.

* **German** — `9 Uhr EST in Tokio`.

* **French** — `9 h EST à Tokyo`.

* **Spanish** — `9:00 EST en Tokio`.

* **Italian** — `9:00 EST a Tokyo`.

* **Japanese** — not said: a time is of a place, as in the rule time_elsewhere.

```elixir
{:convert, {:in_zone, {:time, 9, 0, 0}, "America/New_York"}, {:zone, "Asia/Tokyo"}}
```

### `amount_and_period`

An amount with a day or a longer time beside it, which is a remark.

* **English** — `(today|this month|next year) €200`; `June rent €200`; `lunch 12:30 €200`; `rent June 200 €`.

* **German** — `(heute|diesen Monat) 200 €`; `Miete Juni 200 €`.

* **French** — `(aujourd'hui|cette année) 200 €`; `loyer juin 200 €`.

* **Spanish** — `(hoy|este año) 200 €`; `alquiler junio 200 €`.

* **Italian** — `(oggi|quest'anno) 200 €`; `affitto giugno 200 €`.

* **Japanese** — `(今日|今月|来年)200ユーロ`.

```elixir
{:money, :EUR, 200}
```

### `stone_and_pounds`

A weight in stone and pounds with one unit.

* **English** — `11 stone 4 in kg`.

* **German** — not said: not weighed so.

* **French** — not said: not weighed so.

* **Spanish** — not said: not weighed so.

* **Italian** — not said: not weighed so.

* **Japanese** — not said: not weighed so.

```elixir
{:convert, {:quantity, 11.285714285714286, "stone"}, {:unit, "kilogram"}}
```

### `list_item`

A line of a list, with what lists begin with.

* **English** — `(-|*|•|1.|2\)|- \[ \]|- \[x\]) milk €4`.

* **German** — `(-|*|•|2\)) Milch 4 €`.

* **French** — `(-|*|•|1.|2\)) lait 4 €`.

* **Spanish** — `(-|*|•|1.|2\)) leche 4 €`.

* **Italian** — `(-|*|•|1.|2\)) latte 4 €`.

* **Japanese** — `(-|*|•|・) 牛乳 4ユーロ`.

```elixir
{:money, :EUR, 4}
```

### `label_with_a_dash`

A label and its price with a dash between them.

* **English** — `lunch(-| - | – )€4`.

* **German** — `Essen(-| - | – )€4`.

* **French** — `repas(-| - | – )€4`.

* **Spanish** — `comida(-| - | – )€4`.

* **Italian** — `pranzo(-| - | – )4 €`.

* **Japanese** — `昼食( - | – )€4`.

```elixir
{:money, :EUR, 4}
```

### `half_past_noon`

Half an hour after noon.

* **English** — `[at] half past (noon|midday)`.

* **German** — not said: said as an hour of the clock, `halb eins`.

* **French** — `[à] midi et (demi|demie)`.

* **Spanish** — not said: said with the figures of a clock, `las doce y media`.

* **Italian** — `mezzogiorno e mezza`.

* **Japanese** — not said: said as an hour of the clock, `12時半`.

```elixir
{:time, 12, 30, 0}
```

### `quarter_past_midnight`

A quarter of an hour after midnight.

* **English** — `[a] quarter past midnight`.

* **German** — `Viertel nach Mitternacht`.

* **French** — `minuit et quart`.

* **Spanish** — not said: said with the figures of a clock, `las doce y media`.

* **Italian** — `mezzanotte e un quarto`.

* **Japanese** — not said: said as an hour of the clock, `12時半`.

```elixir
{:time, 0, 15, 0}
```

### `quarter_to_noon`

A quarter of an hour before noon.

* **English** — `[a] quarter to noon`.

* **German** — not said: said as an hour of the clock, `halb eins`.

* **French** — `midi moins le quart`.

* **Spanish** — not said: said with the figures of a clock, `las doce y media`.

* **Italian** — `mezzogiorno meno un quarto`.

* **Japanese** — not said: said as an hour of the clock, `12時半`.

```elixir
{:time, 11, 45, 0}
```

### `minutes_to_midnight`

Some minutes before midnight.

* **English** — `(10|ten) [minutes] to midnight`.

* **German** — `(10|zehn) [Minuten] vor Mitternacht`.

* **French** — `minuit moins dix`.

* **Spanish** — not said: said with the figures of a clock, `las doce y media`.

* **Italian** — `mezzanotte meno dieci`.

* **Japanese** — not said: said as an hour of the clock, `12時半`.

```elixir
{:time, 23, 50, 0}
```

### `minutes_past_noon`

Some minutes after noon.

* **English** — `(10|ten) [minutes] past noon`.

* **German** — not said: said as an hour of the clock, `halb eins`.

* **French** — `midi dix`.

* **Spanish** — not said: said with the figures of a clock, `las doce y media`.

* **Italian** — `mezzogiorno e dieci`.

* **Japanese** — not said: said as an hour of the clock, `12時半`.

```elixir
{:time, 12, 10, 0}
```

### `minutes_to_in_words`

A few minutes before an hour, with no word for minutes.

* **English** — `[at|it's] ten to seven`.

* **German** — `[um|es ist] zehn vor sieben`.

* **French** — `[à] sept heures moins dix`.

* **Spanish** — `[a] las siete menos diez`.

* **Italian** — `[al]le sette meno dieci`.

* **Japanese** — `7時10分前`.

```elixir
{:time, 6, 50, 0}
```

## Measures

Units as they are typed, and speeds, consumption and power.

### `square_unit`

An area with its unit in letters and a digit, or abbreviated.

* **English** — `12 (m2|m²|sqm|sq m|m^2)`; `12m2`.

* **German** — `12 (m2|m²|qm)`; `12m2`.

* **French** — `12 (m2|m²)`; `12m2`.

* **Spanish** — `12 (m2|m²)`; `12m2`.

* **Italian** — `12 (m2|m²)`; `12m2`.

* **Japanese** — `12(m2|m²|㎡|平米)`.

```elixir
{:quantity, 12, "square-meter"}
```

### `cubic_unit`

A volume with a cubic unit, in litres.

* **English** — `3 (m3|m³|cu m) in (liters|litres|l)`.

* **German** — `3 (m3|m³|cbm) in (Liter|l)`.

* **French** — `3 (m3|m³) en (litres|l)`.

* **Spanish** — `3 (m3|m³) en (litros|l)`.

* **Italian** — `3 (m3|m³) in (litri|l)`.

* **Japanese** — `3(m3|m³)をリットルに`.

```elixir
{:convert, {:quantity, 3, "cubic-meter"}, {:unit, "liter"}}
```

### `american_area`

An area in square feet, abbreviated.

* **English** — `12 (sq ft|sq. ft|ft2|ft²|sqft)`.

* **German** — `12 (ft2|ft²)`.

* **French** — `12 (ft2|ft²)`.

* **Spanish** — `12 (ft2|ft²)`.

* **Italian** — `12 (ft2|ft²)`.

* **Japanese** — `12(ft2|ft²)`.

```elixir
{:quantity, 12, "square-foot"}
```

### `temperature_letter`

A temperature with the letter of its scale alone.

* `{scale}` is a `choice`: `[:fahrenheit, :celsius]`.

* **English** — where `scale` is `:fahrenheit`, `100 F`; where `scale` is `:celsius`, `100 C`.

* **German** — where `scale` is `:fahrenheit`, `100 F`; where `scale` is `:celsius`, `100 C`.

* **French** — where `scale` is `:fahrenheit`, `100 F`; where `scale` is `:celsius`, `100 C`.

* **Spanish** — where `scale` is `:fahrenheit`, `100 F`; where `scale` is `:celsius`, `100 C`.

* **Italian** — where `scale` is `:fahrenheit`, `100 F`; where `scale` is `:celsius`, `100 C`.

* **Japanese** — where `scale` is `:fahrenheit`, `100 F`; where `scale` is `:celsius`, `100 C`.

```elixir
# where scale is :fahrenheit
{:quantity, 100, "fahrenheit"}

# where scale is :celsius
{:quantity, 100, "celsius"}
```

### `spoons`

Tablespoons in millilitres.

* **English** — `2 (tablespoons|tbsp) in ml`.

* **German** — `2 (Esslöffel|EL) in ml`.

* **French** — `2 cuillères à soupe en ml`.

* **Spanish** — `2 cucharadas en ml`.

* **Italian** — `2 cucchiai in ml`.

* **Japanese** — not said: of the same spoon, as in the rule japanese_spoons.

```elixir
{:convert, {:quantity, 2, "tablespoon"}, {:unit, "milliliter"}}
```

### `japanese_spoons`

Japanese tablespoons, which are said before their number.

* **English** — not said: as in the rule spoons.

* **German** — not said: as in the rule spoons.

* **French** — not said: as in the rule spoons.

* **Spanish** — not said: as in the rule spoons.

* **Italian** — not said: as in the rule spoons.

* **Japanese** — `大さじ2をmlに`.

```elixir
{:convert, {:mul, {:unit, "osaji"}, {:number, 2}}, {:unit, "milliliter"}}
```

### `fluid_ounces`

Fluid ounces, abbreviated.

* **English** — `10 (fl oz|fl. oz|fluid ounces) in ml`.

* **German** — not said: where the unit is not used.

* **French** — not said: where the unit is not used.

* **Spanish** — not said: where the unit is not used.

* **Italian** — not said: where the unit is not used.

* **Japanese** — not said: where the unit is not used.

```elixir
{:convert, {:quantity, 10, "fluid-ounce"}, {:unit, "milliliter"}}
```

### `part_of_a_mile`

A quarter or a half of a mile.

* `{part}` is a `choice`: `[:quarter, :half]`.

* **English** — where `part` is `:quarter`, `[a] quarter mile in meters`; where `part` is `:half`, `half a mile in meters`.

* **German** — where `part` is `:quarter`, `1/4 Meile in Meter`; where `part` is `:half`, `eine halbe Meile in Meter`.

* **French** — where `part` is `:quarter`, `1/4 mile en mètres`; where `part` is `:half`, `un demi-mile en mètres`.

* **Spanish** — where `part` is `:quarter`, `1/4 milla en metros`; where `part` is `:half`, `media milla en metros`.

* **Italian** — where `part` is `:quarter`, `1/4 di miglio in metri`; where `part` is `:half`, `mezzo miglio in metri`.

* **Japanese** — where `part` is `:quarter`, `1/4マイルをメートルに`; where `part` is `:half`, `0.5マイルをメートルに`.

```elixir
# where part is :quarter
{:convert, {:quantity, 0.25, "mile"}, {:unit, "meter"}}

# where part is :half
{:convert, {:quantity, 0.5, "mile"}, {:unit, "meter"}}
```

### `two_units_together`

A quantity in two units, the larger first.

* `{kind}` is a `choice`: `[:length, :time]`.

* **English** — where `kind` is `:length`, `180 cm in (feet and inches|ft and in)`; where `kind` is `:time`, `2.5 hours in hours and minutes`.

* **German** — where `kind` is `:length`, `180 cm in Fuß und Zoll`; where `kind` is `:time`, `2,5 Stunden in Stunden und Minuten`.

* **French** — where `kind` is `:length`, `180 cm en pieds et pouces`; where `kind` is `:time`, `2,5 heures en heures et minutes`.

* **Spanish** — where `kind` is `:length`, `180 cm en pies y pulgadas`; where `kind` is `:time`, `2,5 horas en horas y minutos`.

* **Italian** — where `kind` is `:length`, `180 cm in piedi e pollici`; where `kind` is `:time`, `2,5 ore in ore e minuti`.

* **Japanese** — where `kind` is `:length`, `180cmをフィートとインチに`; where `kind` is `:time`, `2.5時間を時間と分に`.

```elixir
# where kind is :length
{:convert, {:quantity, 180, "centimeter"}, {:unit, "foot-and-inch"}}

# where kind is :time
{:convert, {:quantity, 2.5, "hour"}, {:unit, "hour-and-minute"}}
```

### `asked_in_unit`

A conversion written as an equation or a question.

* **English** — `5 km = ? miles`; `5 km (is|are|equals) how many miles[?]`; `how many miles (is|are) 5 km[?]`; `convert 5 km (to|into) miles`.

* **German** — `5 km = ? Meilen`; `5 km sind wie viele Meilen[?]`; `wie viele Meilen sind 5 km[?]`; `wie viel sind 5 km in Meilen[?]`.

* **French** — `5 km = ? miles`; `5 km font combien de miles[?]`; `combien de miles font 5 km[?]`; `convertir 5 km en miles`.

* **Spanish** — `5 km = ? millas`; `5 km son cuántas millas[?]`; `cuántas millas son 5 km[?]`; `convertir 5 km (a|en) millas`.

* **Italian** — `5 km = ? miglia`; `5 km sono quante miglia[?]`; `quante miglia sono 5 km[?]`; `convertire 5 km in miglia`.

* **Japanese** — `5 km = ? マイル`; `5kmは何マイル[ですか]`; `5kmをマイルに変換`.

```elixir
{:convert, {:quantity, 5, "kilometer"}, {:unit, "mile"}}
```

### `time_at_speed`

How far a time at a speed goes.

* **English** — `2 hours at 60 km/h`.

* **German** — `2 Stunden (bei|mit) 60 km/h`.

* **French** — `2 heures à 60 km/h`.

* **Spanish** — `2 horas a 60 km/h`.

* **Italian** — `2 ore a 60 km/h`.

* **Japanese** — not said: with the speed first, as in the rule speed_for_time.

```elixir
{:at_price, {:quantity, 2, "hour"}, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}}
```

### `speed_for_time`

How far a speed goes in a time.

* **English** — `60 km/h for 2 hours`; `60 km/h * 2 hours`.

* **German** — `60 km/h für 2 Stunden`; `60 km/h * 2 Stunden`.

* **French** — `60 km/h pendant 2 heures`; `60 km/h * 2 heures`.

* **Spanish** — `60 km/h durante 2 horas`; `60 km/h * 2 horas`.

* **Italian** — `60 km/h per 2 ore`; `60 km/h * 2 ore`.

* **Japanese** — `時速60キロで2時間`; `60 km/h * 2時間`.

```elixir
{:mul, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}, {:quantity, 2, "hour"}}
```

### `distance_at_speed`

How long a distance takes at a speed.

* **English** — `[how long is] 90 km at 60 km/h`; `90 kilometers at 60 km/h`.

* **German** — `90 km (bei|mit) 60 km/h`.

* **French** — `90 km à 60 km/h`.

* **Spanish** — `90 km a 60 km/h`.

* **Italian** — `90 km a 60 km/h`.

* **Japanese** — not said: with the speed first, as in the rule speed_over_distance.

```elixir
{:at_price, {:quantity, 90, "kilometer"}, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}}
```

### `speed_over_distance`

How long a distance takes, with the speed first.

* **English** — not said: with the distance first, as in the rule distance_at_speed.

* **German** — not said: with the distance first, as in the rule distance_at_speed.

* **French** — not said: with the distance first, as in the rule distance_at_speed.

* **Spanish** — not said: with the distance first, as in the rule distance_at_speed.

* **Italian** — not said: with the distance first, as in the rule distance_at_speed.

* **Japanese** — `時速60キロで90キロ`.

```elixir
{:at_price, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}, {:quantity, 90, "kilometer"}}
```

### `distance_in_time`

The speed that goes a distance in a time.

* **English** — `100 km in 2 hours`; `100 km / 2 hours`; `100 km per 2 hours`.

* **German** — `100 km in 2 Stunden`; `100 km / 2 Stunden`.

* **French** — `100 km en 2 heures`; `100 km / 2 heures`.

* **Spanish** — `100 km en 2 horas`; `100 km / 2 horas`.

* **Italian** — `100 km in 2 ore`; `100 km / 2 ore`.

* **Japanese** — `100kmを2時間で`; `2時間で100km`; `100 km / 2時間`.

```elixir
{:div, {:quantity, 100, "kilometer"}, {:quantity, 2, "hour"}}
```

### `fuel_by_the_gallon`

The fuel for a distance, at so many miles to the gallon.

* **English** — `90 miles at 30 (mpg|miles per gallon)`.

* **German** — not said: in litres, for each hundred kilometres.

* **French** — not said: in litres, for each hundred kilometres.

* **Spanish** — not said: in litres, for each hundred kilometres.

* **Italian** — not said: in litres, for each hundred kilometres.

* **Japanese** — not said: in litres, for each hundred kilometres.

```elixir
{:at_price, {:quantity, 90, "mile"}, {:quantity, 30, "mile-per-gallon"}}
```

### `energy`

The energy that a power uses in a time.

* **English** — `100 W for 5 hours in kWh`; `100 watts * 5 hours in kWh`.

* **German** — `100 W für 5 Stunden in kWh`; `100 Watt * 5 Stunden in kWh`.

* **French** — `100 W pendant 5 heures en kWh`.

* **Spanish** — `100 W durante 5 horas en kWh`.

* **Italian** — `100 W per 5 ore in kWh`.

* **Japanese** — not said: without the conversion, `100Wで5時間`.

```elixir
{:convert, {:mul, {:quantity, 100, "watt"}, {:quantity, 5, "hour"}}, {:unit, "kilowatt-hour"}}
```

### `fuel_for_a_distance`

What a distance uses, at so much for each hundred kilometers.

* **English** — `400 km at 7 l/100 km`; `400 km at 7 liters per 100 km`.

* **German** — `400 km bei 7 (l/100 km|Liter pro 100 km)`.

* **French** — `400 km à 7 l/100 km`.

* **Spanish** — `400 km a 7 l/100 km`.

* **Italian** — `400 km a 7 l/100 km`.

* **Japanese** — not said: puts what is used in the middle of a sentence.

```elixir
{:at_price, {:quantity, 400, "kilometer"},
 {:div, {:quantity, 7, "liter"}, {:quantity, 100, "kilometer"}}}
```

### `fuel_for_each_hundred`

What is used for each kilometer, for each hundred.

* **English** — `0.07 l/km (in|to) l/100 km`.

* **German** — `0,07 l/km in l/100 km`.

* **French** — `0,07 l/km en l/100 km`.

* **Spanish** — `0,07 l/km en l/100 km`.

* **Italian** — `0,07 l/km in l/100 km`.

* **Japanese** — `0.07 l/km を l/100 km で`.

```elixir
{:convert, {:div, {:quantity, 0.07, "liter"}, {:unit, "kilometer"}},
 {:unit, "liter-per-100-kilometer"}}
```

### `hours_and_a_quarter`

Hours and a quarter of one.

* **English** — `2 and a quarter hours`.

* **German** — `2,25 Stunden`.

* **French** — `2,25 heures`.

* **Spanish** — `(2|dos) horas y cuarto`.

* **Italian** — `(2|due) ore e un quarto`.

* **Japanese** — `2.25時間`.

```elixir
{:quantity, 2.25, "hour"}
```

### `quarter_of_an_hour`

A quarter of an hour.

* **English** — `[a] quarter of an hour`.

* **German** — `[eine] Viertelstunde`.

* **French** — `[un] quart d'heure`.

* **Spanish** — `[un] cuarto de hora`.

* **Italian** — `[un] quarto d'ora`.

* **Japanese** — not said: said in minutes, `15分`.

```elixir
{:quantity, 15, "minute"}
```

### `three_quarters_of_an_hour`

Three quarters of an hour.

* **English** — `three quarters of an hour`.

* **German** — `[eine] Dreiviertelstunde`; `drei viertel Stunden`.

* **French** — `trois quarts d'heure`.

* **Spanish** — `tres cuartos de hora`.

* **Italian** — `tre quarti d'ora`.

* **Japanese** — not said: said in minutes, `45分`.

```elixir
{:quantity, 45, "minute"}
```

### `hour_and_a_half`

An hour and a half with no article.

* **English** — `an hour and a half`.

* **German** — `anderthalb Stunden`; `eineinhalb Stunden`.

* **French** — `une heure et demie`.

* **Spanish** — `[una] hora y media`.

* **Italian** — `un'ora e mezza`.

* **Japanese** — `1時間半`.

```elixir
{:quantity, 1.5, "hour"}
```

### `time_for_each`

How long each of several things takes.

* **English** — `100 pages at 2 min (per page|each)`.

* **German** — `100 Seiten zu 2 min pro Seite`.

* **French** — `100 pages à 2 min par page`.

* **Spanish** — `100 páginas a 2 min (por|cada) página`.

* **Italian** — `100 pagine a 2 min per pagina`.

* **Japanese** — `100ページを1ページ2分で`.

```elixir
{:at_price, {:number, 100}, {:quantity, 2, "minute"}}
```

### `weight_for_each`

How much each of several things weighs.

* **English** — `5 boxes at 3 kg (per box|each)`.

* **German** — `5 Kisten zu 3 kg pro Kiste`.

* **French** — `5 boîtes à 3 kg par boîte`.

* **Spanish** — `5 cajas a 3 kg por caja`.

* **Italian** — `5 scatole a 3 kg per scatola`.

* **Japanese** — `5箱を1箱3 kgで`.

```elixir
{:at_price, {:number, 5}, {:quantity, 3, "kilogram"}}
```

### `time_and_a_count`

How long one thing takes, and how many there are.

* **English** — not said: said with a word for each.

* **German** — not said: said with a word for each.

* **French** — not said: said with a word for each.

* **Spanish** — not said: said with a word for each.

* **Italian** — not said: said with a word for each.

* **Japanese** — `1ページ2分で100ページ`.

```elixir
{:mul, {:quantity, 2, "minute"}, {:number, 100}}
```

### `pace`

Minutes and seconds for each kilometre.

* **English** — `[pace] 5:30 per km`; `5:30/km`.

* **German** — `5:30 pro km`; `5:30/km`.

* **French** — `5:30 par km`; `5:30/km`.

* **Spanish** — `5:30 por km`; `5:30/km`.

* **Italian** — `5:30 per km`; `5:30/km`.

* **Japanese** — `5:30/km`.

```elixir
{:div, {:quantity, 5.5, "minute"}, {:unit, "kilometer"}}
```

### `distance_at_pace`

How long a distance takes at a pace.

* **English** — `10 km at 5:30 per km`; `10 km at 5:30/km`.

* **German** — `10 km bei 5:30 pro km`.

* **French** — `10 km à 5:30 par km`.

* **Spanish** — `10 km a 5:30 por km`.

* **Italian** — `10 km a 5:30 per km`.

* **Japanese** — `10km @ 5:30/km`.

```elixir
{:at_price, {:quantity, 10, "kilometer"},
 {:div, {:quantity, 5.5, "minute"}, {:unit, "kilometer"}}}
```

### `hyphenated_length`

A length of time written as one word with what it is of.

* **English** — `12-hour shift at €20/hour`.

* **German** — `12-Stunden-Schicht zu 20 €/Stunde`.

* **French** — `poste de 12 heures à 20 €/heure`.

* **Spanish** — `turno de 12 horas a 20 €/hora`.

* **Italian** — `turno di 12 ore a 20 €/ora`.

* **Japanese** — not said: said with what is paid for an hour first, `時給20ユーロで12時間`.

```elixir
{:at_price, {:quantity, 12, "hour"}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

### `clock_lengths_added`

Two lengths written as a clock has them, which are no times where one is added to the other.

* **English** — `1:30 + 0:45`.

* **German** — `1:30 + 0:45`.

* **French** — `1:30 + 0:45`.

* **Spanish** — `1:30 + 0:45`.

* **Italian** — `1:30 + 0:45`.

* **Japanese** — `1:30 + 0:45`.

```elixir
{:add, {:quantity, 1.5, "hour"}, {:quantity, 0.75, "hour"}}
```

### `clock_length_converted`

A length written as a clock has it, in minutes.

* **English** — `2:30 (in|to) minutes`.

* **German** — `2:30 in Minuten`.

* **French** — `2:30 en minutes`.

* **Spanish** — `2:30 en minutos`.

* **Italian** — `2:30 in minuti`.

* **Japanese** — `2:30は何分`.

```elixir
{:convert, {:quantity, 2.5, "hour"}, {:unit, "minute"}}
```

### `clock_length_multiplied`

A length written as a clock has it, so many times.

* **English** — `1:30 * 2`; `1:30 x 2`.

* **German** — `1:30 * 2`; `1:30 x 2`.

* **French** — `1:30 * 2`; `1:30 x 2`.

* **Spanish** — `1:30 * 2`; `1:30 x 2`.

* **Italian** — `1:30 * 2`; `1:30 x 2`.

* **Japanese** — `1:30 * 2`; `1:30 x 2`.

```elixir
{:mul, {:quantity, 1.5, "hour"}, {:number, 2}}
```

### `degrees_asked`

What a temperature is on another scale.

* **English** — `25 °C in °F`.

* **German** — `25 °C in °F`.

* **French** — `25 °C en °F`.

* **Spanish** — `25 °C en °F`.

* **Italian** — `25 °C in °F`.

* **Japanese** — `25度は華氏何度[ですか]`.

```elixir
{:convert, {:quantity, 25, "celsius"}, {:unit, "fahrenheit"}}
```

### `distance_at_speed_said_first`

How long a distance takes at a speed.

* **English** — `60 km at 80 km/h`.

* **German** — `60 km bei 80 km/h`.

* **French** — `60 km à 80 km/h`.

* **Spanish** — `60 km a 80 km/h`.

* **Italian** — `60 km a 80 km/h`.

* **Japanese** — `60kmを時速80km[で]`.

```elixir
{:at_price, {:quantity, 60, "kilometer"}, {:div, {:quantity, 80, "kilometer"}, {:unit, "hour"}}}
```

### `speed_until`

How far something goes by a time of day.

* **English** — `60 km/h until 5pm`.

* **German** — `60 km/h bis 17 Uhr`.

* **French** — `60 km/h jusqu'à 17 h`.

* **Spanish** — `60 km/h hasta las 17:00`.

* **Italian** — `60 km/h fino alle 17:00`.

* **Japanese** — `17時まで時速60km`.

```elixir
{:mul, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}, {:until, "hour", {:time, 17, 0, 0}}}
```

### `speed_between_times`

How far something goes from one time of a day to another.

* **English** — `60 km/h from 9am to 5pm`.

* **German** — `60 km/h von 9 Uhr bis 17 Uhr`.

* **French** — `60 km/h de 9 h à 17 h`.

* **Spanish** — `60 km/h de 9:00 a 17:00`.

* **Italian** — `60 km/h dalle 9:00 alle 17:00`.

* **Japanese** — `9時から17時まで時速60km`.

```elixir
{:at_price, {:sub, {:time, 9, 0, 0}, {:time, 17, 0, 0}},
 {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}}
```

### `hours_a_day_until`

How long so many hours a day come to by a day.

* **English** — `2 hours (a|per) day until June 5`.

* **German** — `2 Stunden pro Tag bis 5. Juni`.

* **French** — `2 heures par jour jusqu'au 5 juin`.

* **Spanish** — `2 horas al día hasta el 5 de junio`.

* **Italian** — `2 ore al giorno fino al 5 giugno`.

* **Japanese** — not said: `1日2時間` is one day and two hours.

```elixir
{:mul, {:div, {:quantity, 2, "hour"}, {:unit, "day"}}, {:until, "day", {:date, :nearest, 6, 5}}}
```

### `time_to_transfer`

How long a transfer takes at a speed in bits.

* **English** — `8 GB / 100 Mbps`.

* **German** — `8 GB / 100 Mbps`.

* **French** — `8 Go / 100 Mbps`.

* **Spanish** — `8 GB / 100 Mbps`.

* **Italian** — `8 GB / 100 Mbps`.

* **Japanese** — `8GB / 100Mbps`.

```elixir
{:div, {:quantity, 8, "gigabyte"}, {:quantity, 100, "megabit-per-second"}}
```

### `bytes_in_small_letters`

A size of data in another unit, whose letters are small.

* **English** — `500 (kB|kb) in (MB|mb)`.

* **German** — `500 (kB|kb) in (MB|mb)`.

* **French** — `500 (Ko|ko) en (Mo|mo)`.

* **Spanish** — `500 (kB|kb) en (MB|mb)`.

* **Italian** — `500 (kB|kb) in (MB|mb)`.

* **Japanese** — `500(kB|kb)を(MB|mb)で`.

```elixir
{:convert, {:quantity, 500, "kilobyte"}, {:unit, "megabyte"}}
```

### `time_to_transfer_in_bytes`

How long a transfer takes at a speed in bytes.

* **English** — `8 GB / 100 MBps`.

* **German** — `8 GB / 100 MBps`.

* **French** — `8 Go / 100 MBps`.

* **Spanish** — `8 GB / 100 MBps`.

* **Italian** — `8 GB / 100 MBps`.

* **Japanese** — `8 GB / 100 MBps`.

```elixir
{:div, {:quantity, 8, "gigabyte"}, {:quantity, 100, "megabyte-per-second"}}
```

### `metric_horsepower`

The power of an engine in metric horsepower, as kilowatts.

* **English** — `100 PS in kW`; `100 metric horsepower in kW`.

* **German** — `100 PS in kW`; `100 Pferdestärken in kW`.

* **French** — `100 (ch|chevaux) en kW`.

* **Spanish** — `100 (CV|caballos) en kW`.

* **Italian** — `100 (CV|cavalli) in kW`.

* **Japanese** — `100PSをkWで`; `100馬力をkWで`.

```elixir
{:convert, {:quantity, 100, "metric-horsepower"}, {:unit, "kilowatt"}}
```

### `in_metric_horsepower`

Kilowatts as metric horsepower.

* **English** — `75 kW in PS`.

* **German** — `75 kW in PS`.

* **French** — `75 kW en ch`.

* **Spanish** — `75 kW en CV`.

* **Italian** — `75 kW in CV`.

* **Japanese** — `75kWをPSで`.

```elixir
{:convert, {:quantity, 75, "kilowatt"}, {:unit, "metric-horsepower"}}
```

### `zentner`

A German hundredweight, which is 50 kilograms.

* **English** — not said: has the hundredweight, of another size.

* **German** — `3 (Zentner|Ztr.) in kg`.

* **French** — not said: has the quintal, of another size.

* **Spanish** — not said: has the quintal, of another size.

* **Italian** — not said: has the hundredweight, of another size.

* **Japanese** — not said: has no such unit.

```elixir
{:convert, {:quantity, 3, "zentner"}, {:unit, "kilogram"}}
```

### `japanese_volume`

Rice and sake by the Japanese measure.

* `{unit}` is a `choice`: `[:go, :sho]`.

* **English** — not said: has no such unit.

* **German** — not said: has no such unit.

* **French** — not said: has no such unit.

* **Spanish** — not said: has no such unit.

* **Italian** — not said: has no such unit.

* **Japanese** — where `unit` is `:go`, `2合をmlで`; where `unit` is `:sho`, `2升をmlで`.

```elixir
# where unit is :go
{:convert, {:quantity, 2, "go-jp"}, {:unit, "milliliter"}}

# where unit is :sho
{:convert, {:quantity, 2, "sho-jp"}, {:unit, "milliliter"}}
```

### `japanese_area`

Land by the Japanese measure, as square meters.

* **English** — not said: has no such unit.

* **German** — not said: has no such unit.

* **French** — not said: has no such unit.

* **Spanish** — not said: has no such unit.

* **Italian** — not said: has no such unit.

* **Japanese** — `30坪を(平方メートル|平米)で`.

```elixir
{:convert, {:quantity, 30, "tsubo"}, {:unit, "square-meter"}}
```

### `consumption_in_mpg`

A consumption in the other way of saying it.

* **English** — `7 l/100 km (in|to) mpg`.

* **German** — `7 l/100 km in mpg`.

* **French** — `7 l/100 km en mpg`.

* **Spanish** — `7 l/100 km en mpg`.

* **Italian** — `7 l/100 km in mpg`.

* **Japanese** — `7 l/100kmをmpgで`.

```elixir
{:convert, {:div, {:quantity, 7, "liter"}, {:quantity, 100, "kilometer"}},
 {:unit, "mile-per-gallon"}}
```

### `mpg_in_consumption`

Miles a gallon in litres for a distance.

* **English** — `30 mpg in l/100 km`.

* **German** — `30 mpg in l/100 km`.

* **French** — `30 mpg en l/100 km`.

* **Spanish** — `30 mpg en l/100 km`.

* **Italian** — `30 mpg in l/100 km`.

* **Japanese** — `30 mpgをl/100kmで`.

```elixir
{:convert, {:quantity, 30, "mile-per-gallon"}, {:unit, "liter-per-100-kilometer"}}
```

## Prices

Prices in a list or for several things, tips and discounts.

### `price_together`

What several things cost together.

* **English** — `3 [eggs] for €10`.

* **German** — `3 [Eier] für 10 €`.

* **French** — `3 [œufs] pour 10 €`.

* **Spanish** — `3 huevos por 10 €`.

* **Italian** — `3 uova per 10 €`.

* **Japanese** — `3個で10ユーロ`; `卵3個[で]10ユーロ`.

```elixir
{:money, :EUR, 10}
```

### `nights_together`

What several nights or days cost together.

* **English** — `3 nights for €100`.

* **German** — `3 Nächte für 100 €`.

* **French** — `3 nuits pour 100 €`.

* **Spanish** — `3 noches por 100 €`.

* **Italian** — `3 notti per 100 €`.

* **Japanese** — `3泊で100ユーロ`.

```elixir
{:money, :EUR, 100}
```

### `price_for_each`

Several things at a price for each.

* **English** — `3 tickets for €10 each`.

* **German** — `3 Karten für 10 € pro Stück`.

* **French** — `3 billets pour 10 € chacun`.

* **Spanish** — `3 entradas por 10 € cada (una|uno)`.

* **Italian** — `3 biglietti per 10 € ciascuno`.

* **Japanese** — not said: the price of one is said with a count of one, `1枚10ユーロ`.

```elixir
{:at_price, {:number, 3}, {:money, :EUR, 10}}
```

### `one_price_and_a_count`

The price of one thing, and how many there are.

* **English** — not said: said with a word for each.

* **German** — not said: said with a word for each.

* **French** — not said: said with a word for each.

* **Spanish** — not said: said with a word for each.

* **Italian** — not said: said with a word for each.

* **Japanese** — `1個30円の卵3個`.

```elixir
{:mul, {:money, :JPY, 30}, {:number, 3}}
```

### `count_and_one_price`

How many things there are, and the price of one.

* **English** — not said: said with a word for each.

* **German** — not said: said with a word for each.

* **French** — not said: said with a word for each.

* **Spanish** — not said: said with a word for each.

* **Italian** — not said: said with a word for each.

* **Japanese** — `卵3個で1個30円`.

```elixir
{:mul, {:number, 3}, {:money, :JPY, 30}}
```

### `two_prices`

Two prices, each with what it is for.

* **English** — `coffee €4 (and|,) cake €6`; `€4 for a coffee and €6 for a cake`.

* **German** — `Kaffee 4 € und Kuchen 6 €`; `Kaffee 4 €, Kuchen 6 €`.

* **French** — `café 4 € et gâteau 6 €`; `café 4 €, gâteau 6 €`.

* **Spanish** — `café 4 € y pastel 6 €`; `café 4 €, pastel 6 €`.

* **Italian** — `caffè 4 € e torta 6 €`; `caffè 4 €, torta 6 €`.

* **Japanese** — `コーヒー4ユーロ(と|、)ケーキ6ユーロ`.

```elixir
{:add, {:money, :EUR, 4}, {:money, :EUR, 6}}
```

### `two_bare_prices`

Two prices and nothing else.

* **English** — `€45 and €30`.

* **German** — `45 € und 30 €`.

* **French** — `45 € et 30 €`.

* **Spanish** — `45 € y 30 €`.

* **Italian** — `45 € e 30 €`.

* **Japanese** — `45ユーロと30ユーロ`.

```elixir
{:add, {:money, :EUR, 45}, {:money, :EUR, 30}}
```

### `three_prices`

Three prices in a list.

* **English** — `€45, €30 and €5`; `rent €45, food €30 and coffee €5`.

* **German** — `45 €, 30 € und 5 €`.

* **French** — `45 €, 30 € et 5 €`.

* **Spanish** — `45 €, 30 € y 5 €`.

* **Italian** — `45 €, 30 € e 5 €`.

* **Japanese** — `45ユーロ、30ユーロ、5ユーロ`.

```elixir
{:add, {:add, {:money, :EUR, 45}, {:money, :EUR, 30}}, {:money, :EUR, 5}}
```

### `prices_to_people`

What is paid to each of two people.

* **English** — `€45 (to|for) Sam and €30 (to|for) Kim`.

* **German** — `45 € (an|für) Sam und 30 € (an|für) Kim`.

* **French** — `45 € (à|pour) Sam et 30 € (à|pour) Kim`.

* **Spanish** — `45 € (a|para) Sam y 30 € (a|para) Kim`.

* **Italian** — `45 € (a|per) Sam e 30 € (a|per) Kim`.

* **Japanese** — `サムに45ユーロ、キムに30ユーロ`.

```elixir
{:add, {:money, :EUR, 45}, {:money, :EUR, 30}}
```

### `several_at_prices`

Several things at one price and several at another.

* **English** — `3 coffees at €4 and 2 cakes at €6`.

* **German** — `3 Kaffee zu 4 € und 2 Kuchen zu 6 €`.

* **French** — `3 cafés à 4 € et 2 gâteaux à 6 €`.

* **Spanish** — `3 cafés a 4 € y 2 pasteles a 6 €`.

* **Italian** — `3 caffè a 4 € e 2 torte a 6 €`.

* **Japanese** — not said: the price of one is said with a count of one, `1杯4ユーロ`.

```elixir
{:add, {:at_price, {:number, 3}, {:money, :EUR, 4}}, {:at_price, {:number, 2}, {:money, :EUR, 6}}}
```

### `several_together`

What two lots of things cost together.

* **English** — `3 coffees for €12 and 2 cakes for €6`.

* **German** — `3 Kaffee für 12 € und 2 Kuchen für 6 €`.

* **French** — `3 cafés pour 12 € et 2 gâteaux pour 6 €`.

* **Spanish** — `3 cafés por 12 € y 2 pasteles por 6 €`.

* **Italian** — `3 caffè per 12 € e 2 torte per 6 €`.

* **Japanese** — `コーヒー3杯12ユーロとケーキ2個6ユーロ`.

```elixir
{:add, {:money, :EUR, 12}, {:money, :EUR, 6}}
```

### `tip_after`

A bill, and a tip said after it.

* **English** — `[the] bill was €64, tip 18%`; `€64, 18% tip`; `€64 (with|plus) tip 18%`.

* **German** — `Rechnung 64 €, Trinkgeld 18 %`; `64 € mit 18 % Trinkgeld`.

* **French** — `addition 64 €, pourboire 18 %`; `64 € avec 18 % de pourboire`.

* **Spanish** — `cuenta 64 €, propina 18 %`; `64 € con 18 % de propina`.

* **Italian** — `conto 64 €, mancia 18%`; `64 € con 18% di mancia`.

* **Japanese** — `64ユーロ(に|と|、)チップ18%`.

```elixir
{:add, {:money, :EUR, 64}, {:percent, 18}}
```

### `discount_after_prices`

A price, and a discount said after it.

* **English** — `jacket €80, discount 25%`; `€80, 25% discount`.

* **German** — `Jacke 80 €, Rabatt 25 %`.

* **French** — `veste 80 €, remise 25 %`.

* **Spanish** — `chaqueta 80 €, descuento 25 %`.

* **Italian** — `giacca 80 €, sconto 25%`.

* **Japanese** — `80ユーロ、割引25%`.

```elixir
{:sub, {:money, :EUR, 80}, {:percent, 25}}
```

### `split_with_tip`

A bill that is split and has a tip on it.

* **English** — `€50 split 3 ways with [a] 15% tip`.

* **German** — `50 € geteilt durch 3 mit 15 % Trinkgeld`.

* **French** — `50 € divisé par 3 avec 15 % de pourboire`.

* **Spanish** — `50 € dividido entre 3 con 15 % de propina`.

* **Italian** — `50 € diviso 3 con 15% di mancia`.

* **Japanese** — `50ユーロ÷3にチップ15%`.

```elixir
{:add, {:div, {:money, :EUR, 50}, {:number, 3}}, {:percent, 15}}
```

### `rate_until_a_day`

What so much a day comes to by a day, which is not itself paid for.

* **English** — `€20 (per|a) day until June 5`; `€20/day until June 5`.

* **German** — `20 € pro Tag bis [zum] 5. Juni`; `20 €/Tag bis 5. Juni`.

* **French** — `20 € par jour jusqu'au 5 juin`; `20 €/jour jusqu'au 5 juin`.

* **Spanish** — `20 € (al|por) día hasta el 5 de junio`; `20 €/día hasta el 5 de junio`.

* **Italian** — `20 € al giorno fino al 5 giugno`; `20 €/giorno fino al 5 giugno`.

* **Japanese** — `1日20ユーロ 6月5日まで`; `1日20ユーロ、6月5日まで`; `6月5日まで1日20ユーロ`.

```elixir
{:mul, {:div, {:money, :EUR, 20}, {:unit, "day"}}, {:until, "day", {:date, :nearest, 6, 5}}}
```

### `rate_until_a_weekday`

What so much a day comes to by a day of the week.

* **English** — `€20 per day until Friday`.

* **German** — `20 € pro Tag bis Freitag`.

* **French** — `20 € par jour jusqu'à vendredi`.

* **Spanish** — `20 € al día hasta el viernes`.

* **Italian** — `20 € al giorno fino a venerdì`.

* **Japanese** — `金曜日まで1日20ユーロ`.

```elixir
{:mul, {:div, {:money, :EUR, 20}, {:unit, "day"}}, {:until, "day", {:weekday, :coming, 5}}}
```

### `nights_until`

What so much a night comes to by a day.

* **English** — `€100 (per|a) night until Friday`; `€100/night until Friday`.

* **German** — `100 € pro Nacht bis Freitag`.

* **French** — `100 € par nuit jusqu'à vendredi`.

* **Spanish** — `100 € por noche hasta el viernes`.

* **Italian** — `100 € a notte fino a venerdì`.

* **Japanese** — `金曜日まで1泊100ユーロ`.

```elixir
{:mul, {:div, {:money, :EUR, 100}, {:unit, "night"}}, {:until, "night", {:weekday, :coming, 5}}}
```

### `wage_until`

What so much an hour comes to by a time of day.

* **English** — `€20 per hour until 5pm`; `€20/hour until 5pm`.

* **German** — `20 € pro Stunde bis 17 Uhr`; `20 €/Stunde bis 17 Uhr`.

* **French** — `20 € par heure jusqu'à 17 h`; `20 €/heure jusqu'à 17 h`.

* **Spanish** — `20 € por hora hasta las 17:00`; `20 €/hora hasta las 17:00`.

* **Italian** — `20 € all'ora fino alle 17:00`; `20 €/ora fino alle 17:00`.

* **Japanese** — `17時まで時給20ユーロ`; `時給20ユーロで17時まで`.

```elixir
{:mul, {:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:until, "hour", {:time, 17, 0, 0}}}
```

### `wage_between_times`

What so much an hour comes to from one time of a day to another.

* **English** — `€20 per hour from 9am to 5pm`; `€20/hour from 9am to 5pm`.

* **German** — `20 €/Stunde von 9 [Uhr] bis 17 Uhr`.

* **French** — `20 €/heure de 9 h à 17 h`.

* **Spanish** — `20 €/hora de 9:00 a 17:00`; `20 €/hora de las 9:00 a las 17:00`.

* **Italian** — `20 €/ora dalle 9:00 alle 17:00`.

* **Japanese** — `9時から17時まで時給20ユーロ`; `時給20ユーロで9時から17時まで`.

```elixir
{:at_price, {:sub, {:time, 9, 0, 0}, {:time, 17, 0, 0}},
 {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
```

## Finance

Pay, taxes and what they come to.

### `pay_by_length`

An amount for each length of time.

* **English** — `€50 (a|per) week`.

* **German** — `50 € (in der|die|pro) Woche`.

* **French** — `50 € (par|la) semaine`.

* **Spanish** — `50 € (a la|por|la) semana`.

* **Italian** — `50 € (a|alla) settimana`.

* **Japanese** — `週50ユーロ`; `週給50ユーロ`.

```elixir
{:div, {:money, :EUR, 50}, {:unit, "week"}}
```

### `pay_for_length`

What an amount for each month comes to in a year.

* **English** — `€1,000 (a|per) month for (a|1) year`.

* **German** — `1.000 € (im|pro) Monat für (ein|1) Jahr`.

* **French** — `1 000 € par mois pendant (un|1) an`.

* **Spanish** — `1.000 € (al|por) mes durante (un|1) año`.

* **Italian** — `1.000 € al mese per (un|1) anno`.

* **Japanese** — `月1000ユーロで1年`; `月給1000ユーロで1年`.

```elixir
{:mul, {:div, {:money, :EUR, 1000}, {:unit, "month"}}, {:quantity, 1, "year"}}
```

### `pay_by_another_length`

An amount for each year as one for each month.

* **English** — `€60,000 a year (per month|in monthly)`.

* **German** — `60.000 € im Jahr pro Monat`.

* **French** — `60 000 € par an par mois`.

* **Spanish** — `60.000 € al año por mes`.

* **Italian** — `60.000 € all'anno al mese`.

* **Japanese** — not said: written as a conversion, `60000ユーロ/年をユーロ/月で`.

```elixir
{:convert, {:div, {:money, :EUR, 60000}, {:unit, "year"}},
 {:div, {:currency, :EUR}, {:unit, "month"}}}
```

### `hours_for_length`

What so many hours each day come to.

* **English** — `8 hours a day for (a|1) week`.

* **German** — `8 Stunden (am|pro) Tag für (eine|1) Woche`.

* **French** — `8 heures par jour pendant (une|1) semaine`.

* **Spanish** — `8 horas al día durante (una|1) semana`.

* **Italian** — `8 ore al giorno per (una|1) settimana`.

* **Japanese** — `1日8時間で1週間`.

```elixir
{:mul, {:div, {:quantity, 8, "hour"}, {:unit, "day"}}, {:quantity, 1, "week"}}
```

### `tax_at_rate`

How much a tax is, with its rate on the line.

* **English** — `VAT 20% on €100`.

* **German** — `MwSt 20 % auf 100 €`.

* **French** — `TVA 20 % sur 100 €`.

* **Spanish** — `IVA 20 % sobre 100 €`.

* **Italian** — `IVA 20% su 100 €`.

* **Japanese** — `100ユーロの20%の消費税`.

```elixir
{:of, {:percent, 20}, {:money, :EUR, 100}}
```

### `tax_added_at_rate`

An amount and the tax on it, with the rate on the line.

* **English** — `€100 (+|plus) VAT 20%`; `€100 (+|plus) 20% VAT`.

* **German** — `100 € (+|plus|zzgl.) 20 % MwSt`.

* **French** — `100 € + TVA 20 %`; `100 € (+|plus) 20 % de TVA`.

* **Spanish** — `100 € + IVA 20 %`; `100 € (+|más) 20 % [de] IVA`.

* **Italian** — `100 € + IVA 20%`; `100 € (+|più) 20% [di] IVA`.

* **Japanese** — `100ユーロ + (20%消費税|消費税20%)`.

```elixir
{:add, {:money, :EUR, 100}, {:percent, 20}}
```

### `tax_on_amount`

A tax put on an amount.

* **English** — `20% VAT on €100`.

* **German** — `20 % MwSt auf 100 €`.

* **French** — `20 % de TVA sur 100 €`.

* **Spanish** — `20 % [de] IVA sobre 100 €`.

* **Italian** — `20% [di] IVA su 100 €`.

* **Japanese** — not said: the amount comes first, `100ユーロ + 20%消費税`.

```elixir
{:on, {:percent, 20}, {:money, :EUR, 100}}
```

### `tax_in_price`

A price with the tax in it, which does not say what is wanted.

* **English** — `€120 including 20% VAT`.

* **German** — `120 € inkl. 20 % MwSt`.

* **French** — `120 € TTC TVA 20 %`.

* **Spanish** — `120 € IVA incluido 20 %`.

* **Italian** — `120 € IVA inclusa 20%`.

* **Japanese** — `120ユーロ 税込 20%`.

```elixir
:refused
```

### `loan_in_other_words`

What is paid back each month, in other words for it.

* **English** — `(instalment on|installment on|EMI on|repay|borrow) €200,000 at 3.5% over 25 years`.

* **German** — `(Monatsrate|Kreditrate|Ratenkredit) für 200.000 € zu 3,5 % über 25 Jahre`.

* **French** — `(emprunter|rembourser|annuité de) 200 000 € à 3,5 % sur 25 ans`.

* **Spanish** — `(mensualidad|letra) de 200.000 € al 3,5 % en 25 años`.

* **Italian** — `(mensilità|rata) di 200.000 € al 3,5% in 25 anni`.

* **Japanese** — `€200,000を3.5%で25年借りる`.

```elixir
{:finance, :repayment,
 %{
   compounding: :annually,
   principal: {:money, :EUR, 200_000},
   rate: {:percent, 3.5},
   years: {:number, 25}
 }}
```

### `stated_interest_rate`

A loan that says what its percentage is.

* **English** — `loan €200,000 interest (rate |)3.5% 25 years`.

* **German** — `Kredit 200.000 € (Zinssatz|Zins) 3,5 % 25 Jahre`.

* **French** — `prêt 200 000 € (taux d'intérêt|intérêt) 3,5 % 25 ans`.

* **Spanish** — `préstamo 200.000 € (tipo de interés|interés) 3,5 % 25 años`.

* **Italian** — `prestito 200.000 € (tasso di interesse|interessi) 3,5% 25 anni`.

* **Japanese** — `ローン€200,000 金利3.5% 25年`.

```elixir
{:finance, :repayment,
 %{
   compounding: :annually,
   principal: {:money, :EUR, 200_000},
   rate: {:percent, 3.5},
   years: {:number, 25}
 }}
```

### `linked_tax_added`

An amount and a tax whose rate is said after its name.

* **English** — `€100 (+|plus) VAT (of|at) 20%`.

* **German** — `100 € (+|plus|zzgl.) MwSt von 20 %`.

* **French** — `100 € (+|plus) TVA de 20 %`.

* **Spanish** — `100 € (+|más) IVA del 20 %`.

* **Italian** — `100 € (+|più) IVA (del|al) 20%`.

* **Japanese** — `100ユーロに(消費税20%|20%の消費税)[を足す]`.

```elixir
{:add, {:money, :EUR, 100}, {:percent, 20}}
```

## World

The clocks of other places, the sun and the moon.

### `zone_difference`

How far apart the clocks of two places are.

* **English** — `time difference between London and Tokyo`; `[how many] hours between London and Tokyo[?]`.

* **German** — `(Zeitunterschied|Zeitverschiebung) zwischen London und Tokio`; `wie viele Stunden zwischen London und Tokio`.

* **French** — `décalage [horaire] entre Londres et Tokyo`.

* **Spanish** — `diferencia horaria entre Londres y Tokio`.

* **Italian** — `(differenza oraria|differenza di fuso orario) tra Londra e Tokyo`.

* **Japanese** — `ロンドンと東京の時差[は何時間][？]`.

```elixir
{:zone_difference, "Europe/London", "Asia/Tokyo"}
```

### `time_there`

What a time in one place is in another.

* **English** — `3pm in London (is what time in|to|in) Tokyo`; `3pm London [time] (in|to) Tokyo`; `what time is it in Tokyo when it's 3pm in London[?]`; `when it's 3pm in London, what time is it in Tokyo[?]`.

* **German** — `15 Uhr in London ist wie viel Uhr in Tokio[?]`; `15 Uhr Londoner Zeit in Tokio`; `wie viel Uhr ist es in Tokio, wenn es in London 15 Uhr ist[?]`.

* **French** — `15 h à Londres, quelle heure à Tokyo`; `15:00 heure de Londres à Tokyo`; `quelle heure est-il à Tokyo quand il est 15 h à Londres`.

* **Spanish** — `las 15:00 en Londres son qué hora en Tokio`; `15:00 hora de Londres en Tokio`; `qué hora es en Tokio cuando son las 15:00 en Londres`.

* **Italian** — `15:00 ora di Londra a Tokyo`; `che ore sono a Tokyo quando sono le 15:00 a Londra`.

* **Japanese** — `ロンドンの15時は東京で何時[ですか]`; `ロンドン時間の15時を東京で`; `ロンドンが15時のとき東京は何時`.

```elixir
{:convert, {:in_zone, {:time, 15, 0, 0}, "Europe/London"}, {:zone, "Asia/Tokyo"}}
```

### `time_there_asked`

What the time is now in another place.

* **English** — `[current] time in Tokyo`; `what time is it in Tokyo[?]`; `Tokyo time`.

* **German** — `Uhrzeit in Tokio`; `wie viel Uhr ist es in Tokio[?]`.

* **French** — `heure à Tokyo`; `quelle heure est-il à Tokyo`.

* **Spanish** — `hora en Tokio`; `qué hora es en Tokio`.

* **Italian** — `ora a Tokyo`; `che ore sono a Tokyo`.

* **Japanese** — `東京の時刻`; `東京は[今]何時[ですか][？]`.

```elixir
{:convert, :now, {:zone, "Asia/Tokyo"}}
```

### `clock_in_a_state`

What time it is in a state that has one time zone.

* **English** — `time in California`.

* **German** — `Uhrzeit in Kalifornien`.

* **French** — `heure en Californie`.

* **Spanish** — `hora en California`.

* **Italian** — `ora in California`.

* **Japanese** — `カリフォルニア州の時刻`.

```elixir
{:convert, :now, {:zone, "America/Los_Angeles"}}
```

### `time_in_a_smaller_city`

What time it is in a city that no time zone is named for.

* **English** — `[current] time in Nice`; `what time is it in Nice[?]`; `Nice time`.

* **German** — `Uhrzeit in Nizza`.

* **French** — `heure à Nice`; `quelle heure est-il à Nice`.

* **Spanish** — `hora en Niza`.

* **Italian** — `ora a Nizza`.

* **Japanese** — `ニースの時刻`; `ニースは[今]何時`.

```elixir
{:convert, :now, {:zone, "Europe/Paris"}}
```

### `time_in_a_city_of_a_state`

What time it is in a city whose state or country is beside it.

* **English** — `time in Granada[,] Spain`.

* **German** — `Uhrzeit in Granada, Spanien`.

* **French** — `heure à Grenade, Espagne`.

* **Spanish** — `hora en Granada, España`.

* **Italian** — `ora a Granada, Spagna`.

* **Japanese** — `スペインのグラナダの時刻`.

```elixir
{:convert, :now, {:zone, "Europe/Madrid"}}
```

### `time_there_in_a_smaller_city`

What a time in one place is in a city that no time zone is named for.

* **English** — `3pm London in Sapporo`; `3pm in London is what time in Sapporo`.

* **German** — `15 Uhr Londoner Zeit in Sapporo`.

* **French** — `15:00 heure de Londres à Sapporo`.

* **Spanish** — `15:00 hora de Londres en Sapporo`.

* **Italian** — `15:00 ora di Londra a Sapporo`.

* **Japanese** — `ロンドン時間の15時を札幌で`.

```elixir
{:convert, {:in_zone, {:time, 15, 0, 0}, "Europe/London"}, {:zone, "Asia/Tokyo"}}
```

### `time_in_one_of_several`

What time it is in a city whose name several have.

* **English** — `time in Springfield`; `3pm London in Springfield`.

* **German** — `Uhrzeit in Springfield`.

* **French** — `heure à Springfield`.

* **Spanish** — `hora en Springfield`.

* **Italian** — `ora a Springfield`.

* **Japanese** — `スプリングフィールドの時刻`.

```elixir
:refused
```

### `sunset_in_a_city`

When the sun sets in a city that has the time zone of another.

* **English** — `sunset in Munich on June 1, 2027`.

* **German** — `Sonnenuntergang in München am 1. Juni 2027`.

* **French** — `coucher du soleil à Munich le 1er juin 2027`.

* **Spanish** — `puesta del sol en Múnich el 1 de junio de 2027`.

* **Italian** — `tramonto a Monaco di Baviera il 1 giugno 2027`.

* **Japanese** — `2027年6月1日 ミュンヘンの日の入り`.

```elixir
{:sky, :sunset, {:date, 2027, 6, 1}, {:point, {11.575, 48.1375}, "Europe/Berlin"}}
```

### `sunset_in_a_country`

When the sun sets in a country or a state, which has many sunsets.

* **English** — `sunset in (France|California)`.

* **German** — `Sonnenuntergang in (Frankreich|Kalifornien)`.

* **French** — `coucher du soleil en (France|Californie)`.

* **Spanish** — `puesta del sol en (Francia|California)`.

* **Italian** — `tramonto in (Francia|California)`.

* **Japanese** — `フランスの日の入り`.

```elixir
:refused
```

### `sunset_at_an_airport`

When the sun sets at an airport, which is written as its code.

* **English** — `sunset (in|at) MUC on June 1, 2027`.

* **German** — `Sonnenuntergang in MUC am 1. Juni 2027`.

* **French** — `coucher du soleil à MUC le 1er juin 2027`.

* **Spanish** — `puesta del sol en MUC el 1 de junio de 2027`.

* **Italian** — `tramonto a MUC il 1 giugno 2027`.

* **Japanese** — `2027年6月1日 MUCの日の入り`.

```elixir
{:sky, :sunset, {:date, 2027, 6, 1}, {:point, {11.7861, 48.3538}, "Europe/Berlin"}}
```

### `sunset_in_five_weeks`

When the sun sets on a day that is counted from today.

* **English** — `sunset in Munich (in 5 weeks|5 weeks from now)`; `sunset in 5 weeks in Munich`.

* **German** — `Sonnenuntergang in München in 5 Wochen`.

* **French** — `coucher du soleil à Munich dans 5 semaines`.

* **Spanish** — `puesta del sol en Múnich dentro de 5 semanas`.

* **Italian** — `tramonto a Monaco di Baviera tra 5 settimane`.

* **Japanese** — `5週間後のミュンヘンの日の入り`.

```elixir
{:sky, :sunset, {:add, {:relative, :day, 0}, {:quantity, 5, "week"}},
 {:point, {11.575, 48.1375}, "Europe/Berlin"}}
```

### `sunset_two_days_ago`

When the sun set on a day that is past.

* **English** — `sunset in Munich 2 days ago`.

* **German** — `Sonnenuntergang in München vor 2 Tagen`.

* **French** — `coucher du soleil à Munich il y a 2 jours`.

* **Spanish** — `puesta del sol en Múnich hace 2 días`.

* **Italian** — `tramonto a Monaco di Baviera 2 giorni fa`.

* **Japanese** — `2日前のミュンヘンの日の入り`.

```elixir
{:sky, :sunset, {:sub, {:relative, :day, 0}, {:quantity, 2, "day"}},
 {:point, {11.575, 48.1375}, "Europe/Berlin"}}
```

### `sunset_after_a_day`

When the sun sets on a day that is counted from another.

* **English** — `sunset in Munich 2 days after June 1, 2027`.

* **German** — `Sonnenuntergang in München 2 Tage nach dem 1. Juni 2027`.

* **French** — `coucher du soleil à Munich 2 jours après le 1er juin 2027`.

* **Spanish** — `puesta del sol en Múnich 2 días después del 1 de junio de 2027`.

* **Italian** — `tramonto a Monaco di Baviera 2 giorni dopo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の2日後のミュンヘンの日の入り`.

```elixir
{:sky, :sunset, {:add, {:date, 2027, 6, 1}, {:quantity, 2, "day"}},
 {:point, {11.575, 48.1375}, "Europe/Berlin"}}
```

### `sunset_in_two_cities`

When the sun sets in each of two cities.

* **English** — `sunset in Berlin and Tokyo on June 1, 2027`.

* **German** — `Sonnenuntergang in Berlin und Tokio am 1. Juni 2027`.

* **French** — `coucher du soleil à Berlin et Tokyo le 1er juin 2027`.

* **Spanish** — `puesta del sol en Berlín y Tokio el 1 de junio de 2027`.

* **Italian** — `tramonto a Berlino e Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日のベルリンと東京の日の入り`.

```elixir
{:together, {:sky, :sunset, {:date, 2027, 6, 1}, "Europe/Berlin"},
 {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
```

### `moon_phase_in_days`

What the moon looks like on a day that is counted from today.

* **English** — `moon phase in 5 days`.

* **German** — `Mondphase in 5 Tagen`.

* **French** — `phase de la lune dans 5 jours`.

* **Spanish** — `fase de la luna dentro de 5 días`.

* **Italian** — `fase della luna tra 5 giorni`.

* **Japanese** — `5日後の月の満ち欠け`.

```elixir
{:sky, :moon_phase, {:add, {:relative, :day, 0}, {:quantity, 5, "day"}}, nil}
```

### `full_moon_in_months`

When the moon is next full after a day that is counted from today.

* **English** — `full moon in 2 months`.

* **German** — `Vollmond in 2 Monaten`.

* **French** — `pleine lune dans 2 mois`.

* **Spanish** — `luna llena dentro de 2 meses`.

* **Italian** — `luna piena tra 2 mesi`.

* **Japanese** — `2か月後の満月`.

```elixir
{:sky, :next_full_moon, {:add, {:relative, :day, 0}, {:quantity, 2, "month"}}, nil}
```

### `before_sunset`

A length of time before the sun sets, or after it rises.

* **English** — `(1|an) hour before [the] sunset in Munich`; `sunset in Munich - 1 hour`.

* **German** — `(1|eine) Stunde vor [dem] Sonnenuntergang in München`; `Sonnenuntergang in München - 1 Stunde`.

* **French** — `(1|une) heure avant le coucher du soleil à Munich`; `coucher du soleil à Munich - 1 heure`.

* **Spanish** — `(1|una) hora antes de la puesta del sol en Múnich`; `puesta del sol en Múnich - 1 hora`.

* **Italian** — `(1|un') ora prima del tramonto a Monaco di Baviera`; `tramonto a Monaco di Baviera - 1 ora`.

* **Japanese** — `ミュンヘンの日の入りの1時間前`; `ミュンヘンの日の入り - 1時間`.

```elixir
{:sub, {:sky, :sunset, nil, {:point, {11.575, 48.1375}, "Europe/Berlin"}}, {:quantity, 1, "hour"}}
```

### `after_sunrise_on_a_day`

A length of time after the sun rises on a day.

* **English** — `30 minutes after sunrise in Tokyo on June 1, 2027`; `sunrise in Tokyo on June 1, 2027 + 30 minutes`.

* **German** — `30 Minuten nach Sonnenaufgang in Tokio am 1. Juni 2027`.

* **French** — `30 minutes après le lever du soleil à Tokyo le 1er juin 2027`.

* **Spanish** — `30 minutos después del amanecer en Tokio el 1 de junio de 2027`.

* **Italian** — `30 minuti dopo l'alba a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京の日の出の30分後`.

```elixir
{:add, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"}, {:quantity, 30, "minute"}}
```

### `next_sunset`

When the sun next sets, which may be tomorrow.

* **English** — `[the] next sunset in Tokyo`.

* **German** — `nächster Sonnenuntergang in Tokio`.

* **French** — `[le] prochain coucher du soleil à Tokyo`.

* **Spanish** — `[la] próxima puesta del sol en Tokio`.

* **Italian** — `[il] prossimo tramonto a Tokyo`.

* **Japanese** — `東京の次の日の入り`.

```elixir
{:sky, :sunset, :next, "Asia/Tokyo"}
```

### `last_sunrise`

When the sun last rose, which may be yesterday.

* **English** — `[the] (last|previous) sunrise in Tokyo`.

* **German** — `letzter Sonnenaufgang in Tokio`.

* **French** — `[le] dernier lever du soleil à Tokyo`.

* **Spanish** — `último amanecer en Tokio`.

* **Italian** — `l'ultima alba a Tokyo`.

* **Japanese** — `東京の前回の日の出`.

```elixir
{:sky, :sunrise, :last, "Asia/Tokyo"}
```

### `before_next_sunset`

A length of time before the sun next sets.

* **English** — `1 hour before the next sunset in Tokyo`.

* **German** — `1 Stunde vor dem nächsten Sonnenuntergang in Tokio`.

* **French** — `1 heure avant le prochain coucher du soleil à Tokyo`.

* **Spanish** — `1 hora antes de la próxima puesta del sol en Tokio`.

* **Italian** — `1 ora prima del prossimo tramonto a Tokyo`.

* **Japanese** — `東京の次の日の入りの1時間前`.

```elixir
{:sub, {:sky, :sunset, :next, "Asia/Tokyo"}, {:quantity, 1, "hour"}}
```

### `until_sunset`

How long it is until the sun sets.

* **English** — `(how long|time) until sunset in Munich[?]`.

* **German** — `wie lange bis [zum] Sonnenuntergang in München`.

* **French** — `combien de temps jusqu'au coucher du soleil à Munich`.

* **Spanish** — `cuánto falta para la puesta del sol en Múnich`.

* **Italian** — `quanto manca al tramonto a Monaco di Baviera`.

* **Japanese** — not said: asked in a unit, `日の入りまで何分`.

```elixir
{:until, :length, {:sky, :sunset, nil, {:point, {11.575, 48.1375}, "Europe/Berlin"}}}
```

### `minutes_until_sunset`

How many minutes it is until the sun sets.

* **English** — `minutes until sunset in Munich`.

* **German** — `Minuten bis [zum] Sonnenuntergang in München`.

* **French** — `minutes jusqu'au coucher du soleil à Munich`.

* **Spanish** — `minutos hasta la puesta del sol en Múnich`.

* **Italian** — `minuti fino al tramonto a Monaco di Baviera`.

* **Japanese** — `ミュンヘンの日の入りまで何分`.

```elixir
{:until, "minute", {:sky, :sunset, nil, {:point, {11.575, 48.1375}, "Europe/Berlin"}}}
```

### `days_until_full_moon`

How many days it is until the moon is next full.

* **English** — `days until [the next] full moon`.

* **German** — `Tage bis [zum] Vollmond`.

* **French** — `jours jusqu'à la [prochaine] pleine lune`.

* **Spanish** — `días hasta la [próxima] luna llena`.

* **Italian** — `giorni fino alla [prossima] luna piena`.

* **Japanese** — `満月まで[あと]何日`.

```elixir
{:until, "day", {:sky, :next_full_moon, nil, nil}}
```

### `before_full_moon`

The time that is some days before the moon is next full.

* **English** — `3 days before [the next] full moon`.

* **German** — `3 Tage vor [dem] Vollmond`.

* **French** — `3 jours avant la [prochaine] pleine lune`.

* **Spanish** — `3 días antes de la [próxima] luna llena`.

* **Italian** — `3 giorni prima della [prossima] luna piena`.

* **Japanese** — `満月の3日前`.

```elixir
{:sub, {:sky, :next_full_moon, nil, nil}, {:quantity, 3, "day"}}
```

### `days_before_sunset`

Some days before the sun sets, which is no one time.

* **English** — `2 days before sunset in Berlin`.

* **German** — `2 Tage vor Sonnenuntergang in Berlin`.

* **French** — `2 jours avant le coucher du soleil à Berlin`.

* **Spanish** — `2 días antes de la puesta del sol en Berlín`.

* **Italian** — `2 giorni prima del tramonto a Berlino`.

* **Japanese** — `ベルリンの日の入りの2日前`.

```elixir
:refused
```

### `how_long_until_time_there`

How long it is until a time in another place.

* **English** — `how long until 6 pm (Berlin|in Berlin)`.

* **German** — `wie lange bis 18 Uhr in Berlin`.

* **French** — `combien de temps jusqu'à 18 h à Berlin`.

* **Spanish** — `cuánto falta para las 18:00 en Berlín`.

* **Italian** — `quanto manca alle 18:00 a Berlino`.

* **Japanese** — not said: asked in a unit, `ベルリンの18時まで何時間`.

```elixir
{:until, :length, {:in_zone, {:time, 18, 0, 0}, "Europe/Berlin"}}
```

### `moon_next`

When the moon is next full or new.

* `{phase}` is a `choice`: `[:full, :new]`.

* **English** — where `phase` is `:full`, `next full moon`, `when is the next full moon[?]`; where `phase` is `:new`, `next new moon`.

* **German** — where `phase` is `:full`, `nächster Vollmond`, `wann ist [der nächste] Vollmond[?]`; where `phase` is `:new`, `nächster Neumond`.

* **French** — where `phase` is `:full`, `prochaine pleine lune`, `quand est la prochaine pleine lune`; where `phase` is `:new`, `prochaine nouvelle lune`.

* **Spanish** — where `phase` is `:full`, `próxima luna llena`, `cuándo es la próxima luna llena`; where `phase` is `:new`, `próxima luna nueva`.

* **Italian** — where `phase` is `:full`, `prossima luna piena`, `quando è la prossima luna piena`; where `phase` is `:new`, `prossima luna nuova`.

* **Japanese** — where `phase` is `:full`, `次の満月[はいつ][ですか]`; where `phase` is `:new`, `次の新月`.

```elixir
# where phase is :full
{:sky, :next_full_moon, nil, nil}

# where phase is :new
{:sky, :next_new_moon, nil, nil}
```

### `moon_last`

When the moon was last full or new.

* `{phase}` is a `choice`: `[:full, :new]`.

* **English** — where `phase` is `:full`, `last full moon`; where `phase` is `:new`, `last new moon`, `when was the last new moon[?]`.

* **German** — where `phase` is `:full`, `letzter Vollmond`; where `phase` is `:new`, `letzter Neumond`, `wann war der letzte Neumond[?]`.

* **French** — where `phase` is `:full`, `dernière pleine lune`; where `phase` is `:new`, `dernière nouvelle lune`.

* **Spanish** — where `phase` is `:full`, `última luna llena`; where `phase` is `:new`, `última luna nueva`.

* **Italian** — where `phase` is `:full`, `ultima luna piena`; where `phase` is `:new`, `ultima luna nuova`.

* **Japanese** — where `phase` is `:full`, `前回の満月`; where `phase` is `:new`, `前回の新月[はいつ]`.

```elixir
# where phase is :full
{:sky, :last_full_moon, nil, nil}

# where phase is :new
{:sky, :last_new_moon, nil, nil}
```

### `moon_in_month`

When the moon is full in a month.

* `{month}` is a `month`: `[2, 6]`.

* **English** — `full moon in {month}`.

* **German** — `Vollmond im {month}`.

* **French** — `pleine lune en {month}`.

* **Spanish** — `luna llena en {month}`.

* **Italian** — `luna piena (a|di) {month}`.

* **Japanese** — `{month}の満月`.

```elixir
{:sky, :next_full_moon, {:month, :nearest, {:slot, :month}}, nil}
```

### `moon_phases`

When the moon is next in one of its other phases.

* `{phase}` is a `choice`: `[:waxing_crescent, :first_quarter, :waxing_gibbous, :waning_gibbous, :last_quarter, :waning_crescent]`.

* **English** — where `phase` is `:waxing_crescent`, `[next] waxing crescent`; where `phase` is `:first_quarter`, `[next] first quarter moon`; where `phase` is `:waxing_gibbous`, `[next] waxing gibbous moon`; where `phase` is `:waning_gibbous`, `[next] waning gibbous moon`; where `phase` is `:last_quarter`, `[next] last quarter moon`; where `phase` is `:waning_crescent`, `[next] waning crescent`.

* **German** — where `phase` is `:waxing_crescent`, `[nächste] zunehmende Mondsichel`; where `phase` is `:first_quarter`, `[nächster] zunehmender Halbmond`; where `phase` is `:waxing_gibbous`, `[nächster] zunehmender Dreiviertelmond`; where `phase` is `:waning_gibbous`, `[nächster] abnehmender Dreiviertelmond`; where `phase` is `:last_quarter`, `[nächster] abnehmender Halbmond`; where `phase` is `:waning_crescent`, `[nächste] abnehmende Mondsichel`.

* **French** — where `phase` is `:waxing_crescent`, `[prochain] premier croissant de lune`; where `phase` is `:first_quarter`, `[prochain] premier quartier de lune`; where `phase` is `:waxing_gibbous`, `[prochaine] lune gibbeuse croissante`; where `phase` is `:waning_gibbous`, `[prochaine] lune gibbeuse décroissante`; where `phase` is `:last_quarter`, `[prochain] dernier quartier de lune`; where `phase` is `:waning_crescent`, `[prochain] dernier croissant de lune`.

* **Spanish** — where `phase` is `:waxing_crescent`, `[próxima] luna creciente`; where `phase` is `:first_quarter`, `[próximo] cuarto creciente`; where `phase` is `:waxing_gibbous`, `[próxima] luna gibosa creciente`; where `phase` is `:waning_gibbous`, `[próxima] luna gibosa menguante`; where `phase` is `:last_quarter`, `[próximo] cuarto menguante`; where `phase` is `:waning_crescent`, `[próxima] luna menguante`.

* **Italian** — where `phase` is `:waxing_crescent`, `[prossima] luna crescente`; where `phase` is `:first_quarter`, `[prossimo] primo quarto`; where `phase` is `:waxing_gibbous`, `[prossima] luna gibbosa crescente`; where `phase` is `:waning_gibbous`, `[prossima] luna gibbosa calante`; where `phase` is `:last_quarter`, `[prossimo] ultimo quarto`; where `phase` is `:waning_crescent`, `[prossima] luna calante`.

* **Japanese** — where `phase` is `:waxing_crescent`, `[次の]三日月`; where `phase` is `:first_quarter`, `[次の]上弦の月`; where `phase` is `:waxing_gibbous`, `[次の]十三夜月`; where `phase` is `:waning_gibbous`, `[次の]十六夜月`; where `phase` is `:last_quarter`, `[次の]下弦の月`; where `phase` is `:waning_crescent`, `[次の]有明月`.

```elixir
# where phase is :waxing_crescent
{:sky, :next_waxing_crescent, nil, nil}

# where phase is :first_quarter
{:sky, :next_first_quarter, nil, nil}

# where phase is :waxing_gibbous
{:sky, :next_waxing_gibbous, nil, nil}

# where phase is :waning_gibbous
{:sky, :next_waning_gibbous, nil, nil}

# where phase is :last_quarter
{:sky, :next_last_quarter, nil, nil}

# where phase is :waning_crescent
{:sky, :next_waning_crescent, nil, nil}
```

### `moon_in_year`

When the moon is first full in a year.

* `{year}` is a `year`: `[2027]`.

* **English** — `full moon [in] {year}`.

* **German** — `Vollmond {year}`.

* **French** — `pleine lune [en] {year}`.

* **Spanish** — `luna llena [en] {year}`.

* **Italian** — `luna piena {year}`.

* **Japanese** — `{year}年の満月`.

```elixir
{:sky, :next_full_moon, {:year, {:slot, :year}}, nil}
```

### `solstices`

When the sun is next at a solstice or an equinox.

* `{season}` is a `choice`: `[:spring, :summer, :autumn, :winter]`.

* **English** — where `season` is `:spring`, `[next] spring equinox`; where `season` is `:summer`, `[next] summer solstice`; where `season` is `:autumn`, `[next] (autumn|fall) equinox`; where `season` is `:winter`, `[next] winter solstice`.

* **German** — where `season` is `:spring`, `[nächste] Frühlings-Tagundnachtgleiche`; where `season` is `:summer`, `[nächste] Sommersonnenwende`; where `season` is `:autumn`, `[nächste] Herbst-Tagundnachtgleiche`; where `season` is `:winter`, `[nächste] Wintersonnenwende`.

* **French** — where `season` is `:spring`, `[prochain] équinoxe de printemps`; where `season` is `:summer`, `[prochain] solstice d'été`; where `season` is `:autumn`, `[prochain] équinoxe d'automne`; where `season` is `:winter`, `[prochain] solstice d'hiver`.

* **Spanish** — where `season` is `:spring`, `[próximo] equinoccio de primavera`; where `season` is `:summer`, `[próximo] solsticio de verano`; where `season` is `:autumn`, `[próximo] equinoccio de otoño`; where `season` is `:winter`, `[próximo] solsticio de invierno`.

* **Italian** — where `season` is `:spring`, `[prossimo] equinozio di primavera`; where `season` is `:summer`, `[prossimo] solstizio d'estate`; where `season` is `:autumn`, `[prossimo] equinozio d'autunno`; where `season` is `:winter`, `[prossimo] solstizio d'inverno`.

* **Japanese** — where `season` is `:spring`, `[次の]春分`; where `season` is `:summer`, `[次の]夏至`; where `season` is `:autumn`, `[次の]秋分`; where `season` is `:winter`, `[次の]冬至`.

```elixir
# where season is :spring
{:sky, :next_march_equinox, nil, nil}

# where season is :summer
{:sky, :next_june_solstice, nil, nil}

# where season is :autumn
{:sky, :next_september_equinox, nil, nil}

# where season is :winter
{:sky, :next_december_solstice, nil, nil}
```

### `solstices_in_year`

When the sun is at a solstice or an equinox in a year.

* `{season}` is a `choice`: `[:spring, :summer, :autumn, :winter]`.

* `{year}` is a `year`: `[2027]`.

* **English** — where `season` is `:spring`, `spring equinox {year}`; where `season` is `:summer`, `summer solstice {year}`; where `season` is `:autumn`, `(autumn|fall) equinox {year}`; where `season` is `:winter`, `winter solstice {year}`.

* **German** — where `season` is `:spring`, `Frühlings-Tagundnachtgleiche {year}`; where `season` is `:summer`, `Sommersonnenwende {year}`; where `season` is `:autumn`, `Herbst-Tagundnachtgleiche {year}`; where `season` is `:winter`, `Wintersonnenwende {year}`.

* **French** — where `season` is `:spring`, `équinoxe de printemps {year}`; where `season` is `:summer`, `solstice d'été {year}`; where `season` is `:autumn`, `équinoxe d'automne {year}`; where `season` is `:winter`, `solstice d'hiver {year}`.

* **Spanish** — where `season` is `:spring`, `equinoccio de primavera {year}`; where `season` is `:summer`, `solsticio de verano {year}`; where `season` is `:autumn`, `equinoccio de otoño {year}`; where `season` is `:winter`, `solsticio de invierno {year}`.

* **Italian** — where `season` is `:spring`, `equinozio di primavera {year}`; where `season` is `:summer`, `solstizio d'estate {year}`; where `season` is `:autumn`, `equinozio d'autunno {year}`; where `season` is `:winter`, `solstizio d'inverno {year}`.

* **Japanese** — where `season` is `:spring`, `{year}年の春分`; where `season` is `:summer`, `{year}年の夏至`; where `season` is `:autumn`, `{year}年の秋分`; where `season` is `:winter`, `{year}年の冬至`.

```elixir
# where season is :spring
{:sky, :next_march_equinox, {:year, {:slot, :year}}, nil}

# where season is :summer
{:sky, :next_june_solstice, {:year, {:slot, :year}}, nil}

# where season is :autumn
{:sky, :next_september_equinox, {:year, {:slot, :year}}, nil}

# where season is :winter
{:sky, :next_december_solstice, {:year, {:slot, :year}}, nil}
```

### `solstice_beside_now`

The solstice or the equinox that is next, or was last.

* `{side}` is a `choice`: `[:solstice, :equinox, :last_solstice, :last_equinox]`.

* **English** — where `side` is `:solstice`, `next solstice`; where `side` is `:equinox`, `next equinox`; where `side` is `:last_solstice`, `last solstice`; where `side` is `:last_equinox`, `last equinox`.

* **German** — where `side` is `:solstice`, `nächste Sonnenwende`; where `side` is `:equinox`, `nächste Tagundnachtgleiche`; where `side` is `:last_solstice`, `letzte Sonnenwende`; where `side` is `:last_equinox`, `letzte Tagundnachtgleiche`.

* **French** — where `side` is `:solstice`, `prochain solstice`; where `side` is `:equinox`, `prochain équinoxe`; where `side` is `:last_solstice`, `dernier solstice`; where `side` is `:last_equinox`, `dernier équinoxe`.

* **Spanish** — where `side` is `:solstice`, `próximo solsticio`; where `side` is `:equinox`, `próximo equinoccio`; where `side` is `:last_solstice`, `último solsticio`; where `side` is `:last_equinox`, `último equinoccio`.

* **Italian** — where `side` is `:solstice`, `prossimo solstizio`; where `side` is `:equinox`, `prossimo equinozio`; where `side` is `:last_solstice`, `ultimo solstizio`; where `side` is `:last_equinox`, `ultimo equinozio`.

* **Japanese** — where `side` is `:solstice`, `次の至点`; where `side` is `:equinox`, `次の分点`; where `side` is `:last_solstice`, `前回の至点`; where `side` is `:last_equinox`, `前回の分点`.

```elixir
# where side is :solstice
{:sky, :next_solstice, nil, nil}

# where side is :equinox
{:sky, :next_equinox, nil, nil}

# where side is :last_solstice
{:sky, :last_solstice, nil, nil}

# where side is :last_equinox
{:sky, :last_equinox, nil, nil}
```

### `solstice_there`

A solstice named for the season it begins in a place south of the equator.

* **English** — `winter solstice in Sydney`.

* **German** — `Wintersonnenwende in Sydney`.

* **French** — `solstice d'hiver à Sydney`.

* **Spanish** — `solsticio de invierno en Sídney`.

* **Italian** — `solstizio d'inverno a Sydney`.

* **Japanese** — `シドニーの冬至`.

```elixir
{:convert, {:sky, :next_june_solstice, nil, nil}, {:zone, "Australia/Sydney"}}
```

### `days_until_solstice`

How many days it is until a solstice.

* **English** — `days until [the] winter solstice`.

* **German** — `Tage bis zur Wintersonnenwende`.

* **French** — `jours jusqu'au solstice d'hiver`.

* **Spanish** — `días hasta el solsticio de invierno`.

* **Italian** — `giorni fino al solstizio d'inverno`.

* **Japanese** — `冬至まで何日`.

```elixir
{:until, "day", {:sky, :next_december_solstice, nil, nil}}
```

### `sunset_on_full_moon`

When the sun sets on the day that the moon is next full.

* **English** — `sunset in Tokyo on the next full moon`.

* **German** — `Sonnenuntergang in Tokio am nächsten Vollmond`.

* **French** — `coucher du soleil à Tokyo à la prochaine pleine lune`.

* **Spanish** — `puesta del sol en Tokio en la próxima luna llena`.

* **Italian** — `tramonto a Tokyo alla prossima luna piena`.

* **Japanese** — `次の満月の東京の日の入り`.

```elixir
{:sky, :sunset, {:sky, :next_full_moon, nil, nil}, "Asia/Tokyo"}
```

### `sunset_on_solstice`

When the sun sets on the day of a solstice.

* **English** — `sunset in Tokyo on the summer solstice`.

* **German** — `Sonnenuntergang in Tokio (zur|am Tag der) Sommersonnenwende`.

* **French** — `coucher du soleil à Tokyo au solstice d'été`.

* **Spanish** — `puesta del sol en Tokio en el solsticio de verano`.

* **Italian** — `tramonto a Tokyo al solstizio d'estate`.

* **Japanese** — `夏至の東京の日の入り`.

```elixir
{:sky, :sunset, {:sky, :next_june_solstice, nil, nil}, "Asia/Tokyo"}
```

### `days_between_phases`

How many days it is from one phase of the moon to the first of another after it.

* **English** — `days between the next new moon and the next full moon`.

* **German** — `Tage zwischen dem nächsten Neumond und dem nächsten Vollmond`.

* **French** — `jours entre la prochaine nouvelle lune et la prochaine pleine lune`.

* **Spanish** — `días entre la próxima luna nueva y la próxima luna llena`.

* **Italian** — `giorni tra la prossima luna nuova e la prossima luna piena`.

* **Japanese** — `次の新月から次の満月まで何日`.

```elixir
{:convert, {:span, {:sky, :next_new_moon, nil, nil}, {:sky, :next_full_moon, nil, nil}},
 {:unit, "day"}}
```

### `days_between_solstices`

How many days it is from an equinox to the first solstice after it.

* **English** — `days between the spring equinox and the summer solstice`.

* **German** — `Tage zwischen der Frühlings-Tagundnachtgleiche und der Sommersonnenwende`.

* **French** — `jours entre l'équinoxe de printemps et le solstice d'été`.

* **Spanish** — `días entre el equinoccio de primavera y el solsticio de verano`.

* **Italian** — `giorni tra l'equinozio di primavera e il solstizio d'estate`.

* **Japanese** — `春分から夏至まで何日`.

```elixir
{:convert, {:span, {:sky, :next_march_equinox, nil, nil}, {:sky, :next_june_solstice, nil, nil}},
 {:unit, "day"}}
```

### `golden_hour`

The hours before the sun sets, from when it is six degrees high.

* **English** — `golden hour in Tokyo on June 1, 2027`.

* **German** — `goldene Stunde in Tokio am 1. Juni 2027`.

* **French** — `heure dorée à Tokyo le 1er juin 2027`.

* **Spanish** — `hora dorada en Tokio el 1 de junio de 2027`.

* **Italian** — `ora dorata a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京のゴールデンアワー`.

```elixir
{:sky, :golden_hour, {:date, 2027, 6, 1}, "Asia/Tokyo"}
```

### `morning_golden_hour`

The hours after the sun rises, until it is six degrees high.

* **English** — `morning golden hour in Tokyo on June 1, 2027`.

* **German** — `(goldene Stunde am Morgen|morgendliche goldene Stunde) in Tokio am 1. Juni 2027`.

* **French** — `heure dorée du matin à Tokyo le 1er juin 2027`.

* **Spanish** — `hora dorada de la mañana en Tokio el 1 de junio de 2027`.

* **Italian** — `ora dorata del mattino a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京の朝のゴールデンアワー`.

```elixir
{:sky, :morning_golden_hour, {:date, 2027, 6, 1}, "Asia/Tokyo"}
```

### `every_full_moon`

The day of every full moon.

* **English** — `every full moon`; `full moon every month`.

* **German** — `(jeden|bei jedem) Vollmond`.

* **French** — `chaque pleine lune`; `toutes les pleines lunes`.

* **Spanish** — `cada luna llena`; `todas las lunas llenas`.

* **Italian** — `ogni luna piena`; `tutte le lune piene`.

* **Japanese** — `毎月[の]満月`; `満月(ごと|のたびに)`.

```elixir
{:repeat, {1, "month"}, [phase: :full_moon], []}
```

### `every_other_full_moon_at_a_time`

Every other full moon, at a time.

* **English** — `every (other|second) full moon at 8pm`.

* **German** — `jeden zweiten Vollmond um 20 Uhr`.

* **French** — `toutes les (2|deux) pleines lunes à 20h`.

* **Spanish** — `cada dos lunas llenas a las 20:00`.

* **Italian** — `ogni due lune piene alle 20:00`.

* **Japanese** — not said: has no short way to count them.

```elixir
{:repeat, {2, "month"}, [phase: :full_moon], [at: {:time, 20, 0, 0}]}
```

### `full_moons_in_year`

The days of a year that the moon is full on.

* **English** — `full moons in 2028`.

* **German** — `Vollmonde [im Jahr ]2028`.

* **French** — `pleines lunes (en|de) 2028`.

* **Spanish** — `lunas llenas (en|de) 2028`.

* **Italian** — `lune piene (nel|del) 2028`.

* **Japanese** — `2028年の満月ごと`.

```elixir
{:repeat, {1, "month"}, [phase: :full_moon], [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
```

### `full_moons_of_a_month`

The days of one month of every year that the moon is full on.

* **English** — `every full moon in June`; `full moons in June`.

* **German** — `(jeden|jeder) Vollmond im Juni`.

* **French** — `chaque pleine lune (de|en) juin`.

* **Spanish** — `cada luna llena de junio`.

* **Italian** — `ogni luna piena di giugno`.

* **Japanese** — `毎年6月の満月`.

```elixir
{:repeat, {1, "month"}, [phase: :full_moon, months: [6]], []}
```

### `two_phases`

The days of two phases of the moon, whenever they are.

* **English** — `every full moon and new moon`.

* **German** — `jeden Vollmond und Neumond`.

* **French** — `chaque pleine lune et nouvelle lune`.

* **Spanish** — `cada luna llena y luna nueva`.

* **Italian** — `ogni luna piena e luna nuova`.

* **Japanese** — `満月と新月ごと`; `毎月の満月と新月`.

```elixir
{:repeat, {1, "month"}, [any: [[phase: :full_moon], [phase: :new_moon]]], []}
```

### `every_monday_at_sunset`

A day of every week at the time that the sun sets on it in a place.

* **English** — `every Monday at sunset in Tokyo`; `sunset every Monday in Tokyo`; `sunset on Mondays in Tokyo`.

* **German** — `jeden Montag bei Sonnenuntergang in Tokio`.

* **French** — `chaque lundi au coucher du soleil à Tokyo`.

* **Spanish** — `cada lunes al atardecer en Tokio`.

* **Italian** — `ogni lunedì al tramonto a Tokyo`.

* **Japanese** — `毎週月曜日の東京の日の入り`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 1]],
 [at: {:sky, :sunset, nil, "Asia/Tokyo"}, zone: "Asia/Tokyo"]}
```

### `golden_hour_every_saturday`

The hours of low sun on a day of every week.

* **English** — `golden hour in Tokyo every Saturday`.

* **German** — `goldene Stunde in Tokio jeden Samstag`.

* **French** — `heure dorée à Tokyo chaque samedi`.

* **Spanish** — `hora dorada en Tokio cada sábado`.

* **Italian** — `ora dorata a Tokyo ogni sabato`.

* **Japanese** — `毎週土曜日の東京のゴールデンアワー`.

```elixir
{:repeat, {1, "week"}, [weekdays: [nil: 6]],
 [during: {:sky, :golden_hour, nil, "Asia/Tokyo"}, zone: "Asia/Tokyo"]}
```

### `sunset_every_full_moon`

When the sun sets in a place on the day of every full moon.

* **English** — `sunset in Tokyo every full moon`.

* **German** — `Sonnenuntergang in Tokio bei jedem Vollmond`.

* **French** — `coucher du soleil à Tokyo chaque pleine lune`.

* **Spanish** — `puesta de sol en Tokio cada luna llena`.

* **Italian** — `tramonto a Tokyo ogni luna piena`.

* **Japanese** — `満月ごとの東京の日の入り`.

```elixir
{:repeat, {1, "month"}, [phase: :full_moon],
 [at: {:sky, :sunset, nil, "Asia/Tokyo"}, zone: "Asia/Tokyo"]}
```

### `how_many_full_moons`

How many full moons a year has.

* **English** — `how many full moons in 2028`.

* **German** — `wie viele Vollmonde [im Jahr ]2028`.

* **French** — `combien de pleines lunes en 2028`.

* **Spanish** — `cuántas lunas llenas en 2028`.

* **Italian** — `quante lune piene nel 2028`.

* **Japanese** — `2028年の満月は何回`.

```elixir
{:phases_between, :full_moon, {:year, 2028}, {:year, 2028}}
```

### `last_full_moon_of_year`

The last time in a year that the moon is full.

* **English** — `last full moon (of|in) 2028`.

* **German** — `letzter Vollmond [des Jahres ]2028`.

* **French** — `dernière pleine lune de 2028`.

* **Spanish** — `última luna llena de 2028`.

* **Italian** — `ultima luna piena del 2028`.

* **Japanese** — `2028年の最後の満月`.

```elixir
{:sky, :last_full_moon, {:year, 2028}, nil}
```

### `every_solstice`

The day of a solstice in every year.

* **English** — `every summer solstice`; `summer solstice every year`.

* **German** — `jede Sommersonnenwende`.

* **French** — `chaque solstice d'été`.

* **Spanish** — `cada solsticio de verano`.

* **Italian** — `ogni solstizio d'estate`.

* **Japanese** — `毎年[の]夏至`.

```elixir
{:repeat, {1, "year"}, [phase: :june_solstice], []}
```

### `daylight`

How long the sun is up on a day.

* **English** — `(day length|[hours of] daylight) in Tokyo on June 1, 2027`.

* **German** — `Tageslänge in Tokio am 1. Juni 2027`.

* **French** — `durée du jour à Tokyo le 1er juin 2027`.

* **Spanish** — `(duración del día|horas de luz) en Tokio el 1 de junio de 2027`.

* **Italian** — `(durata del giorno|ore di luce) a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京の(昼の長さ|日の長さ)`.

```elixir
{:sky, :daylight, {:date, 2027, 6, 1}, "Asia/Tokyo"}
```

### `sunset_in_a_city_of_a_state`

When the sun sets in a city whose state or country is beside it.

* **English** — `sunset in Portland, (Oregon|OR) on June 1, 2027`.

* **German** — `Sonnenuntergang in Portland, Oregon am 1. Juni 2027`.

* **French** — `coucher du soleil à Portland, Oregon le 1er juin 2027`.

* **Spanish** — `puesta del sol en Portland, Oregón el 1 de junio de 2027`.

* **Italian** — `tramonto a Portland, Oregon il 1 giugno 2027`.

* **Japanese** — `2027年6月1日 オレゴン州ポートランドの日の入り`.

```elixir
{:sky, :sunset, {:date, 2027, 6, 1}, {:point, {-122.6792, 45.515}, "America/Los_Angeles"}}
```

### `sunset_in_no_such_state`

When the sun sets in a city that the state beside it does not have.

* **English** — `sunset in Portland, Texas`.

* **German** — `Sonnenuntergang in Portland, Texas`.

* **French** — `coucher du soleil à Portland, Texas`.

* **Spanish** — `puesta del sol en Portland, Texas`.

* **Italian** — `tramonto a Portland, Texas`.

* **Japanese** — `テキサス州ポートランドの日の入り`.

```elixir
:refused
```

### `sunset_in_one_of_several`

When the sun sets in a city whose name several have.

* **English** — `sunset in Springfield`.

* **German** — `Sonnenuntergang in Springfield`.

* **French** — `coucher du soleil à Springfield`.

* **Spanish** — `puesta del sol en Springfield`.

* **Italian** — `tramonto a Springfield`.

* **Japanese** — `スプリングフィールドの日の入り`.

```elixir
:refused
```

### `sunset_on_another_clock`

When the sun sets in one place, on the clock of another.

* **English** — `sunset in Tokyo on June 1, 2027 in London time`.

* **German** — `Sonnenuntergang in Tokio am 1. Juni 2027 in London Zeit`.

* **French** — `coucher du soleil à Tokyo le 1er juin 2027 en heure de Londres`.

* **Spanish** — `puesta del sol en Tokio el 1 de junio de 2027 en hora de Londres`.

* **Italian** — `tramonto a Tokyo il 1 giugno 2027 in ora di Londra`.

* **Japanese** — `2027年6月1日の東京の日の入りをロンドン時間で`.

```elixir
{:convert, {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}, {:zone, "Europe/London"}}
```

### `from_sunrise_to_sunset`

How long the sun is up in a place on a day.

* **English** — `[time] (from sunrise to|between sunrise and) sunset in Tokyo on June 1, 2027`; `sunset - sunrise in Tokyo on June 1, 2027`.

* **German** — `von Sonnenaufgang bis Sonnenuntergang in Tokio am 1. Juni 2027`; `Zeit zwischen Sonnenaufgang und Sonnenuntergang in Tokio am 1. Juni 2027`.

* **French** — `du lever [du soleil] au coucher du soleil à Tokyo le 1er juin 2027`; `temps entre le lever [du soleil] et le coucher du soleil à Tokyo le 1er juin 2027`.

* **Spanish** — `del amanecer al atardecer en Tokio el 1 de junio de 2027`; `tiempo entre el amanecer y el atardecer en Tokio el 1 de junio de 2027`.

* **Italian** — `dall'alba al tramonto a Tokyo il 1 giugno 2027`; `tempo tra l'alba e il tramonto a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京の日の出から日の入りまで[の時間]`.

```elixir
{:span, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"},
 {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
```

### `sunrise_and_sunset`

When the sun rises and when it sets, which are two answers.

* **English** — `sunrise and sunset in Tokyo on June 1, 2027`.

* **German** — `Sonnenaufgang und Sonnenuntergang in Tokio am 1. Juni 2027`.

* **French** — `lever [du soleil] et coucher du soleil à Tokyo le 1er juin 2027`.

* **Spanish** — `amanecer y atardecer en Tokio el 1 de junio de 2027`.

* **Italian** — `alba e tramonto a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京の日の出と日の入り`.

```elixir
{:together, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"},
 {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
```

### `sunset_less_sunrise`

How long the sun is up, with the place and the day said twice.

* **English** — `sunset in Tokyo on June 1, 2027 - sunrise in Tokyo on June 1, 2027`.

* **German** — `Sonnenuntergang in Tokio am 1. Juni 2027 - Sonnenaufgang in Tokio am 1. Juni 2027`.

* **French** — `coucher du soleil à Tokyo le 1er juin 2027 - lever du soleil à Tokyo le 1er juin 2027`.

* **Spanish** — `atardecer en Tokio el 1 de junio de 2027 - amanecer en Tokio el 1 de junio de 2027`.

* **Italian** — `tramonto a Tokyo il 1 giugno 2027 - alba a Tokyo il 1 giugno 2027`.

* **Japanese** — `2027年6月1日の東京の日の入り - 2027年6月1日の東京の日の出`.

```elixir
{:span, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"},
 {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
```

### `sunset_at_a_time`

A sunset with a time beside it, which it does not go by.

* **English** — `sunset in Tokyo on June 1, 2027 at 5pm`.

* **German** — `Sonnenuntergang in Tokio am 1. Juni 2027 um 17 Uhr`.

* **French** — `coucher du soleil à Tokyo le 1er juin 2027 à 17h`.

* **Spanish** — `puesta del sol en Tokio el 1 de junio de 2027 a las 17:00`.

* **Italian** — `tramonto a Tokyo il 1 giugno 2027 alle 17:00`.

* **Japanese** — `2027年6月1日17時の東京の日の入り`.

```elixir
:refused
```

### `daylight_and_more`

A length of time added to how long the sun is up.

* **English** — `day length in Tokyo on June 1, 2027 + 1 hour`.

* **German** — `Tageslänge in Tokio am 1. Juni 2027 + 1 Stunde`.

* **French** — `durée du jour à Tokyo le 1er juin 2027 + 1 heure`.

* **Spanish** — `duración del día en Tokio el 1 de junio de 2027 + 1 hora`.

* **Italian** — `durata del giorno a Tokyo il 1 giugno 2027 + 1 ora`.

* **Japanese** — `2027年6月1日の東京の昼の長さ + 1時間`.

```elixir
{:add, {:sky, :daylight, {:date, 2027, 6, 1}, "Asia/Tokyo"}, {:quantity, 1, "hour"}}
```

## Sheets

What depends on the lines above, the sky, and other calendars.

### `line_answer`

The answer of another line.

* **English** — `12 ⏎ 5 ⏎ @1 * 3`.

* **German** — `12 ⏎ 5 ⏎ @1 * 3`.

* **French** — `12 ⏎ 5 ⏎ @1 * 3`.

* **Spanish** — `12 ⏎ 5 ⏎ @1 * 3`.

* **Italian** — `12 ⏎ 5 ⏎ @1 * 3`.

* **Japanese** — `12 ⏎ 5 ⏎ @1 * 3`.

```elixir
{:mul, {:line, 1}, {:number, 3}}
```

### `declared_name`

A name that a line has declared.

* `{name}` is a `name`: `[:price]`.

* **English** — `{name} = 12 ⏎ {name} * 3`.

* **German** — `{name} = 12 ⏎ {name} * 3`.

* **French** — `{name} = 12 ⏎ {name} * 3`.

* **Spanish** — `{name} = 12 ⏎ {name} * 3`.

* **Italian** — `{name} = 12 ⏎ {name} * 3`.

* **Japanese** — `{name} = 12 ⏎ {name} * 3`.

```elixir
{:mul, {:variable, {:slot, {:name, :price}}}, {:number, 3}}
```

### `tax`

A sales tax on an amount, once a line has given its rate.

* `{money}` is a `money`: `[EUR: 300]`.

* **English** — `VAT = 20% ⏎ VAT on {money.main}`.

* **German** — `MwSt = 20 % ⏎ MwSt auf {money.main}`.

* **French** — `TVA = 20 % ⏎ TVA sur {money.main}`.

* **Spanish** — `IVA = 20 % ⏎ IVA sobre {money.main}`.

* **Italian** — `IVA = 20% ⏎ IVA su {money.main}`.

* **Japanese** — `消費税 = 20% ⏎ {money.main}の消費税`.

```elixir
{:on, {:tax, {:slot, {:name, :tax}}, nil}, {:slot, :money}}
```

### `total`

The lines above taken together.

* `{kind}` is a `choice`: `[:sum, :average, :median, :count, :minimum, :maximum]`.

* **English** — where `kind` is `:sum`, `10 ⏎ 20 ⏎ 60 ⏎ (total|sum|subtotal)`; where `kind` is `:average`, `10 ⏎ 20 ⏎ 60 ⏎ (average|mean)`; where `kind` is `:median`, `10 ⏎ 20 ⏎ 60 ⏎ median`; where `kind` is `:count`, `10 ⏎ 20 ⏎ 60 ⏎ count`; where `kind` is `:minimum`, `10 ⏎ 20 ⏎ 60 ⏎ (minimum|min|lowest|smallest)`; where `kind` is `:maximum`, `10 ⏎ 20 ⏎ 60 ⏎ (maximum|max|highest|largest)`.

* **German** — where `kind` is `:sum`, `10 ⏎ 20 ⏎ 60 ⏎ (Summe|Gesamt|Zwischensumme|Gesamtsumme)`; where `kind` is `:average`, `10 ⏎ 20 ⏎ 60 ⏎ (Durchschnitt|Mittelwert)`; where `kind` is `:median`, `10 ⏎ 20 ⏎ 60 ⏎ (Median|Zentralwert)`; where `kind` is `:count`, `10 ⏎ 20 ⏎ 60 ⏎ Anzahl`; where `kind` is `:minimum`, `10 ⏎ 20 ⏎ 60 ⏎ (Minimum|kleinster Wert)`; where `kind` is `:maximum`, `10 ⏎ 20 ⏎ 60 ⏎ (Maximum|größter Wert)`.

* **French** — where `kind` is `:sum`, `10 ⏎ 20 ⏎ 60 ⏎ (total|somme|sous-total)`; where `kind` is `:average`, `10 ⏎ 20 ⏎ 60 ⏎ moyenne`; where `kind` is `:median`, `10 ⏎ 20 ⏎ 60 ⏎ médiane`; where `kind` is `:count`, `10 ⏎ 20 ⏎ 60 ⏎ nombre`; where `kind` is `:minimum`, `10 ⏎ 20 ⏎ 60 ⏎ minimum`; where `kind` is `:maximum`, `10 ⏎ 20 ⏎ 60 ⏎ maximum`.

* **Spanish** — where `kind` is `:sum`, `10 ⏎ 20 ⏎ 60 ⏎ (total|suma|subtotal)`; where `kind` is `:average`, `10 ⏎ 20 ⏎ 60 ⏎ (promedio|media)`; where `kind` is `:median`, `10 ⏎ 20 ⏎ 60 ⏎ mediana`; where `kind` is `:count`, `10 ⏎ 20 ⏎ 60 ⏎ recuento`; where `kind` is `:minimum`, `10 ⏎ 20 ⏎ 60 ⏎ mínimo`; where `kind` is `:maximum`, `10 ⏎ 20 ⏎ 60 ⏎ máximo`.

* **Italian** — where `kind` is `:sum`, `10 ⏎ 20 ⏎ 60 ⏎ (totale|somma|subtotale)`; where `kind` is `:average`, `10 ⏎ 20 ⏎ 60 ⏎ media`; where `kind` is `:median`, `10 ⏎ 20 ⏎ 60 ⏎ mediana`; where `kind` is `:count`, `10 ⏎ 20 ⏎ 60 ⏎ conteggio`; where `kind` is `:minimum`, `10 ⏎ 20 ⏎ 60 ⏎ minimo`; where `kind` is `:maximum`, `10 ⏎ 20 ⏎ 60 ⏎ massimo`.

* **Japanese** — where `kind` is `:sum`, `10 ⏎ 20 ⏎ 60 ⏎ (合計|小計)`; where `kind` is `:average`, `10 ⏎ 20 ⏎ 60 ⏎ 平均`; where `kind` is `:median`, `10 ⏎ 20 ⏎ 60 ⏎ 中央値`; where `kind` is `:count`, `10 ⏎ 20 ⏎ 60 ⏎ (件数|個数)`; where `kind` is `:minimum`, `10 ⏎ 20 ⏎ 60 ⏎ (最小|最小値)`; where `kind` is `:maximum`, `10 ⏎ 20 ⏎ 60 ⏎ (最大|最大値)`.

```elixir
nil
```

### `sun`

When the sun or the moon rises or sets in a place, and when the sun is highest.

* `{event}` is a `choice`: `[:sunrise, :sunset, :moonrise, :moonset, :solar_noon]`.

* `{date}` is a `date`: `[{2027, 6, 21}]`.

* **English** — where `event` is `:sunrise`, `(sunrise|sunup|dawn) in Tokyo on {date.main}`; where `event` is `:sunset`, `(sunset|sundown) in Tokyo on {date.main}`; where `event` is `:moonrise`, `moonrise in Tokyo on {date.main}`; where `event` is `:moonset`, `moonset in Tokyo on {date.main}`; where `event` is `:solar_noon`, `solar noon in Tokyo on {date.main}`.

* **German** — where `event` is `:sunrise`, `Sonnenaufgang in Tokio am {date.main}`; where `event` is `:sunset`, `Sonnenuntergang in Tokio am {date.main}`; where `event` is `:moonrise`, `Mondaufgang in Tokio am {date.main}`; where `event` is `:moonset`, `Monduntergang in Tokio am {date.main}`; where `event` is `:solar_noon`, `(Sonnenhöchststand|wahrer Mittag) in Tokio am {date.main}`.

* **French** — where `event` is `:sunrise`, `lever (du|de) soleil à Tokyo le {date.main}`; where `event` is `:sunset`, `coucher (du|de) soleil à Tokyo le {date.main}`; where `event` is `:moonrise`, `lever de [la] lune à Tokyo le {date.main}`; where `event` is `:moonset`, `coucher de [la] lune à Tokyo le {date.main}`; where `event` is `:solar_noon`, `(midi solaire|midi vrai|culmination du soleil) à Tokyo le {date.main}`.

* **Spanish** — where `event` is `:sunrise`, `(amanecer|salida del sol) en Tokio el {date.main}`; where `event` is `:sunset`, `(atardecer|puesta del sol) en Tokio el {date.main}`; where `event` is `:moonrise`, `salida de la luna en Tokio el {date.main}`; where `event` is `:moonset`, `puesta de la luna en Tokio el {date.main}`; where `event` is `:solar_noon`, `(mediodía solar|culminación del sol) en Tokio el {date.main}`.

* **Italian** — where `event` is `:sunrise`, `(alba|sorgere del sole) a Tokyo {date.il}`; where `event` is `:sunset`, `(tramonto|tramonto del sole) a Tokyo {date.il}`; where `event` is `:moonrise`, `(sorgere|levata) della luna a Tokyo {date.il}`; where `event` is `:moonset`, `tramonto della luna a Tokyo {date.il}`; where `event` is `:solar_noon`, `(mezzogiorno solare|culminazione del sole) a Tokyo {date.il}`.

* **Japanese** — where `event` is `:sunrise`, `{date.main} 東京[の]日の出`; where `event` is `:sunset`, `{date.main} 東京[の](日の入り|日没)`; where `event` is `:moonrise`, `{date.main} 東京[の]月の出`; where `event` is `:moonset`, `{date.main} 東京[の]月の入り`; where `event` is `:solar_noon`, `{date.main} 東京[の]南中`.

```elixir
{:sky, {:slot, :event}, {:slot, :date}, "Asia/Tokyo"}
```

### `moon_phase`

What the moon looks like on a date.

* `{date}` is a `date`: `[{2026, 12, 24}]`.

* **English** — `(moon phase|phase of the moon) on {date.main}`.

* **German** — `Mondphase am {date.main}`.

* **French** — `phase (de la lune|lunaire) le {date.main}`.

* **Spanish** — `fase (lunar|de la luna) el {date.main}`.

* **Italian** — `fase (lunare|della luna) {date.il}`.

* **Japanese** — `{date.main}の月相`.

```elixir
{:sky, :moon_phase, {:slot, :date}, nil}
```

### `other_calendar`

A date in another calendar.

* `{calendar}` is a `choice`: `[Calendrical.Hebrew]`.

* `{date}` is a `date`: `[{2027, 6, 21}]`.

* **English** — `{date.main} in Hebrew`.

* **German** — `{date.main} (→|in) hebräisch`.

* **French** — `{date.main} en hébreu`.

* **Spanish** — `{date.main} en hebreo`.

* **Italian** — `{date.main} nel calendario ebraico`.

* **Japanese** — `{date.main}をユダヤ暦で`.

```elixir
{:convert, {:slot, :date}, {:calendar, {:slot, :calendar}}}
```

### `about_year`

A year that is not exact.

* `{year}` is a `year`: `[1955]`.

* **English** — `(circa|around|about) {year}`.

* **German** — `(circa|ca.|etwa|um) {year}`.

* **French** — `(circa|vers|environ) {year}`.

* **Spanish** — `(circa|hacia|alrededor de) {year}`.

* **Italian** — `(circa|verso il|intorno al) {year}`.

* **Japanese** — `{year}年(頃|ごろ)`; `約{year}年`.

```elixir
{:approximate, {:year, 1955}}
```

### `part_of_total`

A part of the lines above.

* **English** — `€50 ⏎ €30 ⏎ 10% of (total|the total)`; `€50 ⏎ €30 ⏎ what is 10% of the total`.

* **German** — `50 € ⏎ 30 € ⏎ 10 % (von|der|von der) Summe`.

* **French** — `50 € ⏎ 30 € ⏎ 10 % (de|du) total`.

* **Spanish** — `50 € ⏎ 30 € ⏎ 10 % (de|del) total`.

* **Italian** — `50 € ⏎ 30 € ⏎ 10% (di|del) totale`.

* **Japanese** — `€50 ⏎ €30 ⏎ 合計の10%`.

```elixir
{:of, {:percent, 10}, {:variable, {:slot, {:name, :total}}}}
```

### `total_and_more`

The lines above and a percentage more.

* **English** — `€50 ⏎ €30 ⏎ total (+|plus) 10%`.

* **German** — `50 € ⏎ 30 € ⏎ Summe (+|plus) 10 %`.

* **French** — `50 € ⏎ 30 € ⏎ total (+|plus) 10 %`.

* **Spanish** — `50 € ⏎ 30 € ⏎ total (+|más) 10 %`.

* **Italian** — `50 € ⏎ 30 € ⏎ totale (+|più) 10%`.

* **Japanese** — `€50 ⏎ €30 ⏎ 合計+10%`.

```elixir
{:add, {:variable, {:slot, {:name, :total}}}, {:percent, 10}}
```

### `total_divided`

The lines above divided.

* **English** — `€50 ⏎ €30 ⏎ total (/|divided by) 4`.

* **German** — `50 € ⏎ 30 € ⏎ Summe (/|geteilt durch) 4`.

* **French** — `50 € ⏎ 30 € ⏎ total (/|divisé par) 4`.

* **Spanish** — `50 € ⏎ 30 € ⏎ total (/|dividido entre|entre) 4`.

* **Italian** — `50 € ⏎ 30 € ⏎ totale (/|diviso|diviso per) 4`.

* **Japanese** — `€50 ⏎ €30 ⏎ 合計/4`; `€50 ⏎ €30 ⏎ 合計を4人で割る`.

```elixir
{:div, {:variable, {:slot, {:name, :total}}}, {:number, 4}}
```

### `amount_by_name`

An amount that a line has named, in a phrase for amounts.

* **English** — `budget = €80 ⏎ budget split 4 ways`; `budget = €80 ⏎ split budget (between|among) 4 people`; `budget = €80 ⏎ budget shared by 4 people`.

* **German** — `Budget = 80 € ⏎ Budget auf 4 Personen aufteilen`; `Budget = 80 € ⏎ Budget geteilt durch 4`.

* **French** — `budget = 80 € ⏎ (partager|diviser) budget entre 4 personnes`; `budget = 80 € ⏎ budget partagé entre 4 personnes`.

* **Spanish** — `presupuesto = 80 € ⏎ repartir presupuesto entre 4 personas`; `presupuesto = 80 € ⏎ presupuesto dividido entre 4`.

* **Italian** — `budget = 80 € ⏎ dividere budget tra 4 persone`; `budget = 80 € ⏎ budget diviso 4`.

* **Japanese** — `予算 = €80 ⏎ 予算を4人で割る`.

```elixir
{:div, {:variable, {:slot, {:name, :budget}}}, {:number, 4}}
```

### `date_by_name`

A date that a line has named, in a phrase for dates.

* **English** — `launch = June 5, 2027 ⏎ (days until|how many days until) launch`.

* **German** — `Start = 5. Juni 2027 ⏎ (Tage bis|wie viele Tage bis) Start`.

* **French** — `départ = 5 juin 2027 ⏎ (jours jusqu'à|combien de jours avant) départ`.

* **Spanish** — `salida = 5 de junio de 2027 ⏎ (días hasta|cuántos días hasta) salida`.

* **Italian** — `partenza = 5 giugno 2027 ⏎ (giorni fino a|quanti giorni fino a) partenza`.

* **Japanese** — `開始 = 2027年6月5日 ⏎ 開始まで何日`; `開始 = 2027年6月5日 ⏎ 開始まであと何日`.

```elixir
{:until, "day", {:variable, {:slot, {:name, :launch}}}}
```

### `time_by_name_there`

A time that a line has named, in a place, which is on the clock there.

* **English** — `meeting = 6pm ⏎ meeting (in |)Tokyo`.

* **German** — `Treffen = 18 Uhr ⏎ Treffen (in |)Tokio`.

* **French** — `réunion = 18:00 ⏎ réunion (à |)Tokyo`.

* **Spanish** — `reunión = 18:00 ⏎ reunión (en |)Tokio`.

* **Italian** — `riunione = 18:00 ⏎ riunione (a |)Tokyo`.

* **Japanese** — `会議 = 18時 ⏎ 東京の会議`.

```elixir
{:in_zone, {:variable, {:slot, {:name, :meeting}}}, "Asia/Tokyo"}
```

### `time_by_name_to_a_place`

A time that a line has named and that is in no place, converted to one.

* **English** — `meeting = 6pm ⏎ meeting to Tokyo`; `meeting = tomorrow at 6pm ⏎ meeting to Tokyo`.

* **German** — not said: `nach Tokio` is said of a journey.

* **French** — not said: the same word says where a time is.

* **Spanish** — not said: `a Tokio` is said of a journey.

* **Italian** — not said: `a Tokyo` is where the time is.

* **Japanese** — `会議 = 18時 ⏎ 会議を東京で`.

```elixir
:refused
```

### `moment_by_name_there`

The moment it is, by a name that a line has given it, on the clock of a place.

* **English** — `arrival = now ⏎ arrival (in|to) Tokyo`.

* **German** — `Ankunft = jetzt ⏎ Ankunft in Tokio`.

* **French** — `arrivée = maintenant ⏎ arrivée à Tokyo`.

* **Spanish** — `llegada = ahora ⏎ llegada en Tokio`.

* **Italian** — `arrivo = adesso ⏎ arrivo a Tokyo`.

* **Japanese** — `到着 = 今 ⏎ 到着を東京で`.

```elixir
{:convert, {:variable, {:slot, {:name, :arrival}}}, {:zone, "Asia/Tokyo"}}
```

### `name_of_a_unit`

A name that is a unit as well, after a number.

* **English** — `hours = 6.5 ⏎ 3 hours`.

* **German** — `Stunden = 6,5 ⏎ 3 Stunden`.

* **French** — `heures = 6,5 ⏎ 3 heures`.

* **Spanish** — `horas = 6,5 ⏎ 3 horas`.

* **Italian** — `ore = 6,5 ⏎ 3 ore`.

* **Japanese** — not said: writes its units without a space, and a name needs one.

```elixir
{:quantity, 3, "hour"}
```

### `nothing_to_add_to`

A name that no line has declared, with something added.

* **English** — `budget + 5`; `prev + 1`.

* **German** — `Budget + 5`.

* **French** — `budget + 5`.

* **Spanish** — `presupuesto + 5`.

* **Italian** — `budget + 5`.

* **Japanese** — `予算 + 5`.

```elixir
:refused
```

## Refused

Lines that have a number in them and no answer.

### `other_functions`

A function that is not worked out here.

* **English** — `cube root of 27`; `0x1F`; `2 pi`; `sine of 30`; `sin 30`; `absolute value of -5`.

* **German** — `Kubikwurzel aus 27`; `Sinus von 30`; `Betrag von -5`.

* **French** — `racine cubique de 27`; `sinus de 30`; `valeur absolue de -5`.

* **Spanish** — `raíz cúbica de 27`; `seno de 30`; `valor absoluto de -5`.

* **Italian** — `radice cubica di 27`; `seno di 30`; `valore assoluto di -5`.

* **Japanese** — `27の立方根`; `sin 30`; `-5の絶対値`.

```elixir
:refused
```

### `sums_not_made`

A number that is to be rounded, halved or written another way.

* **English** — `round 3.7`; `3.7 rounded`; `half 9`; `half $9`; `10 over 2`; `3 by 4`; `31 in hex`; `31 in binary`.

* **German** — `runde 3,7`; `3,7 gerundet`; `Hälfte 9`; `10 über 2`; `31 in hex`.

* **French** — `arrondir 3,7`; `3,7 arrondi`; `moitié 9`; `3 par 4`.

* **Spanish** — `redondear 3,7`; `3,7 redondeado`; `mitad 9`; `10 sobre 2`.

* **Italian** — `arrotondare 3,7`; `3,7 arrotondato`; `metà 9`.

* **Japanese** — `四捨五入 3.7`; `半分 9`.

```elixir
:refused
```

### `days_after_a_stretch`

Days counted from a part of a period, which is no one day.

* **English** — `10 days after mid-March`; `3 days before early June`; `middle of every month`; `every Monday until mid-June`; `every Monday at the end of the month`.

* **German** — `10 Tage nach Mitte März`; `Mitte jedes Monats`; `jeden Montag bis Mitte Juni`; `jeden Montag am Ende des Monats`.

* **French** — `10 jours après mi-mars`; `chaque lundi jusqu'à mi-juin`; `chaque lundi à la fin du mois`.

* **Spanish** — `10 días después de mediados de marzo`; `a mediados de cada mes`; `cada lunes hasta mediados de junio`.

* **Italian** — `10 giorni dopo metà marzo`; `a metà di ogni mese`; `ogni lunedì fino a metà giugno`.

* **Japanese** — `3月中旬の10日後`; `毎月初め`; `6月中旬まで毎週月曜日`.

```elixir
:refused
```

### `how_many_people`

A range of how many there may be.

* **English** — `10(-|–)12 people`.

* **German** — `10(-|–)12 Personen`.

* **French** — `10(-|–)12 personnes`.

* **Spanish** — `10(-|–)12 personas`.

* **Italian** — `10(-|–)12 persone`.

* **Japanese** — `10(-|–)12人`.

```elixir
:refused
```

### `unlike_units`

A sum or a conversion of two things that are not alike.

* **English** — `3 meters + 2 kilograms`; `3 meters in kilograms`; `$5 + 3 meters`.

* **German** — `3 Meter + 2 Kilogramm`; `3 Meter in Kilogramm`; `5 € + 3 Meter`.

* **French** — `3 mètres + 2 kilogrammes`; `3 mètres en kilogrammes`; `5 € + 3 mètres`.

* **Spanish** — `3 metros + 2 kilogramos`; `3 metros en kilogramos`; `5 € + 3 metros`.

* **Italian** — `3 metri + 2 chilogrammi`; `3 metri in chilogrammi`; `5 € + 3 metri`.

* **Japanese** — `3メートル + 2キログラム`; `3メートルをキログラムで`; `5ユーロ + 3メートル`.

```elixir
:refused
```

### `by_nothing`

A division by nought.

* **English** — `1 / 0`.

* **German** — `1 / 0`.

* **French** — `1 / 0`.

* **Spanish** — `1 / 0`.

* **Italian** — `1 / 0`.

* **Japanese** — `1 / 0`.

```elixir
:refused
```

### `unknown_currency`

An amount in a currency that is not known.

* **English** — `1 btc in usd`.

* **German** — `1 btc in usd`.

* **French** — `1 btc en usd`.

* **Spanish** — `1 btc en usd`.

* **Italian** — `1 btc in usd`.

* **Japanese** — `1 btc を usd で`.

```elixir
:refused
```

### `prose`

Words with no sum in them.

* **English** — `buy milk and eggs`; `call the dentist`; `thinking about the weekend`.

* **German** — `Milch und Eier kaufen`; `den Zahnarzt anrufen`.

* **French** — `acheter du lait et des œufs`; `appeler le dentiste`.

* **Spanish** — `comprar leche y huevos`; `llamar al dentista`.

* **Italian** — `comprare latte e uova`; `chiamare il dentista`.

* **Japanese** — `牛乳と卵を買う`; `歯医者に電話する`.

```elixir
:refused
```

### `days_of_work`

Hours as days of work, whose length nobody has said.

* **English** — `500 hours in (work|business|working) days`.

* **German** — `500 Stunden in Arbeitstagen`.

* **French** — `500 heures en jours ouvrés`.

* **Spanish** — `500 horas en días laborables`.

* **Italian** — `500 ore in giorni lavorativi`.

* **Japanese** — `500時間を営業日で`.

```elixir
:refused
```

### `unknown_unit`

A unit that is not of one size, or whose size is not known.

* **English** — not said: has no such unit in common use.

* **German** — not said: has no such unit in common use.

* **French** — `8 CV en kW`.

* **Spanish** — not said: has no such unit in common use.

* **Italian** — not said: has no such unit in common use.

* **Japanese** — `6畳を平方メートルで`; `3尺をメートルで`; `10里をkmで`.

```elixir
:refused
```

### `days_in_years`

Days as years, which are not all of one length.

* **English** — `100 days in years`; `2 years in days`.

* **German** — `100 Tage in Jahren`.

* **French** — `100 jours en années`.

* **Spanish** — `100 días en años`.

* **Italian** — `100 giorni in anni`.

* **Japanese** — `100日を年で`.

```elixir
:refused
```

### `place_of_many_clocks`

The time in a place with several.

* **English** — `time in Texas`.

* **German** — `Uhrzeit in Texas`.

* **French** — `heure au Texas`.

* **Spanish** — `hora en Texas`.

* **Italian** — `ora in Texas`.

* **Japanese** — `テキサスの時刻`.

```elixir
:refused
```

### `how_often`

How often something is done, with no day it is done on.

* **English** — `twice a week`.

* **German** — `zweimal pro Woche`.

* **French** — not said: as a rate, `deux fois par semaine`.

* **Spanish** — not said: as a rate, `dos veces por semana`.

* **Italian** — not said: as a rate, `due volte a settimana`.

* **Japanese** — `週に2回`.

```elixir
:refused
```

### `numbers_apart`

Two numbers with a word for how far one goes.

* **English** — `1 (to|till|until) 5`.

* **German** — `1 bis 5`.

* **French** — `1 jusqu'à 5`.

* **Spanish** — `1 hasta 5`.

* **Italian** — `1 fino a 5`.

* **Japanese** — `1から5まで`.

```elixir
:refused
```

### `times_in_each`

How often something is done in each length of time.

* **English** — `every (week|day) (3 times|twice)`; `(3 times|twice) every Monday`.

* **German** — `jede Woche 3 Mal`; `(3 Mal|dreimal) jeden Montag`.

* **French** — `chaque semaine 3 fois`; `3 fois chaque lundi`.

* **Spanish** — `cada semana 3 veces`; `3 veces cada lunes`.

* **Italian** — `ogni settimana 3 volte`; `3 volte ogni lunedì`.

* **Japanese** — `毎週3回`.

```elixir
:refused
```

### `times_in_each_hour`

How often something is done in each hour.

* **English** — `every hour (3 times|twice)`.

* **German** — `jede Stunde 3 Mal`.

* **French** — `chaque heure 3 fois`.

* **Spanish** — `cada hora 3 veces`.

* **Italian** — `ogni ora 3 volte`.

* **Japanese** — `毎時3回`.

```elixir
:refused
```

### `hours_of_some_days`

What comes round within a day, on some days alone.

* **English** — `every hour on Monday`; `every 2 hours except Sunday`.

* **German** — `jede Stunde am Montag`.

* **French** — `toutes les heures le lundi`.

* **Spanish** — `cada hora el lunes`.

* **Italian** — `ogni ora il lunedì`.

* **Japanese** — `月曜日に1時間ごと`.

```elixir
:refused
```

### `month_until_a_number`

Every month until a number, which is a day of it or an hour.

* **English** — `every month until 6`.

* **German** — not said: writes the sixth as `6.`, which ends a sentence as well.

* **French** — `chaque mois jusqu'à 6`.

* **Spanish** — `cada mes hasta 6`.

* **Italian** — `ogni mese fino a 6`.

* **Japanese** — not said: counts it as a day or an hour.

```elixir
:refused
```

### `length_beside_repeat`

A length of time that no word ties to a repeat.

* **English** — `every Monday 3 weeks`.

* **German** — `jeden Montag 3 Wochen`.

* **French** — `chaque lundi 3 semaines`.

* **Spanish** — `cada lunes 3 semanas`.

* **Italian** — `ogni lunedì 3 settimane`.

* **Japanese** — not said: a length says 間, as in the rule weekday_for_length.

```elixir
:refused
```

### `time_by_time`

One length of time by another.

* **English** — `5 days * 8 hours`.

* **German** — `5 Tage * 8 Stunden`.

* **French** — `5 jours * 8 heures`.

* **Spanish** — `5 días * 8 horas`.

* **Italian** — `5 giorni * 8 ore`.

* **Japanese** — `5日 * 8時間`.

```elixir
:refused
```

### `days_left_told`

So many days left, which says how many and asks nothing.

* **English** — `5 days left until June`.

* **German** — `noch 5 Tage bis Juni`; `5 Tage übrig bis Juni`.

* **French** — `5 jours restants avant juin`; `il reste 5 jours avant juin`.

* **Spanish** — `quedan 5 días hasta junio`.

* **Italian** — `restano 5 giorni a giugno`.

* **Japanese** — `6月まであと5日`.

```elixir
:refused
```

### `age_by_year`

The age of someone whose year of birth is all that is known.

* **English** — `how old is someone born in 1980`.

* **German** — `wie alt ist jemand geboren 1980`.

* **French** — `quel âge a quelqu'un né en 1980`.

* **Spanish** — `qué edad tiene alguien nacido en 1980`.

* **Italian** — `quanti anni ha chi è nato nel 1980`.

* **Japanese** — `1980年生まれは何歳`.

```elixir
:refused
```

### `other_bases`

A number of another base.

* **English** — `0xff`; `0x10`; `0b101`.

* **German** — `0xff`.

* **French** — `0xff`.

* **Spanish** — `0xff`.

* **Italian** — `0xff`.

* **Japanese** — `0xff`.

```elixir
:refused
```

### `telephone_number`

A telephone number.

* **English** — `phone 555-123-4567`; `call 555-1234`; `555-123-4567`.

* **German** — `Tel. 030-1234567`.

* **French** — `01 23 45 67 89`.

* **Spanish** — `912 345 678`.

* **Italian** — `06 123 456 78`.

* **Japanese** — `電話03-1234-5678`; `090-1234-5678`.

```elixir
:refused
```

### `dotted_range`

Two numbers with points between them.

* **English** — `1..5`.

* **German** — `1..5`.

* **French** — `1..5`.

* **Spanish** — `1..5`.

* **Italian** — `1..5`.

* **Japanese** — `1..5`.

```elixir
:refused
```

### `last_weekdays`

So many of a weekday that are over.

* **English** — `[the ]last 3 Mondays`.

* **German** — `die letzten 3 Montage`.

* **French** — `les 3 derniers lundis`.

* **Spanish** — `los últimos 3 lunes`.

* **Italian** — `gli ultimi 3 lunedì`.

* **Japanese** — `過去3回の月曜日`.

```elixir
:refused
```

### `bare_plus_minus`

A margin of nothing.

* **English** — `plus minus 5`.

* **German** — `plus minus 5`.

* **French** — `plus moins 5`.

* **Spanish** — `más menos 5`.

* **Italian** — `più meno 5`.

* **Japanese** — not said: written as a sign, `±5`.

```elixir
:refused
```

### `two_counts`

Two counts with only words between them.

* **English** — `5 apples 3 pears`; `buy 2 get 1 free`; `2 adults 3 kids`.

* **German** — `5 Äpfel 3 Birnen`; `2 Erwachsene 3 Kinder`.

* **French** — `5 pommes 3 poires`; `2 adultes 3 enfants`.

* **Spanish** — `5 manzanas 3 peras`; `2 adultos 3 niños`.

* **Italian** — `5 mele 3 pere`; `2 adulti 3 bambini`.

* **Japanese** — `りんご5個みかん3個`.

```elixir
:refused
```

### `reference_number`

A number that is a name.

* **English** — `invoice 2027-001`; `WD-40`; `gate B12`.

* **German** — `Rechnung 2027-001`; `WD-40`.

* **French** — `facture 2027-001`; `WD-40`.

* **Spanish** — `factura 2027-001`; `WD-40`.

* **Italian** — `fattura 2027-001`; `WD-40`.

* **Japanese** — `請求書2027-001`; `WD-40`.

```elixir
:refused
```

### `short_decade`

Ten years by their first.

* **English** — `the 80s`.

* **German** — not said: read as eighty, `die 80er`.

* **French** — not said: read as eighty, `les années 80`.

* **Spanish** — `los años 80`.

* **Italian** — `gli anni 80`.

* **Japanese** — not said: read as eighty, `80年代`.

```elixir
:refused
```

### `range_of_prices`

From one price to another.

* **English** — `10 to €20`; `€10-20`.

* **German** — `10 bis 20 €`; `10-20 €`.

* **French** — `10 à 20 €`; `10-20 €`.

* **Spanish** — `10 a 20 €`; `10-20 €`.

* **Italian** — `10 a 20 €`; `10-20 €`.

* **Japanese** — `10～20ユーロ`.

```elixir
:refused
```

### `sum_after_a_repeat`

A sum done to a repeat.

* **English** — `every Monday * 2`; `every day + 10%`.

* **German** — `jeden Montag * 2`.

* **French** — `chaque lundi * 2`.

* **Spanish** — `cada lunes * 2`.

* **Italian** — `ogni lunedì * 2`.

* **Japanese** — `毎週月曜日×2`.

```elixir
:refused
```

### `sum_after_interest`

More than a question about interest asks.

* **English** — `interest on €1,000 for 3 years at 7% * 2`.

* **German** — `Zinsen auf 1.000 € für 3 Jahre bei 7 % * 2`.

* **French** — `intérêts sur 1 000 € pendant 3 ans à 7 % * 2`.

* **Spanish** — `intereses sobre 1.000 € durante 3 años al 7 % * 2`.

* **Italian** — `interessi su 1.000 € per 3 anni al 7% * 2`.

* **Japanese** — not said: asked in words that end the line.

```elixir
:refused
```

### `sum_after_workdays`

A sum done to a count of working days.

* **English** — `how many workdays from June 1, 2027 to June 5, 2027 * 2`.

* **German** — `wie viele Arbeitstage vom 1. Juni 2027 bis 5. Juni 2027 * 2`.

* **French** — `combien de jours ouvrables du 1er juin 2027 au 5 juin 2027 * 2`.

* **Spanish** — `cuántos días laborables del 1 de junio de 2027 al 5 de junio de 2027 * 2`.

* **Italian** — `quanti giorni lavorativi dal 1 giugno 2027 al 5 giugno 2027 * 2`.

* **Japanese** — not said: asked in words that end the line.

```elixir
:refused
```

### `converted_to_so_many`

A value converted to a number of a unit.

* **English** — `3 hours in 10 weeks`; `5 km in 3 miles`.

* **German** — not said: has other words for it.

* **French** — not said: has other words for it.

* **Spanish** — not said: has other words for it.

* **Italian** — not said: has other words for it.

* **Japanese** — `3時間を10週間に`.

```elixir
:refused
```

### `tax_in_the_price`

A price with a tax to be taken out of it, in words that say only which.

* **English** — not said: states it with `including`.

* **German** — not said: states it with `inklusive`.

* **French** — not said: states it with `dont`.

* **Spanish** — not said: states it with `incluido`.

* **Italian** — not said: states it with `inclusa`.

* **Japanese** — `1100円の10%税抜き`; `1000円の税込み10%`.

```elixir
:refused
```

### `thing_that_divides`

A price for each of something with another sum after it.

* **English** — `€10 per ticket + €2 fee`; `€10 for a taxi and 3 coffees`; `€80 less a voucher of €15`.

* **German** — `10 € pro Karte + 2 € Gebühr`.

* **French** — `10 € par billet + 2 € de frais`.

* **Spanish** — `10 € por entrada + 2 €`.

* **Italian** — `10 € per biglietto + 2 €`.

* **Japanese** — `10ユーロ/枚 + 2ユーロ`.

```elixir
:refused
```

### `amount_on_some_days`

An amount on days that repeat, which a list of dates would leave out.

* **English** — `€50 every Monday`; `rent €800 on the 1st of every month`; `€30 every 2 weeks`; `5 km every Monday`.

* **German** — `50 € jeden Montag`; `30 € alle 2 Wochen`.

* **French** — `50 € chaque lundi`; `30 € toutes les 2 semaines`.

* **Spanish** — `50 € cada lunes`; `30 € cada 2 semanas`.

* **Italian** — `50 € ogni lunedì`; `30 € ogni 2 settimane`.

* **Japanese** — `毎週月曜日50ユーロ`; `50ユーロ毎週月曜日`.

```elixir
:refused
```

### `money_in_a_measure`

An amount of money converted to what is no money.

* **English** — `how much is €20 in km`; `€20 in kg`.

* **German** — `wie viel sind 20 € in km`.

* **French** — `combien font 20 € en km`.

* **Spanish** — `cuánto son 20 € en km`.

* **Italian** — `quanto sono 20 € in km`.

* **Japanese** — `20ユーロをkmで`.

```elixir
:refused
```

### `ratio`

A ratio, which is no time.

* **English** — `(3:1|16:9)`.

* **German** — `(3:1|16:9)`.

* **French** — `(3:1|16:9)`.

* **Spanish** — `(3:1|16:9)`.

* **Italian** — `(3:1|16:9)`.

* **Japanese** — `(3:1|16:9)`.

```elixir
:refused
```

### `percentage_rewritten`

A percentage to be written another way.

* **English** — `15% as a (decimal|fraction)`.

* **German** — `15 % als (Dezimalzahl|Bruch)`.

* **French** — `15 % en (décimal|fraction)`.

* **Spanish** — `15 % (en decimal|como fracción)`.

* **Italian** — `15% (in decimale|come frazione)`.

* **Japanese** — `15%を(小数で|分数で)`.

```elixir
:refused
```

### `part_of_a_month`

A part of a month that no value here is.

* **English** — `the (first|second) half of June`; `the first third of June`.

* **German** — `erste Hälfte Juni`.

* **French** — `(première moitié|première quinzaine) de juin`.

* **Spanish** — `primera (mitad|quincena) de junio`.

* **Italian** — `prima metà di giugno`.

* **Japanese** — `6月(前半|後半)`.

```elixir
:refused
```

### `unclear_product`

A product with no sign after a division or a power, which may be of either.

* **English** — `6/2\(1 + 2\)`; `2^3\(4 + 5\)`.

* **German** — `6/2\(1 + 2\)`; `2^3\(4 + 5\)`.

* **French** — `6/2\(1 + 2\)`; `2^3\(4 + 5\)`.

* **Spanish** — `6/2\(1 + 2\)`; `2^3\(4 + 5\)`.

* **Italian** — `6/2\(1 + 2\)`; `2^3\(4 + 5\)`.

* **Japanese** — `6/2\(1 + 2\)`; `2^3\(4 + 5\)`.

```elixir
:refused
```

### `factorial_of_no_number`

A factorial or a remainder of what is no whole number.

* **English** — `2.5!`; `70!`; `10 km mod 3`; `factorial of 5 km`.

* **German** — `2,5!`; `70!`; `10 km mod 3`.

* **French** — `2,5!`; `70!`; `10 km mod 3`.

* **Spanish** — `2,5!`; `70!`; `10 km mod 3`.

* **Italian** — `2,5!`; `70!`; `10 km mod 3`.

* **Japanese** — `2.5!`; `70!`; `10km mod 3`.

```elixir
:refused
```

### `exclaimed_number`

A number that ends a sentence and an exclamation.

* **English** — `dinner for 3!`.

* **German** — `Abendessen für 3!`.

* **French** — `dîner pour 3!`.

* **Spanish** — `cena para 3!`.

* **Italian** — `cena per 3!`.

* **Japanese** — not said: the mark ends the sentence, and is no part of the number.

```elixir
:refused
```

### `prices_not_added`

Two amounts that are no parts of one sum.

* **English** — `was €100, now €80`; `salary €3000, rent €1200`; `€5 or €10`; `between €5 and €10`; `€5 and €10 each`; `€100, deposit €20`.

* **German** — `war 100 €, jetzt 80 €`; `Gehalt 3000 €, Miete 1200 €`; `5 € oder 10 €`; `zwischen 5 € und 10 €`.

* **French** — `était 100 €, maintenant 80 €`; `salaire 3000 €, loyer 1200 €`; `5 € ou 10 €`; `entre 5 € et 10 €`.

* **Spanish** — `era 100 €, ahora 80 €`; `salario 3000 €, alquiler 1200 €`; `5 € o 10 €`; `entre 5 € y 10 €`.

* **Italian** — `era 100 €, adesso 80 €`; `stipendio 3000 €, affitto 1200 €`; `5 € o 10 €`; `tra 5 € e 10 €`.

* **Japanese** — `前100ユーロ、今80ユーロ`; `給料3000ユーロ、家賃1200ユーロ`; `5ユーロまたは10ユーロ`.

```elixir
:refused
```

### `rate_between_days`

A rate from one day to another, whose last day may be paid or not.

* **English** — `€20 per day from June 1 to June 5`; `€20 per day from Monday to Friday`.

* **German** — `20 € pro Tag vom 1. bis 5. Juni`.

* **French** — `20 € par jour du 1er au 5 juin`.

* **Spanish** — `20 € al día del 1 al 5 de junio`.

* **Italian** — `20 € al giorno dal 1 al 5 giugno`.

* **Japanese** — `6月1日から6月5日まで1日20ユーロ`.

```elixir
:refused
```

### `rate_for_part_of_a_month`

A rate by the month until a day in the middle of one.

* **English** — `€900 per month until June 5`.

* **German** — `900 € pro Monat bis 5. Juni`.

* **French** — `900 € par mois jusqu'au 5 juin`.

* **Spanish** — `900 € al mes hasta el 5 de junio`.

* **Italian** — `900 € al mese fino al 5 giugno`.

* **Japanese** — `6月5日まで月900ユーロ`.

```elixir
:refused
```

### `several_or_times`

A price for so many, or so many times a price.

* **English** — not said: said the way that a product is in Spanish alone.

* **German** — not said: said the way that a product is in Spanish alone.

* **French** — not said: said the way that a product is in Spanish alone.

* **Spanish** — `12 por 5 €`.

* **Italian** — `12 per 5 €`.

* **Japanese** — not said: said the way that a product is in Spanish alone.

```elixir
:refused
```

### `price_with_tax_in_it`

A price that has its tax in it already.

* **English** — `€120 incl. 20% VAT`.

* **German** — `120 € inkl. 20 % MwSt`.

* **French** — `120 € TVA 20 % incluse`.

* **Spanish** — `120 € IVA 21 % incluido`.

* **Italian** — `120 € IVA 22% inclusa`.

* **Japanese** — `消費税10%込みで1100円`.

```elixir
:refused
```
