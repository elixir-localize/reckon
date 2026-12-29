defmodule Reckon.Grammar.Periods do
  @moduledoc """
  The rules for weekends, numbered weeks, halves of a year, decades and years
  before the common era.

  """

  @doc false
  def rules do
    List.flatten([near(), numbered(), long_ago()])
  end

  defp near do
    [
      %{
        name: :near_weekend,
        means: "a weekend: the one it is or the next to come, the one after or the one before",
        slots: [offset: {:choice, [-1, 0, 1]}],
        said: %{
          en: [
            {[offset: -1], ["last weekend"]},
            {[offset: 0], ["this weekend"]},
            {[offset: 1], ["next weekend"]}
          ],
          de: [
            {[offset: -1], ["letztes Wochenende", "am letzten Wochenende"]},
            {[offset: 0], ["dieses Wochenende", "an diesem Wochenende"]},
            {[offset: 1], ["nächstes Wochenende", "am nächsten Wochenende"]}
          ],
          fr: [
            {[offset: -1], ["[le] week-end dernier"]},
            {[offset: 0], ["ce (week-end|weekend)"]},
            {[offset: 1], ["[le] (week-end|weekend) prochain"]}
          ],
          it: [
            {[offset: -1],
             ["[lo] scorso (fine settimana|weekend)", "(fine settimana|weekend) scorso"]},
            {[offset: 0], ["questo (fine settimana|weekend)"]},
            {[offset: 1],
             ["[il] prossimo (fine settimana|weekend)", "(fine settimana|weekend) prossimo"]}
          ],
          es: [
            {[offset: -1], ["[el] fin de semana pasado"]},
            {[offset: 0], ["este fin de semana"]},
            {[offset: 1], ["[el] próximo fin de semana", "fin de semana que viene"]}
          ],
          ja: [
            {[offset: -1], ["先週末"]},
            {[offset: 0], ["今週末", "週末"]},
            {[offset: 1], ["来週末"]}
          ]
        },
        tree: {:relative, :weekend, {:slot, :offset}}
      }
    ]
  end

  defp numbered do
    [
      %{
        name: :week_of_year,
        means: "a week by its number, in the year that puts it nearest",
        slots: [],
        said: %{
          en: ["week 10"],
          de: ["KW 10", "Woche 10", "Kalenderwoche 10"],
          fr: ["semaine 10"],
          it: ["settimana 10"],
          es: ["semana 10"],
          ja: ["第10週"]
        },
        tree: {:nth, 10, :week, {:year, :nearest}}
      },
      %{
        name: :week_of_stated_year,
        means: "a week by its number in a year",
        slots: [year: {:year, [1999, 2027]}],
        said: %{
          en: ["week 10[,] [of] {year}", "[the] 10th week of {year}"],
          de: ["(KW|Woche|Kalenderwoche) 10 {year}", "KW 10/{year}"],
          fr: ["semaine 10 [de] {year}"],
          it: ["settimana 10 del {year}"],
          es: ["semana 10 de {year}"],
          ja: ["{year}年第10週"]
        },
        tree: {:nth, 10, :week, {:year, {:slot, :year}}}
      },
      %{
        name: :iso_week_of_year,
        means: "a week as ISO 8601 writes it, which begins on a Monday",
        slots: [year: {:year, [1999, 2027]}],
        said: %{
          en: ["{year}-W10"],
          de: ["{year}-W10"],
          fr: ["{year}-W10"],
          it: ["{year}-W10"],
          es: ["{year}-W10"],
          ja: ["{year}-W10"]
        },
        tree: {:nth, 10, :iso_week, {:year, {:slot, :year}}}
      },
      %{
        name: :half_of_year,
        means: "a half of a year",
        slots: [half: {:position, [1, 2]}, year: {:year, [1999, 2027]}],
        said: %{
          en: ["[the] {half} half of {year}", "H{half.number} {year}"],
          de: ["{half.es} Halbjahr {year}", "{half.digits} Halbjahr {year}"],
          fr: ["{half.m} semestre [de] {year}", "S{half.number} {year}"],
          it: ["{half.m} semestre del {year}"],
          es: ["{half.m} semestre de {year}"],
          ja: [
            {[half: 1], ["{year}年(上半期|前半)"]},
            {[half: 2], ["{year}年(下半期|後半)"]}
          ]
        },
        tree: {:half, {:slot, :year}, {:slot, :half}}
      }
    ]
  end

  defp long_ago do
    [
      %{
        name: :decade,
        means: "ten years by the first of them",
        slots: [],
        said: %{
          en: ["[the] 1990s"],
          de: ["[die] 1990er [Jahre]"],
          fr: ["[les] années 1990"],
          it: ["[gli] anni 1990", "[gli] anni '90"],
          es: ["[los] años 1990", "[la] década de 1990"],
          ja: ["1990年代"]
        },
        tree: {:decade, 1990}
      },
      %{
        name: :before_common_era,
        means: "a year before the common era, which has no year nought",
        slots: [year: {:choice, [1, 600]}],
        said: %{
          en: [{[year: 1], ["1 (BC|BCE)"]}, {[year: 600], ["600 (BC|BCE)"]}],
          de: [{[year: 1], ["1 v. Chr."]}, {[year: 600], ["600 (v. Chr.|v.Chr.)"]}],
          fr: [{[year: 1], ["1 av. J.-C."]}, {[year: 600], ["600 av. J.-C."]}],
          it: [{[year: 1], ["1 a.C."]}, {[year: 600], ["600 (a.C.|a. C.)"]}],
          es: [{[year: 1], ["1 a. C."]}, {[year: 600], ["600 (a. C.|a.C.)"]}],
          ja: [{[year: 1], ["紀元前1年"]}, {[year: 600], ["紀元前600年"]}]
        },
        tree: [
          {[year: 1], {:year, 0}},
          {[year: 600], {:year, -599}}
        ]
      }
    ]
  end
end
